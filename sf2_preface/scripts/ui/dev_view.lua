-- SPIKE-ONLY test harness buttons.  Not reachable when DEBUG_GRANTS=false.
local sf2 = require("sf2")
local C = require("ui.common")
local dev = require("core.dev_grants")
local audit = require("core.audit")

local M = {}
local notice = nil

local function run(label, fn, view)
    notice = fn()
    audit.log("DEV ACTION " .. label .. " -> " .. tostring(notice))
    sf2.ui.close(view)
    M.open { keep = true }
end

function M.open(opts)
    opts = opts or {}
    if not opts.keep then notice = nil end
    if not dev.ENABLED then
        audit.warn("dev_view open refused: DEBUG_GRANTS=false")
        return
    end
    local specs = {
        { "reset", "DEV: reset all Preface state to defaults", function() return dev.reset_state() end },
        { "coins", "DEV: +300 Preface Coins", function() return dev.add_coins(300) end },
        { "ruby", "DEV: +3 Ruby Shard (T1)", function() return dev.add_gem("ruby", 1, 3) end },
        { "amber", "DEV: +1 Amber Shard (T1)", function() return dev.add_gem("amber", 1, 1) end },
        { "ruby4", "DEV: +4 Ruby Flawless (T4)", function() return dev.add_gem("ruby", 4, 4) end },
        { "damage", "DEV: damage test kit (2 Training Blades)", function() return dev.damage_kit() end },
        { "blood", "DEV: Blood Moon kit (r1→o1→r1, DMG14+GMP20)", function() return dev.blood_moon_kit() end },
        { "cap", "DEV: Ruby cap kit (5× T4 Ruby, GMP20)", function() return dev.ruby_cap_kit() end },
        { "amberkit", "DEV: Amber gating kit (Amber Shard)", function() return dev.amber_kit() end },
        { "mgckit", "DEV: MGC gating kit (needs progress 6)", function() return dev.mgc_kit() end },
        { "progress6", "DEV: set fight_progress = 6", function() return dev.set_progress(6) end },
    }
    local rows = {}
    for _, s in ipairs(specs) do
        local label = s[2]
        if s[1] == "blood" then label = "DEV: Blood Moon kit (r1→o1→r1, DMG14+GMP20)" end
        rows[#rows + 1] = C.button("dev_" .. s[1], label, 880, 40, function(view)
            run(label, s[3], view)
        end)
    end
    local root = {
        kind = "stack", id = "dev_root", width = 1280, height = 720,
        children = {
            C.bg("map_preface_bg"),
            C.text("title", "SPIKE DEV GRANTS (DEBUG_GRANTS=true)", 1100, 36, 30, C.CINNABAR),
            C.text("notice", notice or "Test only. Set DEBUG_GRANTS=false before release.", 1100, 30, 20, C.WOOD),
            { kind = "column", id = "dev_list", width = 900, height = #rows * 40 + (#rows - 1) * 4, gap = 4, y = 15, children = rows },
            C.button("close", C.T("ui.close"), 180, 42, function(view) sf2.ui.close(view) end),
        },
    }
    root.children[2].y = -322
    root.children[3].y = -286
    root.children[5].y = 337
    return sf2.ui.open { id = "preface_dev", mount = "modal", root = root,
        on_back = function(v) sf2.ui.close(v) end }
end

return M
