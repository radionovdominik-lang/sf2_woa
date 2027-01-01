local sf2 = require("sf2")
local KEYS = require("data.text_keys")

local M = {}
local handles = {}
for _, key in ipairs(KEYS) do
    -- Entrypoint/registration time only.  Runtime C.T/C.F use these handles.
    handles[key] = sf2.text.get(key)
end
M.INK = "#1F1A17"
M.WOOD = "#3B2416"
M.BRONZE = "#8B4A2B"
M.GOLD = "#C59B42"
M.PAPER = "#E4D2B0"
M.PAPER_LIGHT = "#F5EFE4"
M.CINNABAR = "#8C2D25"

function M.T(key)
    return sf2.text.read(handles[key] or key)
end

function M.F(key, ...)
    return string.format(sf2.text.read(handles[key] or key), ...)
end

function M.bg(name)
    return {
        kind = "image", id = "bg", sprite = sf2.assets.sprite("sprites/" .. name),
        width = 1280, height = 720,
    }
end

function M.text(id, value, w, h, size, color)
    return {
        kind = "text", id = id, width = w, height = h, text = value,
        style = { font_size = size or 20, text_align = "center", text_color = color or M.WOOD },
    }
end

function M.button(id, label, w, h, on_click, enabled)
    return {
        kind = "button", id = id, width = w, height = h, text = label,
        enabled = enabled ~= false, on_click = on_click,
        style = { font_size = 20, text_color = M.INK },
    }
end

function M.close()
    local view = require("ui.scroll_menu").current
    if view and sf2.ui.is_open(view) then sf2.ui.close(view) end
end

return M
