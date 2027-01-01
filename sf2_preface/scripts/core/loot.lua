-- Weapon records, affixes, Power Rating and inventory operations (v3.0 §4, §6, §7).
local sf2 = require("sf2")
local codec = require("core.codec")
local audit = require("core.audit")
local W = require("data.weapons")
local AFF = require("data.affixes")

local M = {}

-- Text handles must be acquired while the mod loads, not from callbacks/UI.
local AFFIX_FMT = {}
for _, code in ipairs(AFF.order) do
    AFFIX_FMT[code] = sf2.text.get("affix." .. code .. ".fmt")
end

M.rarity_mult = { [1] = 1.00, [2] = 1.12, [3] = 1.28, [4] = 1.48, [5] = 1.75 }
M.rarity_names = { "Common", "Tempered", "Masterwork", "Cinnabar", "Relic" }
M.salvage_value = { [1] = 40, [2] = 90, [3] = 180, [4] = 350, [5] = 700 }
M.rarity_affixes = codec.affix_count

-- Deterministic guaranteed a1_f1 drop: Ronin Katana, Tempered, 2 slots,
-- level 1, quality 100, uid 1, one affix.  v3.0 fixes every field except the
-- affix itself; DMG10 is the deterministic choice recorded in the report.
M.A1_AFFIX = "DMG10"

function M.rarity_bonus(rar)
    return M.rarity_mult[rar] - 1
end
function M.level_bonus(lvl)
    return 0.05 * (lvl - 1)
end
function M.quality_bonus(qual)
    return (qual - 100) / 100
end

function M.power_rating(rec)
    local w = W.by_idx[rec.arch]
    local base = w and w.base or 0
    local n = 1 + M.rarity_bonus(rec.rar) + M.level_bonus(rec.lvl) + M.quality_bonus(rec.qual)
    return math.floor(base * n)
end

function M.affix_label(code, value)
    local fmt = sf2.text.read(AFFIX_FMT[code])
    return string.format(fmt, value)
end

