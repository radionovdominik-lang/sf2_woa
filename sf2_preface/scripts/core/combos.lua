-- Relative combat model and Resonance Pattern selection (v3.0 §6).
local sf2 = require("sf2")
local G = require("data.gems")
local AFF = require("data.affixes")
local loot = require("core.loot")

local M = {}

-- Pattern names are resolved to handles at registration time.
local PATTERN_NAME = {}
for _, p in ipairs(G.patterns) do PATTERN_NAME[p.id] = sf2.text.get(p.key) end

local function clamp(x, lo, hi)
    if x < lo then return lo end
    if x > hi then return hi end
    return x
end
M.clamp = clamp

function M.parse_token(token)
    if not token or token == "0" then return nil end
    local ch, tier = string.match(token, "^([rjaom])([1-4])$")
    if not ch then return nil end
    return { char = ch, mineral = G.by_char[ch], tier = tonumber(tier) }
end

function M.affix_map(rec)
    local map = {}
    for _, a in ipairs(rec.affix_list or {}) do
        map[a.code] = a.value / 100
    end
    return map
end

-- Affix fractions after per-stat caps, the gem_scale and each mineral's cap.
-- stg_applies is the native combo counter BEFORE this hit (>= 1).
function M.calculate(rec, stg_applies)
    local a = M.affix_map(rec)
    local gmp_bonus = clamp(a.GMP or 0, 0, AFF.defs.GMP.cap)
    local gem_scale = 1 + gmp_bonus
    local raw = { ruby = 0, jade = 0, amber = 0, obsidian = 0, moonstone = 0 }
    for i = 1, rec.slots do
        local info = M.parse_token(rec.g[i])
        if info then
            raw[info.mineral] = raw[info.mineral] + G.values[info.mineral][info.tier]
        end
    end
    local gem = {}
    for _, mineral in ipairs(G.minerals) do
        gem[mineral] = math.min(G.caps[mineral], raw[mineral] * gem_scale)
    end
    local dmg = clamp(a.DMG or 0, 0, AFF.defs.DMG.cap)
    local pen = clamp(a.PEN or 0, 0, AFF.defs.PEN.cap)
    local stg = clamp(a.STG or 0, 0, AFF.defs.STG.cap)
    local blk = clamp(a.BLK or 0, 0, AFF.defs.BLK.cap)
    local mgc = clamp(a.MGC or 0, 0, AFF.defs.MGC.cap)
    local crt = clamp(a.CRT or 0, 0, AFF.defs.CRT.cap)
    local total = loot.rarity_bonus(rec.rar) + loot.level_bonus(rec.lvl) + loot.quality_bonus(rec.qual)
        + dmg + pen + (stg_applies and stg or 0) + gem.ruby + gem.obsidian
    return {
        total_bonus = total,
        rarity_bonus = loot.rarity_bonus(rec.rar),
        level_bonus = loot.level_bonus(rec.lvl),
        quality_bonus = loot.quality_bonus(rec.qual),
        dmg = dmg, pen = pen, stg = stg, blk = blk, mgc = mgc, crt = crt,
        gmp = gmp_bonus, gem_scale = gem_scale,
        ruby = gem.ruby, jade = gem.jade, amber = gem.amber, obsidian = gem.obsidian,
        moonstone = gem.moonstone,
    }
end

-- Walk filled slots top-down.  Empty slots break a candidate sequence.
-- Longest match wins; equal length picks the lowest start slot.
function M.active(rec)
    if not rec then return nil end
    local seq = {}
    for i = 1, rec.slots do
        local info = M.parse_token(rec.g[i])
        seq[i] = info and info.char or nil
    end
    local best = nil
    for _, pat in ipairs(G.patterns) do
        local len = #pat.tokens
        for start = 1, rec.slots - len + 1 do
            local ok = true
            for k = 1, len do
                if seq[start + k - 1] ~= pat.tokens[k] then ok = false break end
            end
            if ok and (not best or len > best.len or (len == best.len and start < best.start)) then
                best = { pattern = pat, len = len, start = start }
            end
        end
    end
    if not best then return nil end
    local sum = 0
    for k = 0, best.len - 1 do
        local info = M.parse_token(rec.g[best.start + k])
        sum = sum + info.tier
    end
    local tier = math.floor(sum / best.len)
    if tier < 1 then tier = 1 elseif tier > 4 then tier = 4 end
    return best.pattern, tier, best.start, best.len
end

function M.pattern_name(pat)
    return sf2.text.read(PATTERN_NAME[pat.id])
end

return M
