-- Own modal Preface map: four acts of three story fights.  Native map battles
-- are never revealed; all 12 fights are registered and shown here.
local sf2 = require("sf2")
local C = require("ui.common")
local flow = require("core.flow")
local audit = require("core.audit")
local CAMPAIGN = require("data.campaign")

local M = {}

local ACTS = {
    { code = "a1", title = "map.act1", fights = { "a1_f1", "a1_f2", "a1_f3" } },
    { code = "a2", title = "map.act2", fights = { "a2_f1", "a2_f2", "a2_f3" } },
    { code = "a3", title = "map.act3", fights = { "a3_f1", "a3_f2", "a3_f3" } },
    { code = "a4", title = "map.act4", fights = { "a4_f1", "a4_f2", "a4_f3" } },
}

local function reopen_after(view, module_name)
    sf2.ui.close(view)
    require(module_name).open()
end

function M.open()
    local progress = sf2.state.get("fight_progress")
    local rows = {}
    local index = 0
    for a, act in ipairs(ACTS) do
        rows[#rows + 1] = {
            kind = "text", id = "act_" .. act.code, width = 1030, height = 30,
            text = C.T(act.title),
            style = { font_size = 26, text_align = "left", text_color = C.CINNABAR },
        }
        local buttons = {}
        for _, code in ipairs(act.fights) do
            index = index + 1
            local meta = CAMPAIGN.by_code[code]
            local title = C.T(meta.title_key)
            local enabled = meta.step <= progress + 1
            local label
            if meta.step <= progress then
                label = C.T("map.cleared") .. " · " .. title
            elseif meta.step == progress + 1 then
                label = C.T("map.available") .. " · " .. title
            else
                label = C.T("map.locked") .. " · " .. title
            end
            local function click(view)
                if not enabled then return end
                -- on_click may not launch a fight; hand the code to the
                -- challenge screen's allowed on_fight callback.
                sf2.ui.close(view)
                sf2.ui.challenge {
                    title = C.T(meta.title_key),
                    subtitle = C.T(meta.desc_key),
                    portrait = sf2.assets.sprite(meta.portrait),
                    stages = {
                        {
                            name = C.T(meta.name_key),
                            text = C.T(meta.desc_key),
                            state = "next",
                        },
                    },
                    on_fight = function(challengeView)
                        local accepted = flow.request_fight(code)
                        audit.log("CHALLENGE on_fight code=" .. code .. " accepted=" .. tostring(accepted))
                    end,
                }
                audit.log("MAP selected " .. code .. " -> sf2.ui.challenge")
            end
            buttons[#buttons + 1] = C.button("fight_" .. code, label, 334, 54, click, enabled)
        end
        rows[#rows + 1] = {
            kind = "row", id = "row_" .. act.code, width = 1030, height = 56, gap = 8, children = buttons,
        }
        rows[#rows + 1] = {
            kind = "text", id = "reward_" .. act.code, width = 1030, height = 22,
            text = C.T("map.reward") .. ": " .. C.T("map.act_reward." .. a),
            style = { font_size = 17, text_align = "left", text_color = C.WOOD },
        }
    end
    local list_height = 0
    for _, node in ipairs(rows) do list_height = list_height + node.height end
    list_height = list_height + (#rows - 1) * 3
    local root = {
        kind = "stack", id = "map_root", width = 1280, height = 720,
        children = {
            C.bg("map_preface_bg"),
            C.text("title", C.T("map.title") .. " — " .. C.T("app.title"), 1150, 44, 38, C.INK),
            C.text("progress", C.F("map.progress", progress), 900, 28, 21, C.CINNABAR),
            { kind = "column", id = "acts", width = 1030, height = list_height, gap = 3, y = 15, children = rows },
            C.text("free_note", C.T("map.free_mode") .. ": " .. C.T("map.free_mode.spike"), 1100, 22, 17, C.WOOD),
            C.button("menu", C.T("ui.back"), 230, 44, function(view) reopen_after(view, "ui.scroll_menu") end),
            C.button("close", C.T("ui.close"), 180, 44, function(view) sf2.ui.close(view) end),
        },
    }
    root.children[2].y = -320
    root.children[3].y = -284
    root.children[5].y = 295
    root.children[6].y = 331
    root.children[6].x = -470
    root.children[7].y = 331
    root.children[7].x = 470
    local next_code = progress < 12 and CAMPAIGN.order[progress + 1] or "all_cleared"
    audit.log("MAP opened: progress=" .. tostring(progress) .. " available=" .. tostring(next_code) .. " registered=12")
    return sf2.ui.open {
        id = "preface_map", mount = "modal", root = root,
        on_back = function(v) sf2.ui.close(v) end,
    }
end

return M
