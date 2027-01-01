-- Dojo tab: Resonance Pattern codex, Ink Seal milestones, Test Build.
-- TEST BUILD now opens the optional repeatable a0_sparring mode.
local sf2 = require("sf2")
local C = require("ui.common")
local G = require("data.gems")
local combos = require("core.combos")
local loot = require("core.loot")
local audit = require("core.audit")
local dev = require("core.dev_grants")
local flow = require("core.flow")

local M = {}

local function reopen_after(view, module_name)
    sf2.ui.close(view)
    require(module_name).open()
end

function M.open()
    local rows = {}
    rows[#rows + 1] = {
        kind = "text", id = "patterns_header", width = 1120, height = 34,
        text = C.T("dojo.patterns"),
        style = { font_size = 27, text_align = "left", text_color = C.CINNABAR },
    }
    local rec = loot.equipped_record(true)
    local pat, tier = combos.active(rec)
    rows[#rows + 1] = {
        kind = "text", id = "active_pattern", width = 1120, height = 26,
        text = pat and C.F("dojo.pattern.status", combos.pattern_name(pat), tier) or C.T("dojo.empty"),
        style = { font_size = 19, text_align = "left", text_color = C.WOOD },
    }
    for _, pattern in ipairs(G.patterns) do
        local chain = table.concat(pattern.tokens, " → ")
        rows[#rows + 1] = {
            kind = "text", id = "codex_" .. pattern.id, width = 1120, height = 44,
            text = C.F("dojo.pattern.line", C.T(pattern.key), chain, C.T(pattern.key .. ".desc")),
            style = { font_size = 17, text_align = "left", text_color = C.INK },
        }
    end
    rows[#rows + 1] = {
        kind = "text", id = "ink_header", width = 1120, height = 34,
        text = C.T("dojo.inkseals"),
        style = { font_size = 27, text_align = "left", text_color = C.CINNABAR },
    }
    local progress = sf2.state.get("fight_progress")
    local facts = math.min(3, progress + 1)
    for i = 0, facts - 1 do
        rows[#rows + 1] = {
            kind = "text", id = "ink_" .. i, width = 1120, height = 28,
            text = C.T("dojo.ink." .. i),
            style = { font_size = 19, text_align = "left", text_color = C.INK },
        }
    end
    rows[#rows + 1] = C.button("test_build", C.T("forge.test_build"), 260, 48,
        function(view)
            -- on_click cannot start a fight.  Close this menu and use the
            -- game's challenge screen's on_fight callback like the map does.
            sf2.ui.close(view)
            sf2.ui.challenge {
                title = C.T("battle.a0_sparring.title"),
                subtitle = C.T("battle.a0_sparring.desc"),
                portrait = sf2.assets.sprite("sprites/portrait_sensei"),
                stages = {
                    { name = C.T("battle.a0_sparring.title"), text = C.T("battle.a0_sparring.desc"), state = "next" },
                },
                on_fight = function(challengeView)
                    local accepted = flow.request_fight("a0_sparring")
                    audit.log("CHALLENGE on_fight code=a0_sparring accepted=" .. tostring(accepted))
                end,
            }
            audit.log("DOJO selected TEST BUILD -> a0_sparring challenge")
        end)
    if dev.ENABLED then
        rows[#rows + 1] = C.button("dev_grants", "SPIKE DEV GRANTS (DEBUG_GRANTS=true)", 620, 46,
            function(view) sf2.ui.close(view); require("ui.dev_view").open() end)
    end
    local height = 0
    for _, r in ipairs(rows) do height = height + r.height end
    height = height + (#rows - 1) * 2
    local root = {
        kind = "stack", id = "dojo_root", width = 1280, height = 720,
        children = {
            C.bg("map_preface_bg"),
            C.text("title", C.T("dojo.title"), 1100, 54, 46, C.INK),
            { kind = "column", id = "codex", width = 1120, height = height, gap = 2, y = 12, children = rows },
            C.button("menu", C.T("ui.back"), 230, 44, function(view) reopen_after(view, "ui.scroll_menu") end),
            C.button("close", C.T("ui.close"), 180, 44, function(view) sf2.ui.close(view) end),
        },
    }
    root.children[2].y = -318
    root.children[4].y = 331
    root.children[4].x = -470
    root.children[5].y = 331
    root.children[5].x = 470
    audit.log("DOJO opened: codex patterns=5 ink_facts=" .. tostring(facts) .. " a0_sparring=available")
    return sf2.ui.open {
        id = "preface_dojo", mount = "modal", root = root,
        on_back = function(v) sf2.ui.close(v) end,
    }
end

return M
