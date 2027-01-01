-- Own Gem Forge (not the native Forge) and gem counters (v3.0 §4, §7).
local sf2 = require("sf2")
local G = require("data.gems")
local audit = require("core.audit")

local M = {}

M.unlock_cost = { [2] = 200, [3] = 500, [4] = 900, [5] = 1400 }
M.unlock_progress = { [2] = 3, [3] = 6, [4] = 9, [5] = 12 }
M.buy_shard_cost = 250

function M.count(mineral, tier)
    return sf2.state.get(G.field(mineral, tier))
end

function M.add_payload(payload, mineral, tier, delta)
    local field = G.field(mineral, tier)
    payload[field] = sf2.state.get(field) + delta
end

-- First mineral with at least three copies, in declared order, lowest tier
-- first.  Tier 4 (Flawless) is never mergeable.
function M.auto_fill()
    for _, mineral in ipairs(G.minerals) do
        for tier = 1, 3 do
            if M.count(mineral, tier) >= 3 then return mineral, tier end
        end
    end
    return nil
end

function M.merge(mineral, tier)
    if not G.by_char[G.chars[mineral] or ""] then return false, "bad" end
    tier = tonumber(tier)
    if not tier or tier < 1 or tier > 4 then return false, "bad" end
    if tier == 4 then
        audit.log("MERGE refused: Flawless cannot be merged")
        return false, "flawless"
    end
    local have = M.count(mineral, tier)
    if have < 3 then
        audit.log("MERGE refused: need 3 " .. mineral .. " t" .. tier .. ", have " .. tostring(have))
        return false, "gems"
    end
    local cost = G.merge_cost[tier]
    local coins = sf2.state.get("preface_coins")
    if coins < cost then
        audit.log("MERGE refused: coins " .. tostring(coins) .. " < " .. tostring(cost))
        return false, "coins"
    end
    local payload = {
        preface_coins = coins - cost,
        stat_merges = sf2.state.get("stat_merges") + 1,
    }
    payload[G.field(mineral, tier)] = have - 3
    payload[G.field(mineral, tier + 1)] = M.count(mineral, tier + 1) + 1
    local mask = sf2.state.get("ach_unlocked_mask")
    local bit = 8 -- bit 3: first_merge
    if bit32.band(mask, bit) == 0 then payload.ach_unlocked_mask = bit32.bor(mask, bit) end
    sf2.state.set(payload)
    audit.log("MERGE ok " .. mineral .. " t" .. tier .. " -> " .. mineral .. " t" .. (tier + 1)
        .. " cost=" .. tostring(cost) .. " coins=" .. tostring(sf2.state.get("preface_coins"))
        .. " stat_merges=" .. tostring(sf2.state.get("stat_merges"))
        .. " ach_unlocked_mask=" .. tostring(sf2.state.get("ach_unlocked_mask")))
    return true, cost
end

function M.buy_shard()
    if sf2.state.get("fight_progress") < 3 then return false, "locked" end
    local coins = sf2.state.get("preface_coins")
    if coins < M.buy_shard_cost then return false, "coins" end
    local idx = sf2.random.integer("loot_rng", 1, #G.minerals)
    local mineral = G.minerals[idx]
    local payload = { preface_coins = coins - M.buy_shard_cost }
    M.add_payload(payload, mineral, 1, 1)
    sf2.state.set(payload)
    audit.log("BUY SHARD -> " .. mineral .. "_t1 coins=" .. tostring(sf2.state.get("preface_coins")))
    return true, mineral
end

function M.unlock_tier()
    local unlocked = sf2.state.get("free_tier_unlocked")
    if unlocked >= 5 then return false, "max" end
    local nextTier = unlocked + 1
    if sf2.state.get("fight_progress") < (M.unlock_progress[nextTier] or 99) then return false, "progress" end
    local cost = M.unlock_cost[nextTier]
    if sf2.state.get("preface_coins") < cost then return false, "coins" end
    sf2.state.set {
        preface_coins = sf2.state.get("preface_coins") - cost,
        free_tier_unlocked = nextTier,
    }
    audit.log("UNLOCK free tier " .. tostring(nextTier) .. " cost=" .. tostring(cost))
    return true, nextTier
end

return M
