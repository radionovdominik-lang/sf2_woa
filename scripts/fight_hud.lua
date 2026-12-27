-- The optional tasks of the contract, listed in the corner of the fight.
-- The prestige task comes first, the money tasks under it. Every line follows the fight:
-- a task that is reached lights up, a task that can no longer be done fades out.

local Theme = require("theme")
local Quests = require("quests")

local tr = require("lang").t

local FightHud = {}

-- Set to false to fight without the list.
FightHud.ENABLED = true

-- Where the list sits: under the player's health bar, by the left edge.
FightHud.ANCHOR = "top_left"
FightHud.X = 22
FightHud.Y = 122

local ROW_W, ROW_H, ROW_GAP = 480, 28, 4

local COLOR = {
    open = "#FFFFFF",
    hold = "#5FF0D0",
    done = "#5FF0D0",
    risk = "#FF4A55",
    failed = "#FF4A55",
}
local WORD = { done = "ГОТОВО", failed = "ПРОВАЛЕНО" }

local view = nil
local rows = {}

local function is_open(sf2)
    return view ~= nil and type(sf2.ui.is_open) == "function" and sf2.ui.is_open(view)
end

function FightHud.close(sf2)
    if view ~= nil then
        sf2.ui.close(view)
    end
    view = nil
    rows = {}
end

-- objectives = { prestige = quest or nil, payout = { quest, ... } } (ContractFlow.objectives).
function FightHud.open(sf2, objectives)
    if not FightHud.ENABLED or type(objectives) ~= "table" then
        return
    end
    if is_open(sf2) then
        FightHud.close(sf2)
    end
    view = nil
    rows = {}

    local defs = {}
    if type(objectives.prestige) == "table" then
        local q = objectives.prestige
        defs[#defs + 1] = {
            def = q, prestige = true, icon = "fl_ico_prestige",
            text = q.title .. " (+" .. tostring(q.fragments) .. tr(" ФРАГМ.)"),
        }
    end
    if type(objectives.payout) == "table" then
        for i = 1, #objectives.payout do
            local q = objectives.payout[i]
            defs[#defs + 1] = {
                def = q, prestige = false, icon = "fl_ico_" .. tostring(q.tag or "target"),
                text = Theme.upper(q.title) .. " (+" .. Theme.money(q.money) .. ")",
            }
        end
    end
    if #defs == 0 then
        return
    end

    local total_h = #defs * ROW_H + (#defs - 1) * ROW_GAP
    local S = Theme.scope(ROW_W, total_h)
    local children = {}
    for i = 1, #defs do
        local d = defs[i]
        local n = tostring(i)
        local base = d.prestige and Theme.PAL.prestige or COLOR.open
        local row, R = S.group("fh_r" .. n, 0, (i - 1) * (ROW_H + ROW_GAP), ROW_W, ROW_H)
        local kids = row.children
        kids[#kids + 1] = R.box("fh_bg" .. n, 0, 0, ROW_W, ROW_H, "#00000078")
        local has_mark = Theme.art("fl_pip") ~= nil
        if has_mark then
            kids[#kids + 1] = R.img("fh_m" .. n, 5, 5, 18, 18, Theme.art("fl_pip"), base)
        else
            kids[#kids + 1] = R.box("fh_m" .. n, 9, 9, 10, 10, base)
        end
        kids[#kids + 1] = Theme.icon(R, "fh_i" .. n, 28, 5, 18, d.icon, base)
        kids[#kids + 1] = R.lbl("fh_t" .. n, 52, 4, 346, 20, d.text, 11, Theme.PAL.white, "left")
        kids[#kids + 1] = R.lbl("fh_p" .. n, 398, 4, 76, 20, "", 11, Theme.PAL.white, "right")
        Theme.from(sf2, row, { alpha = 0, dx = -36 })
        children[#children + 1] = row
        rows[i] = { def = d.def, base = base, has_mark = has_mark, state = "open", prog = "", x = S.cx(0, ROW_W) }
    end

    view = sf2.ui.open {
        id = "freelancer_fight_tasks",
        mount = "hud",
        placement = { anchor = FightHud.ANCHOR, x = FightHud.X, y = FightHud.Y },
        root = { id = "fh_root", kind = "stack", width = ROW_W, height = total_h, children = children },
    }
    if Theme.can_animate(sf2) then
        for i = 1, #rows do
            Theme.tween(sf2, view, "fh_r" .. tostring(i), { alpha = 1, x = rows[i].x }, 0.45, 0.5 + (i - 1) * 0.12)
        end
    end
end

-- stats: the fight tracker's numbers (battles.lua).
function FightHud.update(sf2, stats)
    if not is_open(sf2) then
        view = nil
        return
    end
    for i = 1, #rows do
        local row = rows[i]
        local n = tostring(i)
        local state, prog = Quests.live(row.def, stats)
        local text = WORD[state] and tr(WORD[state]) or prog
        if text ~= row.prog then
            row.prog = text
            sf2.ui.update(view, "fh_p" .. n, { text = text })
        end
        if state ~= row.state then
            row.state = state
            local color = (state == "open") and row.base or COLOR[state]
            if row.has_mark then
                if state == "done" then
                    sf2.ui.update(view, "fh_m" .. n, { sprite = Theme.art("fl_pip_fill") })
                end
                Theme.tween(sf2, view, "fh_m" .. n, { color = color }, 0.25)
                if Theme.art("fl_ico_target") then
                    Theme.tween(sf2, view, "fh_i" .. n, { color = color }, 0.25)
                end
                if state == "done" or state == "failed" then
                    -- a short pop of the mark, so the change is noticed
                    sf2.ui.update(view, "fh_m" .. n, { scale = 1.9 })
                    Theme.tween(sf2, view, "fh_m" .. n, { scale = 1 }, 0.45)
                end
            end
            Theme.tween(sf2, view, "fh_r" .. n, { alpha = (state == "failed") and 0.4 or 1 }, 0.4)
        end
    end
end

return FightHud