function M.affix_labels(rec)
    local out = {}
    for _, a in ipairs(rec.affix_list or {}) do
        out[#out + 1] = M.affix_label(a.code, a.value)
    end
    return out
end

function M.read_records(quiet)
    return codec.decode(sf2.state.get("inv_weapons_str"), sf2.state.get("fight_progress"), quiet)
end

function M.equipped_record(quiet)
    local records = M.read_records(quiet ~= false)
    return codec.find(records, sf2.state.get("equipped_uid"))
end

-- Startup/session reconciliation.  Bad records are dropped with warnings,
-- missing equipped_uid becomes 0 (never silently equip something else), and
-- next_uid is only ever raised.
function M.reconcile()
    local raw = sf2.state.get("inv_weapons_str")
    local records, invalid = codec.decode(raw, sf2.state.get("fight_progress"), false)
    local payload = {}
    local encoded = codec.encode(records)
    if encoded ~= raw or invalid > 0 then payload.inv_weapons_str = encoded end
    local maxuid = 0
    for _, rec in ipairs(records) do if rec.uid > maxuid then maxuid = rec.uid end end
    local nextuid = sf2.state.get("next_uid")
    if nextuid <= maxuid then payload.next_uid = maxuid + 1 end
    local equipped = sf2.state.get("equipped_uid")
    if equipped ~= 0 and not codec.find(records, equipped) then
        payload.equipped_uid = 0
        sf2.log.warn("[SF2P] equipped_uid points to a missing or corrupt weapon; choose a weapon again")
    end
    if next(records) ~= nil then
        -- no-op branch documents intent; next(payload) is checked below
    end
    if next(payload) ~= nil then
        sf2.state.set(payload)
        audit.log("reconcile inventory: invalid=" .. tostring(invalid) .. " records=" .. tostring(#records)
            .. " equipped_uid=" .. tostring(sf2.state.get("equipped_uid")) .. " next_uid=" .. tostring(sf2.state.get("next_uid")))
    end
    return records, invalid
end

function M.make_a1_katana(uid)
    return {
        uid = uid, arch = 2, rar = 2, lvl = 1, qual = 100,
        affix = M.A1_AFFIX, affix_list = codec.parse_affix(M.A1_AFFIX, 2, 0, true),
        slots = 2, g = { "0", "0", "0", "0", "0" }, locked = 0,
    }
end

function M.equip(uid)
    local records = M.read_records(true)
    local rec = codec.find(records, uid)
    if not rec then return false, "No such weapon" end
    if sf2.state.get("equipped_uid") == uid then
        return true, "already"
    end
    local payload = { equipped_uid = uid }
    local mask = sf2.state.get("ach_unlocked_mask")
    local bit = 2 -- bit 1: first_weapon
    if bit32.band(mask, bit) == 0 then payload.ach_unlocked_mask = bit32.bor(mask, bit) end
    sf2.state.set(payload)
    audit.log("EQUIP uid=" .. tostring(uid) .. " arch=" .. tostring(rec.arch)
        .. " ach_unlocked_mask=" .. tostring(sf2.state.get("ach_unlocked_mask")))
    return true, "equipped"
end

function M.salvage(uid)
    local records = M.read_records(true)
    local idx = codec.index_of(records, uid)
    if not idx then return false, "missing" end
    local rec = records[idx]
    if rec.uid == sf2.state.get("equipped_uid") then return false, "equipped" end
    if #records <= 1 then return false, "last" end
    if rec.locked == 1 then return false, "locked" end
    local payout = M.salvage_value[rec.rar]
    table.remove(records, idx)
    sf2.state.set {
        inv_weapons_str = codec.encode(records),
        preface_coins = sf2.state.get("preface_coins") + payout,
    }
    audit.log("SALVAGE uid=" .. tostring(uid) .. " payout=" .. tostring(payout)
        .. " records=" .. tostring(#records) .. " coins=" .. tostring(sf2.state.get("preface_coins")))
    return true, payout
end

local function pick_affix(used, progress)
    local total = 0
    for _, code in ipairs(AFF.order) do
        if not used[code] and not (code == "MGC" and progress < 6) then
            total = total + AFF.defs[code].weight
        end
    end
    if total <= 0 then return nil end
    local roll = sf2.random.integer("loot_rng", 1, total)
    for _, code in ipairs(AFF.order) do
        if not used[code] and not (code == "MGC" and progress < 6) then
            roll = roll - AFF.defs[code].weight
            if roll <= 0 then return code end
        end
    end
    return nil
end

function M.reroll(uid)
    local records = M.read_records(true)
    local rec = codec.find(records, uid)
    if not rec then return false, "missing" end
    local count = codec.affix_count[rec.rar]
    if count < 1 then return false, "No affixes to reroll" end
    local coins = sf2.state.get("preface_coins")
    if coins < 200 then return false, "coins" end
    local list = rec.affix_list
    local idx = sf2.random.integer("loot_rng", 1, #list)
    local used = {}
    for i, a in ipairs(list) do if i ~= idx then used[a.code] = true end end
    local code = pick_affix(used, sf2.state.get("fight_progress"))
    if not code then return false, "No valid affix" end
    local def = AFF.defs[code]
    local value = sf2.random.integer("loot_rng", def.min, def.max)
    list[idx] = { code = code, value = value, token = string.format("%s%02d", code, value) }
    rec.affix = codec.format_affix(list)
    rec.affix_list = list
    sf2.state.set { inv_weapons_str = codec.encode(records), preface_coins = coins - 200 }
    audit.log("REROLL uid=" .. tostring(uid) .. " new_affix=" .. rec.affix .. " coins=" .. tostring(coins - 200))
    return true, rec.affix
end

function M.socket(uid, index, mineral, tier)
    local records = M.read_records(true)
    local rec = codec.find(records, uid)
    if not rec then return false, "missing" end
    if index < 1 or index > rec.slots then return false, "slot" end
    if rec.g[index] ~= "0" then return false, "occupied" end
    local field = mineral .. "_t" .. tier
    local count = sf2.state.get(field)
    if count < 1 then return false, "gems" end
    rec.g[index] = string.format("%s%d", require("data.gems").chars[mineral], tier)
    sf2.state.set { inv_weapons_str = codec.encode(records), [field] = count - 1 }
    audit.log("SOCKET uid=" .. tostring(uid) .. " slot=" .. tostring(index) .. " gem=" .. rec.g[index]
        .. " count=" .. tostring(count - 1))
    return true, rec.g[index]
end

function M.extract(uid, index)
    local records = M.read_records(true)
    local rec = codec.find(records, uid)
    if not rec then return false, "missing" end
    local token = rec.g[index]
    if token == "0" or token == nil then return false, "empty" end
    local G = require("data.gems")
    local ch, tier = string.match(token, "^([rjaom])([1-4])$")
    local mineral = G.by_char[ch]
    if not mineral then return false, "bad" end
    rec.g[index] = "0"
    local field = mineral .. "_t" .. tier
    sf2.state.set { inv_weapons_str = codec.encode(records), [field] = sf2.state.get(field) + 1 }
    audit.log("EXTRACT uid=" .. tostring(uid) .. " slot=" .. tostring(index) .. " gem=" .. token
        .. " count=" .. tostring(sf2.state.get(field)))
    return true, token
end

-- Random weapon generation.  All calls use the single saved loot_rng stream.
function M.roll_weapon(level, weights, uid)
    local arch = sf2.random.integer("loot_rng", 1, 5)
    local lvl = math.min(20, math.max(1, level or 1))
    local qual = sf2.random.integer("loot_rng", 95, 105)
    local total, rar = 0, 1
    for i = 1, 5 do total = total + (weights[i] or 0) end
    local roll = sf2.random.integer("loot_rng", 1, total)
    local acc = 0
    for i = 1, 5 do
        acc = acc + (weights[i] or 0)
        if roll <= acc then rar = i break end
    end
    local slots
    if rar == 1 then slots = 1
    elseif rar == 2 then slots = sf2.random.integer("loot_rng", 1, 2)
    elseif rar == 3 then slots = sf2.random.integer("loot_rng", 2, 3)
    elseif rar == 4 then
        if sf2.random.integer("loot_rng", 1, 100) <= 45 then slots = 3 else slots = 4 end
    else slots = 5 end
    local progress = sf2.state.get("fight_progress")
    local used, parts = {}, {}
    for _ = 1, codec.affix_count[rar] do
        local code = pick_affix(used, progress)
        if not code then break end
        used[code] = true
        local def = AFF.defs[code]
        local value = sf2.random.integer("loot_rng", def.min, def.max)
        parts[#parts + 1] = string.format("%s%02d", code, value)
    end
    local affix = #parts == 0 and "-" or table.concat(parts, "|")
    return {
        uid = uid, arch = arch, rar = rar, lvl = lvl, qual = qual, affix = affix,
        affix_list = codec.parse_affix(affix, rar, progress, true), slots = slots,
        g = { "0", "0", "0", "0", "0" }, locked = 0,
    }
end

-- Story fixed-rarity weapons: archetype and quality stay random, while the
-- rarity and slot count are guaranteed by section 8 (Masterwork x3, Cinnabar
-- x4, Relic x5).  The same saved loot_rng stream and weighted unique affixes
-- are used.  Random a1_f2 keeps using roll_weapon(2, {65,35,...}, uid).
function M.roll_story_weapon(level, rar, slots, uid)
    rar = math.max(1, math.min(5, math.floor(rar or 1)))
    local arch = sf2.random.integer("loot_rng", 1, 5)
    local lvl = math.min(20, math.max(1, level or 1))
    local qual = sf2.random.integer("loot_rng", 95, 105)
    local progress = sf2.state.get("fight_progress")
    local used, parts = {}, {}
    for _ = 1, codec.affix_count[rar] do
        local code = pick_affix(used, progress)
        if not code then break end
        used[code] = true
        local def = AFF.defs[code]
        local value = sf2.random.integer("loot_rng", def.min, def.max)
        parts[#parts + 1] = string.format("%s%02d", code, value)
    end
    local affix = #parts == 0 and "-" or table.concat(parts, "|")
    slots = math.max(1, math.min(5, math.floor(slots or 1)))
    return {
        uid = uid, arch = arch, rar = rar, lvl = lvl, qual = qual, affix = affix,
        affix_list = codec.parse_affix(affix, rar, progress, true), slots = slots,
        g = { "0", "0", "0", "0", "0" }, locked = 0,
    }
end

return M
