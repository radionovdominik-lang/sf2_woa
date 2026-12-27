-- Look of the mod's screens: dark bunker, glowing teal glass gear wall, red accents,
-- white HUD text, black contract books with white paper, a relief world map.
--
-- All screens are laid out on the 1280x720 reference canvas with top-left coordinates;
-- the helpers below turn them into the centre offsets a `stack` expects.

local Theme = {}

-- Set to false if the mod's own pictures (assets/sprites/fl_*.asset) ever fail to load:
-- every screen then falls back to flat colours and stays fully usable.
Theme.USE_ART = true

-- Smooth appearing, sliding and zooming of the screens (sf2.ui.tween). Set to false
-- to open every screen at once, already in place.
Theme.ANIMATE = true

Theme.W = 1280
Theme.H = 720

Theme.PAL = {
    bg          = "#070B0C",
    panel       = "#060B0CE6",
    panel_soft  = "#0A1213B8",
    strip       = "#00000080",
    glass       = "#1FA88E",
    teal        = "#5FF0D0",
    teal_dim    = "#2C8F7C",
    card        = "#E8EEEE1F",
    card_head   = "#F2F5F52E",
    card_sel    = "#5FF0D033",
    red         = "#D7202C",
    red_dim     = "#5A1418",
    red_text    = "#FF4A55",
    white       = "#F4F7F7",
    muted       = "#A9B8B6",
    dim         = "#63726F",
    line        = "#FFFFFF2E",
    prestige    = "#B58CFF",
    money       = "#F4F7F7",
    button      = "#121C1DE6",
    silhouette  = "#103A34",
    empty_slot  = "#06201C",
    clear       = "#00000000",
    -- the contract book: black ink on cold white paper
    ink         = "#141518",
    ink_soft    = "#5C6068",
    ink_red     = "#B01E26",
    ink_line    = "#14151840",
    ink_ghost   = "#1415181A",
    paper       = "#ECEEF0",
    paper_card  = "#14151812",
    paper_sel   = "#B01E2624",
    leather     = "#141414",
    -- the contract map: navy panels over the relief
    navy        = "#0A1422F2",
    navy_soft   = "#0A1422C4",
    navy_ink    = "#0A1422",
    dot         = "#FFFFFFD9",
    dot_dim     = "#FFFFFF99",
    -- the Black Market: lantern gold on violet dark
    gold        = "#E9B24A",
    gold_dim    = "#8A6A2C",
    market_panel = "#0E0A14E0",
    market_tile = "#150F1EE6",
    market_off  = "#2A2433E6",
}

local ART_NAMES = {
    "fl_room", "fl_arsenal", "fl_board", "fl_map", "fl_marker", "fl_glow",
    "fl_desk", "fl_book", "fl_book_open", "fl_market", "fl_voucher", "fl_fragment",
    "fl_world", "fl_map_ink", "fl_pin", "fl_dot", "fl_pip", "fl_pip_fill", "fl_pip_boss",
    "fl_brackets", "fl_rule",
    "fl_emb_night", "fl_emb_bamboo", "fl_emb_fire", "fl_emb_shades",
    "fl_emb_blade", "fl_emb_pagoda", "fl_emb_north", "fl_emb_lotus",
    "fl_ico_speed", "fl_ico_first", "fl_ico_head", "fl_ico_crit", "fl_ico_guard", "fl_ico_combo",
    "fl_ico_weapon", "fl_ico_clean", "fl_ico_dodge", "fl_ico_target", "fl_ico_region",
    "fl_ico_prestige", "fl_ico_drop", "fl_ico_voucher", "fl_ico_heal",
    "fl_hp_left", "fl_hp_right",
    "fl_white", "fl_ico_market", "fl_ico_ranged", "fl_ico_magic",
}
local art_handles = {}

-- Called once while the mod loads, as the docs ask for sprite handles.
function Theme.preload(sf2)
    if not Theme.USE_ART then
        return
    end
    for i = 1, #ART_NAMES do
        art_handles[ART_NAMES[i]] = sf2.assets.sprite("sprites/" .. ART_NAMES[i])
    end
