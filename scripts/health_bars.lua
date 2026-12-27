-- The health bars of a contract: two barcodes on black plates, laid over the game's own bars.
-- Stripes drop out as health falls. What the player lost before this fight stays on the bar as scars.

local Theme = require("theme")

local HealthBars = {}

-- Set from the Settings screen. Off: the game's own bars are seen.
HealthBars.ENABLED = true

-- The game's bars lie 50 to 302 units from the middle of the screen, 78 to 93 from its top.
local W, H, TOP = 620, 30, 71
local INNER, STRIPE_Y, STRIPE_H, GAP = 61, 7, 15, 2
local WIDTHS = { 3, 6, 2, 5, 3, 8, 2, 4, 6, 3, 2, 7, 4, 2, 5, 3, 6, 2, 8, 3, 4, 2, 6, 3, 5, 2, 7, 3, 4, 6, 2, 5, 3, 6 }
local LOW = 0.3

local COLOR = {
    player = "#F4F7F7", agent = "#E8323D", boss = "#E9B24A",
    low = "#FF4A55", hit = "#FFFFFF", player_hit = "#FF2A36", scar = "#8E1F28",
}
local LOST_ALPHA, SCAR_ALPHA = 0.13, 0.6

-- Where every stripe ends, as a share of the bar. The last health is by the middle of the screen.
local ENDS, SPAN = {}, 0
for i = 1, #WIDTHS do
    SPAN = SPAN + WIDTHS[i] + GAP
end
do
    local at = 0
    for i = 1, #WIDTHS do
        at = at + WIDTHS[i] + GAP
        ENDS[i] = (at - (WIDTHS[i] + GAP) * 0.5) / SPAN
    end
end

local view = nil
local sides = {}
local shown = false

local function is_open(sf2)
    return view ~= nil and sf2.ui.is_open(view)
end

function HealthBars.close(sf2)
    if view ~= nil then
        sf2.ui.close(view)
    end
    view, sides, shown = nil, {}, false
end

local function lit_count(share)
    if share <= 0 then
        return 0
    end
    local n = 1
    for i = 2, #ENDS do
        if ENDS[i] <= share then n = i end
    end
    return n
end

local function percent(share)
    if share <= 0 then
        return 0
    end
    return math.max(1, math.min(100, math.floor(share * 100 + 0.5)))
end

-- is_boss: the opponent is a leader. scar: the health the player brings in, 0 to 100.
function HealthBars.open(sf2, is_boss, scar)
    if not HealthBars.ENABLED then
        return
    end
    if is_open(sf2) then
        HealthBars.close(sf2)
    end
    local S = Theme.scope(W, H)
    local children = {}
    local white = Theme.art("fl_white")
    if white == nil then
        return
    end
    sides, shown = {}, false
    for _, side in ipairs({ "me", "op" }) do
        local left = side == "me"
        local color = left and COLOR.player or (is_boss and COLOR.boss or COLOR.agent)
        children[#children + 1] = S.img("hb_" .. side .. "_plate", left and 4 or W - 264, 1, 260, 28,
            Theme.art(left and "fl_hp_left" or "fl_hp_right"))
        local stripes, at = {}, INNER
        for i = 1, #WIDTHS do
            local w = WIDTHS[i]
            local x = left and (W * 0.5 - at - w) or (W * 0.5 + at)
            children[#children + 1] = S.img("hb_" .. side .. tostring(i), x, STRIPE_Y, w, STRIPE_H, white, color)
            stripes[i] = { id = "hb_" .. side .. tostring(i), lit = true }
            at = at + w + GAP
        end
        children[#children + 1] = S.lbl("hb_" .. side .. "_n", left and 10 or W - 46, 5, 36, 18, "100", 12, color,
            left and "left" or "right")
        sides[side] = { stripes = stripes, color = color, base = color, count = #WIDTHS, number = 100, scar = #WIDTHS }
    end
    if type(scar) == "number" and scar < 100 then
        sides.me.scar = lit_count(scar / 100)
    end
    view = sf2.ui.open {
        id = "freelancer_fight_bars",
        mount = "hud",
        placement = { anchor = "top", x = 0, y = TOP },
        root = { id = "hb_root", kind = "stack", width = W, height = H, alpha = 0, children = children },
    }
end

-- Fades the bars in with the round and out with it.
function HealthBars.show(sf2, on)
    if is_open(sf2) and shown ~= on then
        shown = on
        Theme.tween(sf2, view, "hb_root", { alpha = on and 1 or 0 }, on and 0.25 or 0.4)
    end
end

-- side: "me" or "op"; share: 0 to 1. Touches only the stripes that change.
function HealthBars.set(sf2, side, share)
    local bar = sides[side]
    if bar == nil or type(share) ~= "number" or not is_open(sf2) then
        return
    end
    local number = percent(share)
    if number ~= bar.number then
        bar.number = number
        sf2.ui.update(view, "hb_" .. side .. "_n", { text = tostring(number) })
    end
    local count = lit_count(share)
    local color = bar.base
    if side == "me" and share < LOW then
        color = COLOR.low
    end
    local recolor = color ~= bar.color
    bar.color = color
    if count == bar.count and not recolor then
        return
    end
    for i = 1, #bar.stripes do
        local stripe = bar.stripes[i]
        local lit = i <= count
        if lit and (not stripe.lit or recolor) then
            sf2.ui.update(view, stripe.id, { color = color })
            if not stripe.lit then
                Theme.tween(sf2, view, stripe.id, { alpha = 1, scale = 1 }, 0.2, (i - 1) * 0.01)
            end
        elseif not lit and stripe.lit then
            if i > bar.scar then
                Theme.tween(sf2, view, stripe.id, { color = COLOR.scar, alpha = SCAR_ALPHA }, 0.3)
            else
                -- a flash, then the stripe burns out
                sf2.ui.update(view, stripe.id, { color = side == "me" and COLOR.player_hit or COLOR.hit, scale = 1.35 })
                Theme.tween(sf2, view, stripe.id, { alpha = LOST_ALPHA, scale = 1 }, 0.35, 0.12)
            end
        end
        stripe.lit = lit
    end
    bar.count = count
end

return HealthBars
