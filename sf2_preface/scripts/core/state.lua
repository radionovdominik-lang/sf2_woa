-- 38 scalar saved fields, state version 1 (v3.0 §4).  No derived flags and no
-- handles, tables or timers are stored here.
local sf2 = require("sf2")
local GEMS = require("data.gems")

local fields = {
    preface_coins = 0,
    fight_progress = 0,
    last_rewarded_step = 0,
    dlg_id = "",
    dlg_pos = 1,
    equipped_uid = 0,
    next_uid = 1,
    loot_rng = 20270101,
    inv_weapons_str = "",
    free_mode_tier = 1,
    free_tier_unlocked = 1,
    pity_gem = 0,
    pity_relic = 0,
    ach_unlocked_mask = 0,
    ach_claimed_mask = 0,
    mark_of_preface = false,
    stat_merges = 0,
    stat_combos_triggered = 0,
}
local order = {}
for k in pairs(fields) do order[#order + 1] = k end
table.sort(order)
for _, mineral in ipairs(GEMS.minerals) do
    for tier = 1, GEMS.tiers do
        local name = GEMS.field(mineral, tier)
        fields[name] = 0
        order[#order + 1] = name
    end
end
table.sort(order)

local M = { fields = fields, order = order }

function M.register()
    sf2.state.register { version = 1, fields = fields }
end

-- Readable deterministic snapshot for logs.  Deliberately no JSON library.
function M.snapshot_text()
    local parts = {}
    for _, name in ipairs(order) do
        local v = sf2.state.get(name)
        if type(v) == "string" then
            parts[#parts + 1] = name .. '="' .. tostring(v) .. '"'
        else
            parts[#parts + 1] = name .. "=" .. tostring(v)
        end
    end
    return table.concat(parts, "; ")
end

function M.field_count()
    return #order
end

return M
