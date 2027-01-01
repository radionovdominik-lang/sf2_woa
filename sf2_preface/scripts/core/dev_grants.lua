-- SPIKE-ONLY debug grants.  DEBUG_GRANTS must be false in the release package;
-- when false the UI does not expose or call any of these commands.
local sf2 = require("sf2")
local codec = require("core.codec")
local audit = require("core.audit")
local State = require("core.state")
local achievements = require("core.achievements")
local G = require("data.gems")

local M = { ENABLED = false }

local function read_records()
    local recs = codec.decode(sf2.state.get("inv_weapons_str"), sf2.state.get("fight_progress"), true)
    return recs
end

local function add_records(specs)
    local recs = read_records()
    local uid = sf2.state.get("next_uid")
    local added = {}
    for _, s in ipairs(specs) do
        local g = s.g or { "0", "0", "0", "0", "0" }
        local rec = {
            uid = uid, arch = s.arch, rar = s.rar, lvl = s.lvl, qual = s.qual,
            affix = s.affix, affix_list = codec.parse_affix(s.affix, s.rar, sf2.state.get("fight_progress"), true),
            slots = s.slots, g = g, locked = 0,
        }
        recs[#recs + 1] = rec
        added[#added + 1] = uid
        uid = uid + 1
    end
    sf2.state.set { inv_weapons_str = codec.encode(recs), next_uid = uid }
    audit.log("DEV grant_records count=" .. tostring(#specs) .. " uids=" .. table.concat(added, ",")
        .. " next_uid=" .. tostring(uid) .. " inventory=" .. tostring(#recs))
    return added
end

function M.reset_state()
    local payload = {}
    for _, name in ipairs(State.order) do payload[name] = State.fields[name] end
    sf2.state.set(payload)
    audit.log("DEV reset_state -> defaults")
    return "Preface state reset to defaults."
end

function M.add_coins(n)
    n = tonumber(n) or 300
    sf2.state.set { preface_coins = sf2.state.get("preface_coins") + n }
    audit.log("DEV add_coins +" .. tostring(n) .. " -> " .. tostring(sf2.state.get("preface_coins")))
    return "Coins +" .. tostring(n)
end

function M.add_gem(mineral, tier, count)
    local field = G.field(mineral, tier)
    sf2.state.set { [field] = sf2.state.get(field) + count }
    audit.log("DEV add_gem " .. field .. " +" .. tostring(count) .. " -> " .. tostring(sf2.state.get(field)))
    return mineral .. " T" .. tostring(tier) .. " +" .. tostring(count)
end

function M.damage_kit()
    local ids = add_records {
        { arch = 1, rar = 1, lvl = 1, qual = 95, affix = "-", slots = 1, g = { "0", "0", "0", "0", "0" } },
        { arch = 1, rar = 3, lvl = 10, qual = 105, affix = "DMG05|PEN05", slots = 2, g = { "0", "0", "0", "0", "0" } },
    }
    return "Damage kit UIDs " .. table.concat(ids, ", ")
end

function M.blood_moon_kit()
    local ids = add_records {
        { arch = 1, rar = 3, lvl = 1, qual = 100, affix = "DMG14|GMP20", slots = 3,
          g = { "r1", "o1", "r1", "0", "0" } },
    }
    return "Blood Moon kit UID " .. ids[1] .. " (r→o→r, DMG14, GMP20)"
end

function M.ruby_cap_kit()
    local ids = add_records {
        { arch = 1, rar = 5, lvl = 20, qual = 105, affix = "DMG14|GMP20|CRT12", slots = 5,
          g = { "r4", "r4", "r4", "r4", "r4" } },
    }
    return "Ruby cap kit UID " .. ids[1] .. " (5× Ruby Flawless, GMP20)"
end

function M.amber_kit()
    local ids = add_records {
        { arch = 1, rar = 3, lvl = 1, qual = 100, affix = "DMG10|GMP20", slots = 2,
          g = { "a1", "0", "0", "0", "0" } },
    }
    return "Amber kit UID " .. ids[1] .. " (Amber Shard + GMP20)"
end

function M.mgc_kit()
    if sf2.state.get("fight_progress") < 6 then
        audit.warn("DEV mgc_kit refused: MGC is invalid before progress 6")
        return "MGC kit requires progress >= 6 first."
    end
    local ids = add_records {
        { arch = 1, rar = 3, lvl = 1, qual = 100, affix = "MGC18|DMG10", slots = 2,
          g = { "a1", "0", "0", "0", "0" } },
    }
    return "MGC kit UID " .. ids[1] .. " (MGC18 + Amber Shard)"
end

function M.set_progress(n)
    n = tonumber(n) or 6
    sf2.state.set { fight_progress = n, last_rewarded_step = math.max(sf2.state.get("last_rewarded_step"), n) }
    achievements.refresh_progress()
    audit.log("DEV set_progress " .. tostring(n) .. " ach_unlocked_mask=" .. tostring(sf2.state.get("ach_unlocked_mask")))
    return "fight_progress = " .. tostring(n)
end

return M