end

function Theme.art(name)
    if not Theme.USE_ART then
        return nil
    end
    return art_handles[name]
end

-- Widget makers for a parent of the given size. Positions are top-left coordinates inside
-- the parent; a `stack` wants centre offsets, so the makers convert them.
local function make_scope(pw, ph)
    local S = {}
    local function cx(x, w) return x + w * 0.5 - pw * 0.5 end
    local function cy(y, h) return y + h * 0.5 - ph * 0.5 end
    S.cx, S.cy = cx, cy

    function S.box(id, x, y, w, h, color, alpha)
        local node = {
            id = id, kind = "stack",
            x = cx(x, w), y = cy(y, h), width = w, height = h,
            style = { background_color = color },
            children = {},
        }
        if alpha ~= nil then node.alpha = alpha end
        return node
    end

    function S.lbl(id, x, y, w, h, text, font_size, color, align)
        return {
            id = id, kind = "text",
            x = cx(x, w), y = cy(y, h), width = w, height = h,
            text = text,
            style = {
                font_size = font_size or 15,
                text_color = color or Theme.PAL.white,
                text_align = align or "left",
            },
        }
    end

    function S.btn(id, x, y, w, h, text, on_click, bg, text_color, font_size)
        return {
            id = id, kind = "button",
            x = cx(x, w), y = cy(y, h), width = w, height = h,
            text = text,
            style = {
                font_size = font_size or 15,
                text_color = text_color or Theme.PAL.white,
                background_color = bg or Theme.PAL.button,
            },
            on_click = on_click,
        }
    end

    -- Invisible button laid over a picture or a tile to make it pressable.
    function S.hit(id, x, y, w, h, on_click)
        return {
            id = id, kind = "button",
            x = cx(x, w), y = cy(y, h), width = w, height = h,
            text = "",
            alpha = 0.01,
            style = { background_color = Theme.PAL.clear, text_color = Theme.PAL.clear, font_size = 12 },
            on_click = on_click,
        }
    end

    function S.img(id, x, y, w, h, sprite, tint, alpha)
        local node = {
            id = id, kind = "image",
            x = cx(x, w), y = cy(y, h), width = w, height = h,
            sprite = sprite,
        }
        if tint ~= nil then node.color = tint end
        if alpha ~= nil then node.alpha = alpha end
        return node
    end

    -- A container that can be moved, turned and faded as one. Returns the node and
    -- the makers for what goes inside it.
    function S.group(id, x, y, w, h)
        local node = {
            id = id, kind = "stack",
            x = cx(x, w), y = cy(y, h), width = w, height = h,
            children = {},
        }
        return node, make_scope(w, h)
    end

    return S
end

local SCREEN = make_scope(Theme.W, Theme.H)
Theme.scope = make_scope
Theme.box, Theme.lbl, Theme.btn, Theme.hit, Theme.img = SCREEN.box, SCREEN.lbl, SCREEN.btn, SCREEN.hit, SCREEN.img
Theme.group = SCREEN.group
Theme.cx, Theme.cy = SCREEN.cx, SCREEN.cy

-- A full-screen container: what is put inside uses the same coordinates as the screen.
function Theme.layer(id)
    return { id = id, kind = "stack", x = 0, y = 0, width = Theme.W, height = Theme.H, children = {} }
end

-- A picture of the mod, or a flat square when the art is off.
function Theme.icon(S, id, x, y, size, art_name, tint, alpha)
    local handle = Theme.art(art_name)
    if handle then
        return S.img(id, x, y, size, size, handle, tint, alpha)
    end
    local pad = size * 0.25
    return S.box(id, x + pad, y + pad, size - pad * 2, size - pad * 2, tint or Theme.PAL.white, alpha)
end

