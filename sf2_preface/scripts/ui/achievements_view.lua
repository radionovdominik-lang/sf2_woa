-- Own achievements screen: nine rows, progress bars, CLAIM on unlocked and
-- not yet claimed.  Native sf2.achievements are not used (v3.0 §11).
local sf2 = require("sf2")
local C = require("ui.common")
local achievements = require("core.achievements")
local audit = require("core.audit")

local M = {}
local notice = nil

local function refresh(view)
    sf2.ui.close(view)
    M.open { keep = true }
end

function M.open(opts)
    opts = opts or {}
    if not opts.keep then notice = nil end
    local rows = {}
    for _, entry in ipairs(achievements.list) do
        local idx = entry.idx
        local unlocked = achievements.unlocked(idx)
        local claimed = achievements.claimed(idx)
        local label, enabled
        if claimed then label, enabled = C.T("ui.claimed"), false
        elseif unlocked then label, enabled = C.T("ui.claim"), true
        else label, enabled = C.T("ach.locked"), false end
        local row_children = {
            { kind = "image", id = "ach_icon_" .. idx, sprite = sf2.assets.sprite("sprites/ach_" .. idx),
              width = 54, height = 54 },
            { kind = "column", id = "ach_text_" .. idx, width = 660, height = 58, gap = 0, children = {
                { kind = "text", id = "ach_name_" .. idx, width = 660, height = 28,
                  text = C.T("ach." .. entry.id .. ".name"),
                  style = { font_size = 21, text_align = "left", text_color = C.INK } },
                { kind = "text", id = "ach_desc_" .. idx, width = 660, height = 26,
                  text = C.T("ach." .. entry.id .. ".desc") .. "   " .. C.F("ach.reward", C.T("ach." .. entry.id .. ".reward")),
                  style = { font_size = 15, text_align = "left", text_color = C.WOOD } },
            } },
            { kind = "progress", id = "ach_bar_" .. idx, width = 120, height = 22,
              value = unlocked and 1 or 0, style = { fill_color = C.GOLD, background_color = "#3B2416" } },
            C.button("claim_" .. idx, label, 150, 44, function(view)
                local ok = achievements.claim(idx)
                if ok then notice = C.T("msg.claim_done") .. " " .. C.T("ach." .. entry.id .. ".name") end
                refresh(view)
            end, enabled),
        }
        rows[#rows + 1] = {
            kind = "row", id = "ach_row_" .. idx, width = 1040, height = 58, gap = 10, children = row_children,
        }
    end
    local root = {
        kind = "stack", id = "achievements_root", width = 1280, height = 720,
        children = {
            C.bg("map_preface_bg"),
            C.text("title", C.T("ach.title"), 1000, 44, 40, C.INK),
            C.text("hint", C.T("ach.claim_hint") .. "   " .. C.T("inventory.stats"):format(sf2.state.get("preface_coins")), 1100, 26, 19, C.CINNABAR),
            { kind = "column", id = "ach_list", width = 1040, height = 9 * 58 + 8 * 4, gap = 4, y = 34, children = rows },
            C.text("notice", notice or "", 1000, 24, 19, C.GOLD),
            C.button("menu", C.T("ui.back"), 260, 44, function(view)
                sf2.ui.close(view); require("ui.scroll_menu").open()
            end),
            C.button("close", C.T("ui.close"), 180, 44, function(view) sf2.ui.close(view) end),
        },
    }
    root.children[2].y = -320
    root.children[3].y = -282
    root.children[5].y = 302
    root.children[6].y = 333
    root.children[6].x = -470
    root.children[7].y = 333
    root.children[7].x = 470
    audit.log("ACHIEVEMENTS opened unlocked_mask=" .. tostring(sf2.state.get("ach_unlocked_mask"))
        .. " claimed_mask=" .. tostring(sf2.state.get("ach_claimed_mask")))
    return sf2.ui.open {
        id = "preface_achievements", mount = "modal", root = root,
        on_back = function(v) sf2.ui.close(v) end,
    }
end

return M
