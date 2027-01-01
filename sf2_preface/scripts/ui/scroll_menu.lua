-- PREFACE scroll menu: title and four medallion tabs (v3.0 §9.1).
local sf2 = require("sf2")
local C = require("ui.common")
local audit = require("core.audit")

local M = {}
M.current = nil

local function go(view, module_name, opts)
    sf2.ui.close(view)
    M.current = nil
    require(module_name).open(opts)
end

function M.open()
    local function tab(id, icon, label, module_name, x)
        local children = {
            { kind = "image", id = id .. "_icon", sprite = sf2.assets.sprite("sprites/" .. icon),
              width = 160, height = 160 },
            C.button(id, label, 232, 56, function(view) go(view, module_name) end),
        }
        return {
            kind = "column", id = id .. "_tab", width = 240, height = 224, gap = 8,
            x = x, y = 26,
            children = children,
        }
    end
    local root = {
        kind = "stack", id = "preface_root", width = 1280, height = 720,
        alpha = 0, scale = 0.2, y = -70,
        children = {
            C.bg("map_preface_bg"),
            C.text("title", C.T("app.title"), 1100, 64, 54, C.INK),
            { kind = "text", id = "subtitle", width = 1040, height = 60, x = 0, y = -242,
              text = C.T("app.subtitle") .. " {br}" .. C.T("app.pick"),
              style = { font_size = 24, text_align = "center", text_color = C.WOOD } },
            tab("tab_dojo", "icon_dojo", C.T("menu.dojo"), "ui.dojo_view", -378),
            tab("tab_map", "icon_map", C.T("menu.map"), "ui.map_view", -126),
            tab("tab_inventory", "icon_inventory", C.T("menu.inventory"), "ui.inventory_view", 126),
            tab("tab_achievements", "icon_achievements", C.T("menu.achievements"), "ui.achievements_view", 378),
            C.text("footer", C.T("app.footer"), 800, 28, 18, C.WOOD),
            C.button("close", C.T("ui.close"), 180, 48, function(view) sf2.ui.close(view) end),
        },
    }
    -- Fix free coordinates: title/footer/close are in the stack and get y.
    root.children[2].y = -312
    root.children[8].y = 308
    root.children[8].x = -300
    root.children[9].y = 328
    root.children[9].x = 460
    local view = sf2.ui.open {
        id = "preface_main", mount = "modal", root = root,
        on_back = function(v) sf2.ui.close(v) end,
        on_close = function(v) if M.current == v then M.current = nil end end,
    }
    M.current = view
    -- Only alpha, uniform scale and y are tweened; no scale_y / height tween.
    sf2.ui.tween(view, "preface_root", { alpha = 1, scale = 1, y = 0 }, 0.35, { ease = "out" })
    audit.log("MENU opened: PREFACE scroll (4 tabs)")
    return view
end

return M
