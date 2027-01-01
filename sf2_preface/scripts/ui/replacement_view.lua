-- Guaranteed story weapon drops are never auto-salvaged at 12/12.  This modal
-- lets the player pick a non-equipped, unlocked, non-last victim to replace.
-- One atomic state.set pays both the salvage and the new story reward.
local sf2 = require("sf2")
local C = require("ui.common")
local loot = require("core.loot")
local codec = require("core.codec")
local W = require("data.weapons")
local audit = require("core.audit")

local M = {}

function M.open(records, rec, flowmod)
    local rows = {}
    for _, r in ipairs(records) do
        local w = W.by_idx[r.arch]
        local payout = loot.salvage_value[r.rar]
        local allowed = r.uid ~= sf2.state.get("equipped_uid") and r.locked == 0 and #records > 1
        local label = string.format("%s — %s — UID %d — salvage +%d Coins", C.T("item." .. w.key),
            C.T("rarity." .. r.rar), r.uid, payout)
        local victim = r.uid
        rows[#rows + 1] = C.button("replace_" .. r.uid, label, 920, 40, function(view)
            local ok = flowmod.complete_full_reward(records, rec, victim)
            if ok then sf2.ui.close(view)
            else audit.warn("REPLACEMENT refused for uid=" .. tostring(victim)) end
        end, allowed)
    end
    local root = {
        kind = "stack", id = "replacement_root", width = 1280, height = 720,
        children = {
            C.bg("map_preface_bg"),
            C.text("title", "INVENTORY FULL — CHOOSE A WEAPON TO SALVAGE FOR "
                .. C.T("item." .. W.by_idx[rec.arch].key), 1200, 40, 28, C.CINNABAR),
            C.text("hint", "The guaranteed story drop is kept. Equipped, locked and last items cannot be chosen.", 1100, 28, 19, C.WOOD),
            { kind = "column", id = "replacement_list", width = 940, height = #rows * 40 + (#rows - 1) * 4, gap = 4, y = 20, children = rows },
            C.button("close", C.T("ui.close"), 180, 42, function(view) sf2.ui.close(view) end),
        },
    }
    root.children[2].y = -318
    root.children[3].y = -280
    root.children[5].y = 335
    audit.log("REPLACEMENT screen opened for guaranteed uid=" .. tostring(rec.uid) .. " inventory=" .. tostring(#records))
    return sf2.ui.open { id = "preface_replacement", mount = "modal", root = root,
        on_back = function(v) sf2.ui.close(v) end }
end

return M