-- ---------------------------------------------------------------------------
-- Motion
-- ---------------------------------------------------------------------------
function Theme.can_animate(sf2)
    return Theme.ANIMATE == true and type(sf2) == "table" and type(sf2.ui) == "table"
        and type(sf2.ui.tween) == "function"
end

-- Where a widget starts before it is tweened into place. Does nothing when motion is off,
-- so the widget is simply built where it belongs.
function Theme.from(sf2, node, look)
    if not Theme.can_animate(sf2) then
        return node
    end
    for k, v in pairs(look) do
        if k == "dx" then
            node.x = (node.x or 0) + v
        elseif k == "dy" then
            node.y = (node.y or 0) + v
        else
            node[k] = v
        end
    end
    return node
end

-- Smoothly brings a widget to the given look; jumps there when motion is off.
function Theme.tween(sf2, view, id, changes, seconds, delay, ease)
    if view == nil then
        return
    end
    if Theme.can_animate(sf2) then
        local options = { ease = ease or "out" }
        if type(delay) == "number" and delay > 0 then
            options.delay = delay
        end
        sf2.ui.tween(view, id, changes, seconds or 0.3, options)
    else
        sf2.ui.update(view, id, changes)
    end
end

-- Full-screen backdrop: the picture when art is on, a flat colour otherwise.
function Theme.backdrop(list, art_name)
    table.insert(list, Theme.box("bg_fill", 0, 0, Theme.W, Theme.H, Theme.PAL.bg))
    local handle = Theme.art(art_name)
    if handle then
        table.insert(list, Theme.img("bg_art", 0, 0, Theme.W, Theme.H, handle))
    end
end

-- Core pictures (weapon icons, portraits, enchantment icons) by their Core ID.
-- A handle is made once and reused by every screen.
local core_handles = {}

function Theme.core_sprite(sf2, sprite_id)
    if type(sprite_id) ~= "string" or sprite_id == "" then
        return nil
    end
    local handle = core_handles[sprite_id]
    if handle == nil then
        if type(sf2.assets.exists) == "function" and not sf2.assets.exists(sprite_id) then
            return nil
        end
        handle = sf2.assets.sprite(sprite_id)
        core_handles[sprite_id] = handle
    end
    return handle
end

-- A thin 1-2 px frame made of four boxes.
function Theme.frame(list, id, x, y, w, h, color, t, S)
    t = t or 2
    S = S or SCREEN
    table.insert(list, S.box(id .. "_t", x, y, w, t, color))
    table.insert(list, S.box(id .. "_b", x, y + h - t, w, t, color))
    table.insert(list, S.box(id .. "_l", x, y, t, h, color))
    table.insert(list, S.box(id .. "_r", x + w - t, y, t, h, color))
end

-- A dotted rule (a thin line when the art is off).
function Theme.rule(S, id, x, y, w, tint)
    local handle = Theme.art("fl_rule")
    if handle then
        return S.img(id, x, y, w, 4, handle, tint)
    end
    return S.box(id, x, y + 1, w, 1, tint)
end

function Theme.root(children)
    return {
        id = "fl_root", kind = "stack",
        x = 0, y = 0, width = Theme.W, height = Theme.H,
        children = children,
    }
end

-- string.upper only knows Latin letters; this one also raises Russian ones (UTF-8).
function Theme.upper(text)
    local s = string.upper(tostring(text or ""))
    s = s:gsub("\209\145", "\208\129")                                   -- ё -> Ё
    s = s:gsub("\208([\176-\191])", function(ch)                          -- а..п
        return "\208" .. string.char(string.byte(ch) - 32)
    end)
    s = s:gsub("\209([\128-\143])", function(ch)                          -- р..я
        return "\208" .. string.char(string.byte(ch) + 32)
    end)
    return s
end

-- 7986 -> "7 986"
function Theme.money(n)
    local s = tostring(math.floor(tonumber(n) or 0))
    local out = s:reverse():gsub("(%d%d%d)", "%1 "):reverse()
    return (out:gsub("^%s+", ""))
end

return Theme
