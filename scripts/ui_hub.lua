-- The screens of the mod.
--   Safehouse hub      objective list top-left, money top-right, the operations map on the wall
--   Contract books     the closed books on the desk: the syndicates of the stage (take one)
--   Open book          who the syndicate is, its possible tasks, its regions on a map of the world
--   Contract map       the relief map of the world: pick the region of the next contract
--   Contract           the map closes in on the region: targets, rewards, tasks, departure
--   Guilded Quests     pick a prestige objective (1 of 3) on the briefing board
--   Black Market       the smuggler's stall, once per contract book, before the fight in its region
--   Arsenal            the glass stands: weapons, ranged weapons and magic, vouchers and enchantments
--   Enchantment        pick 1 of the 3 enchantments a voucher gives
--   Settings           language, menu music, animations, the task list and the health bars of a fight
--   Report             what the contract paid, which tasks were done, the drops

local Theme = require("theme")
local Lang = require("lang")
local tr = Lang.t

local UIHub = {}

local PAL = Theme.PAL
local box, lbl, btn, img, hit = Theme.box, Theme.lbl, Theme.btn, Theme.img, Theme.hit

local DEFAULT_ICON = "core:ui/items/weapon6.img_weapon_golden_katana"

local active_report_view = nil

-- Arsenal UI session state: the selected cabinet (catalog key) and the last message
local inv_selected_key = nil
local inv_note = ""
-- Desk, book and map UI session state
local desk_focus_id = nil         -- the book under the brackets on the desk
local book_preview_id = nil       -- the book opened on the desk before it is taken
local map_focus_id = nil          -- the region picked on the contract map
local map_zoom_from = nil         -- the region the map pulls back from when it is opened
local contract_settled = false    -- the contract screen is reopened as it was, without the zoom
-- Enchantment screen: the weapon and the voucher tier being used
local ench_key, ench_tier = nil, nil
-- The screen shown last: a screen that is only redrawn does not play its entrance again.
local last_view_id = nil

local function sprite_for(sf2, sprite_id)
    return Theme.core_sprite(sf2, sprite_id) or Theme.core_sprite(sf2, DEFAULT_ICON)
end

local function add(list, node)
    list[#list + 1] = node
    return node
end

-- The screens of the mod are never closed before the next one is up: the new screen opens on top,
-- the one it covers stays under it until the change after that, and a plain dark screen lies under
-- them all. So the dojo cannot show through, whatever the player presses.
local floor_view, under_view, top_view = nil, nil, nil

local function drop(sf2, view)
    if view ~= nil and sf2.ui.is_open(view) then
        sf2.ui.close(view)
    end
end

-- Takes every screen of the mod away.
function UIHub.close_all(sf2)
    local views = { top_view, under_view, floor_view }
    floor_view, under_view, top_view = nil, nil, nil
    last_view_id = nil
    active_report_view = nil
    -- the lowest screen goes last
    for i = 1, 3 do
        drop(sf2, views[i])
    end
end

-- The game refuses a screen whose id is already open, and a covered screen stays open for one more
-- change: Hub -> Arsenal -> Hub would open the Hub twice. So every opening gets an id of its own.
local surface_no = 0

local function surface_id(id)
    surface_no = surface_no % 99 + 1
    return id .. "_" .. tostring(surface_no)
end

local function leave_music(sf2, deps)
    if deps.music then
        local second = deps.music.leave(sf2)
        if second then
            deps.save_music(second)
        end
    end
end

-- The player leaves the menu (the button, Back or Escape).
local function leave_menu(sf2, deps)
    UIHub.close_all(sf2)
    leave_music(sf2, deps)
end

local function screen_closed(sf2, deps, reason)
    if reason == "scene" or reason == "destroyed" then
        floor_view, under_view, top_view = nil, nil, nil
        last_view_id = nil
        active_report_view = nil
        if deps.music then
            deps.music.lost(sf2, true)
        end
    elseif reason == "error" then
        -- A closing screen may stop sounds, but not start any: no fading tail here.
        UIHub.close_all(sf2)
        if deps.music then
            deps.music.lost(sf2, false)
            deps.music.settle(sf2)
        end
    end
end

local function open_floor(sf2, deps)
    if floor_view ~= nil and sf2.ui.is_open(floor_view) then
        return
    end
    local fill = box("floor_fill", 0, 0, Theme.W, Theme.H, PAL.bg)
    fill.scale = 2.5
    floor_view = sf2.ui.open {
        id = "freelancer_floor",
        mount = "modal",
        root = Theme.root({ fill }),
        on_back = function()
            leave_menu(sf2, deps)
        end,
        on_close = function(_, reason)
            screen_closed(sf2, deps, reason)
        end,
    }
end

-- Opens a screen. The backdrop stays put; everything else sits on one layer that fades and
-- slides in when the screen is new. opts.animate = false leaves the entrance to the caller,
-- who gets the view and whether the screen is new in opts.after(view, fresh).
local function open_view(sf2, deps, id, children, opts)
    opts = opts or {}
    open_floor(sf2, deps)
    local fresh = (id ~= last_view_id) or opts.replay == true
    last_view_id = id
    local moving = fresh and Theme.can_animate(sf2)

    local root_children = {}
    local layer = Theme.layer("fl_layer")
    local has_art, has_fill = false, false
    for i = 1, #children do
        local node = children[i]
        if node.id == "bg_fill" then
            -- wide enough for screens wider than 16:9
            node.scale = 2.5
            has_fill = true
            root_children[#root_children + 1] = node
        elseif node.id == "bg_art" then
            has_art = true
            if moving then
                node.alpha = 0
            end
            root_children[#root_children + 1] = node
        else
            layer.children[#layer.children + 1] = node
        end
    end
    -- The new screen melts out of the one it covers.
    local melt = moving and has_fill and has_art and top_view ~= nil
    if melt then
        root_children[1].alpha = 0
    end
    local slide = moving and opts.animate ~= false
    if slide then
        layer.alpha = 0
        layer.y = 16
    end
    root_children[#root_children + 1] = layer

    local view = sf2.ui.open {
        id = surface_id(id),
        mount = "modal",
        root = Theme.root(root_children),
        on_back = function()
            leave_menu(sf2, deps)
        end,
        on_close = function(_, reason)
            screen_closed(sf2, deps, reason)
        end,
    }
    local covered = under_view
    under_view, top_view = top_view, view
    drop(sf2, covered)

    if melt then
        Theme.tween(sf2, view, "bg_fill", { alpha = 1 }, 0.25)
    end
    if moving and has_art then
        Theme.tween(sf2, view, "bg_art", { alpha = 1 }, melt and 0.25 or 0.4)
    end
    if slide then
        Theme.tween(sf2, view, "fl_layer", { alpha = 1, y = 0 }, 0.35, 0.05)
    end
    if type(opts.after) == "function" then
        opts.after(view, fresh)
    end
    if deps.music then
        deps.music.enter(sf2, deps.load_music())
    end
    return view
end

local function weapon_line(deps, item)
    if not item then
        return tr("БЕЗ ОРУЖИЯ (КУЛАКИ)")
    end
    local text = Theme.upper(deps.inventory.get_display_name(item))
    local ench = deps.vouchers.item_enchant(item)
    if ench then
        text = text .. " [" .. Theme.upper(ench.name) .. "]"
    end
    return text
end

local function stage_line(state, target)
    return tr("ЭТАП ") .. tostring(state.stage_index) .. "  •  " .. Theme.upper(target.label)
end

local function power_pct(tpl)
    return math.floor((tpl.power - 1) * 100 + 0.5)
end

-- "Обычное 40%  •  Необычное 30%  •  Редкое 20%"
local function rarity_odds(drop_table, catalog)
    local parts = {}
    for i = 1, #drop_table do
        parts[#parts + 1] = catalog.rarity_meta(drop_table[i].id).label .. " " .. tostring(drop_table[i].weight) .. "%"
    end
    return table.concat(parts, "  •  ")
end

-- Starts the fight of the armed contract (through the map scene when needed).
local function start_contract_fight(sf2, deps)
    leave_music(sf2, deps)
    local st = deps.load_state()
    if not deps.battles.launch_contract(sf2, st) then
        local st2 = deps.load_state()
        st2.awaiting_fight = false
        deps.save_state(st2)
        UIHub.open_hub(sf2, deps)
    end
end

-- ============================================================================
-- SHARED PIECES: corner lines, the purse, the progress of the stage
-- ============================================================================
-- One line in the top-left corner: a small picture and a text.
local function corner_row(list, id, row, art_name, tint, text, text_color)
    local y = 20 + (row - 1) * 26
    add(list, Theme.icon(Theme, id .. "_i", 24, y + 1, 20, art_name, tint or PAL.white))
    add(list, lbl(id, 52, y, 640, 22, text, 13, text_color or PAL.white, "left"))
end

-- The purse in the top-right corner.
local function corner_money(list, state)
    add(list, lbl("cm_money", 1000, 18, 222, 24, Theme.money(state.money), 16, PAL.white, "right"))
    add(list, box("cm_tile", 1232, 20, 22, 20, PAL.white))
    add(list, lbl("cm_tile_t", 1232, 21, 22, 18, tr("Д"), 11, PAL.navy_ink, "center"))
end

-- The marks of the stage: one per syndicate, then the leader (two at the end of the campaign).
local function stage_marks(state)
    local marks = {}
    local pips = state.syndicates_in_stage
    local bosses = (pips >= 6) and 2 or 1
    local boss_phase = state.boss_pending or state.final_boss_index > 0
    for i = 1, pips do
        local s = "todo"
        if i < state.syndicate_index or boss_phase then
            s = "done"
        elseif i == state.syndicate_index then
            s = "current"
        end
        marks[#marks + 1] = { boss = false, state = s }
    end
    for j = 1, bosses do
        local s = "todo"
        if state.final_boss_index > j then
            s = "done"
        elseif (state.boss_pending and j == 1) or state.final_boss_index == j then
            s = "current"
        end
        marks[#marks + 1] = { boss = true, state = s }
    end
    return marks
end

-- Draws the marks in a row starting at x (or centred on cx when centre = true).
-- col = { done, current, todo, boss } tints. Returns the width of the row.
local function draw_marks(list, prefix, state, x, y, size, col, centre)
    local marks = stage_marks(state)
    local gap = math.floor(size * 0.22)
    local width = #marks * size + (#marks - 1) * gap
    if centre then
        x = x - width * 0.5
    end
    for i = 1, #marks do
        local m = marks[i]
        local art = m.boss and "fl_pip_boss" or ((m.state == "done") and "fl_pip_fill" or "fl_pip")
        local tint = col.todo
        if m.state == "done" then
            tint = col.done
        elseif m.state == "current" then
            tint = m.boss and col.boss or col.current
        end
        local grow = (m.state == "current") and 6 or 0
        add(list, Theme.icon(Theme, prefix .. tostring(i), x + (i - 1) * (size + gap) - grow * 0.5, y - grow * 0.5,
            size + grow, art, tint))
    end
    return width
end

local MARKS_DARK = { done = "#FFFFFF", current = "#FFFFFF", todo = "#FFFFFF66", boss = "#FF4A55" }
local MARKS_INK = { done = "#141518", current = "#141518", todo = "#14151866", boss = "#B01E26" }

local function task_icon(quest)
    return "fl_ico_" .. tostring(type(quest) == "table" and quest.tag or "target")
end

-- ============================================================================
-- SAFEHOUSE HUB
-- ============================================================================
-- The wall map: centred, half transparent, so the concrete shows through.
local WALL_X, WALL_Y, WALL_W, WALL_H = 384, 152, 512, 288

function UIHub.open_hub(sf2, deps)
    local state = deps.load_state()
    if type(state.pending_report) == "table" then
        UIHub.open_report(sf2, deps)
        return
    end

    local phase = deps.contracts.phase(state)
    local target = deps.contracts.current_target(state)
    local pack = target.pack
    local equipped = deps.inventory.equipped(state, "weapon")

    local c = {}
    Theme.backdrop(c, "fl_room")

    -- The operations map on the back wall: the regions of the book taken for the stage.
    local wall_art = Theme.art("fl_map")
    if wall_art then
        add(c, box("hub_wall_bg", WALL_X - 6, WALL_Y - 6, WALL_W + 12, WALL_H + 12, "#02080780"))
        add(c, img("hub_wall", WALL_X, WALL_Y, WALL_W, WALL_H, wall_art, nil, 0.78))
        Theme.frame(c, "hub_wall_fr", WALL_X - 6, WALL_Y - 6, WALL_W + 12, WALL_H + 12, "#2C8F7CA0", 1)
        add(c, lbl("hub_wall_h", WALL_X - 6, WALL_Y + WALL_H + 12, WALL_W + 12, 18,
            (phase == "choose_pack") and tr("ОПЕРАТИВНАЯ КАРТА  •  КНИГА НЕ ВЫБРАНА")
                or (tr("ОПЕРАТИВНАЯ КАРТА  •  ") .. Theme.upper(pack.pack_name)),
            10, PAL.teal, "center"))
        local list_t = deps.territories.LIST
        local scale = WALL_W / Theme.W
        for i = 1, #list_t do
            local t = list_t[i]
            local mx, my = WALL_X + t.map_x * scale, WALL_Y + t.map_y * scale
            local status = (phase == "choose_pack") and "absent" or deps.contracts.territory_status(state, t.id)
            local p = "hub_d" .. tostring(i)
            if status == "open" then
                local chosen = (state.selected_pack_id == t.id)
                if chosen and Theme.art("fl_glow") then
                    add(c, img(p .. "_g", mx - 22, my - 22, 44, 44, Theme.art("fl_glow"), target.is_boss and PAL.red_text or PAL.teal, 0.9))
                end
                local size = chosen and 16 or 11
                add(c, Theme.icon(Theme, p, mx - size * 0.5, my - size * 0.5, size, "fl_dot",
                    chosen and PAL.white or (target.is_boss and PAL.red_text or PAL.teal)))
            elseif status == "done" then
                add(c, Theme.icon(Theme, p, mx - 4, my - 4, 8, "fl_dot", PAL.dim))
            else
                add(c, Theme.icon(Theme, p, mx - 3, my - 3, 6, "fl_dot", "#5FF0D040"))
            end
        end
    end

    -- Objective list, top-left.
    local row = 1
    local main_text, hint, map_label
    if phase == "choose_pack" then
        main_text = tr("ВЫБЕРИ КНИГУ КОНТРАКТОВ")
        hint = tr("Новый этап. На столе лежат книги контрактов: открой, изучи и возьми одну.")
        map_label = tr("КНИГИ КОНТРАКТОВ")
    elseif phase == "choose_territory" then
        main_text = tr("ВЫБЕРИ КОНТРАКТ НА КАРТЕ")
        hint = tr("Задания необязательны, но за них хорошо платят. Открой карту и выбери регион.")
        map_label = tr("КАРТА КОНТРАКТОВ")
    else
        main_text = tr("ПОДГОТОВЬСЯ И ОТПРАВЛЯЙСЯ: ") .. Theme.upper(target.territory and target.territory.name or "")
        hint = tr("Контракт выбран. Проверь снаряжение на стене и отправляйся с карты.")
        map_label = tr("КАРТА КОНТРАКТОВ")
    end
    corner_row(c, "hub_o_main", row, "fl_ico_target", PAL.red_text, main_text, PAL.white)
    row = row + 1
    corner_row(c, "hub_o_gear", row, "fl_ico_weapon", PAL.teal,
        tr("В РУКАХ: ") .. weapon_line(deps, equipped) .. tr("   •   АРСЕНАЛ: ")
        .. tostring(deps.inventory.owned_count(state)) .. "/" .. tostring(deps.inventory.MAX_STASH_SIZE),
        PAL.white)
    row = row + 1

    if phase == "ready" then
        local obj = deps.contracts.objectives(state)
        if obj.prestige then
            corner_row(c, "hub_o_pres", row, "fl_ico_prestige", PAL.prestige,
                obj.prestige.title .. " (+" .. tostring(obj.prestige.fragments) .. tr(" ФРАГМ.)"), PAL.white)
        else
            corner_row(c, "hub_o_pres", row, "fl_ico_prestige", PAL.dim, tr("ПРЕСТИЖ-ЗАДАНИЕ НЕ ВЫБРАНО"), PAL.muted)
        end
        row = row + 1
        for i = 1, #obj.payout do
            corner_row(c, "hub_o_pay" .. tostring(i), row, task_icon(obj.payout[i]), PAL.white,
                Theme.upper(obj.payout[i].title) .. " (+" .. Theme.money(obj.payout[i].money) .. ")", PAL.white)
            row = row + 1
        end
    end
    if phase ~= "choose_pack" then
        local who = tr("ЦЕЛЬ: ") .. Theme.upper(target.title)
        if phase == "ready" and not target.is_boss then
            who = who .. tr("  •  ЦЕЛЕЙ: ") .. tostring(target.target_count)
        end
        corner_row(c, "hub_o_intel", row, "fl_ico_region", PAL.dim, who, PAL.muted)
    end

    -- Money and resources, top-right.
    add(c, lbl("hub_money", 980, 18, 276, 34, Theme.money(state.money), 26, PAL.money, "right"))
    add(c, lbl("hub_money_l", 980, 50, 276, 20, tr("ДЕНЬГИ"), 11, PAL.muted, "right"))
    add(c, lbl("hub_res", 800, 74, 456, 22,
        "BLOOD CRYSTALS " .. tostring(state.blood_crystals)
        .. tr("   •   ВАУЧЕРЫ ") .. tostring(deps.vouchers.total(state))
        .. tr("   •   ЧАСТИ ВАУЧЕРОВ ") .. tostring(deps.vouchers.fragments_total(state)),
        12, PAL.muted, "right"))
    add(c, lbl("hub_hp", 880, 98, 376, 22, tr("ЗДОРОВЬЕ ") .. tostring(state.player_hp_pct) .. "%", 12,
        state.player_hp_pct < 50 and PAL.red_text or PAL.teal, "right"))

    -- Stage progress: one mark per syndicate, then the leader.
    add(c, lbl("hub_stage", 700, 20, 280, 18, stage_line(state, target), 11, PAL.muted, "center"))
    draw_marks(c, "hub_pip", state, 840, 44, 22, MARKS_DARK, true)

    -- Caption and the four actions at the foot of the screen.
    add(c, box("hub_cap_bg", 240, 566, 800, 44, PAL.strip))
    add(c, lbl("hub_cap", 250, 568, 780, 40, hint, 15, PAL.white, "center"))
    add(c, btn("hub_map", 200, 630, 300, 60, map_label, function(view)
        UIHub.open_contracts(sf2, deps)
    end, PAL.red, PAL.white, 16))
    add(c, btn("hub_inv", 516, 630, 190, 60, tr("АРСЕНАЛ"), function(view)
        UIHub.open_inventory(sf2, deps)
    end, PAL.button, PAL.white, 16))
    add(c, btn("hub_set", 722, 630, 190, 60, tr("НАСТРОЙКИ"), function(view)
        UIHub.open_settings(sf2, deps)
    end, PAL.button, PAL.white, 16))
    add(c, btn("hub_close", 928, 630, 152, 60, tr("ВЫЙТИ"), function(view)
        leave_menu(sf2, deps)
    end, PAL.button, PAL.muted, 15))

    open_view(sf2, deps, "freelancer_hub", c)
end

-- ============================================================================
-- SETTINGS
-- ============================================================================
local MUSIC_STEPS = { 0, 10, 25, 40, 55, 70, 85, 100 }

function UIHub.open_settings(sf2, deps)
    local set = deps.load_settings()
    local c = {}
    Theme.backdrop(c, "fl_board")
    add(c, lbl("st_title", 180, 26, 920, 36, tr("НАСТРОЙКИ"), 26, PAL.white, "left"))
    add(c, lbl("st_sub", 180, 64, 920, 24, tr("Меняются сразу и хранятся вместе с сохранением."), 13, PAL.muted, "left"))
    add(c, box("st_rule", 180, 98, 920, 2, PAL.teal))

    local function change(field, value)
        return function()
            local now = deps.load_settings()
            now[field] = value
            deps.save_settings(now)
            inv_note = ""
            UIHub.open_settings(sf2, deps)
        end
    end
    local row = 0
    local function line(id, title, about)
        local y = 118 + row * 88
        row = row + 1
        add(c, box("st_" .. id .. "_bg", 180, y, 920, 78, PAL.card))
        add(c, box("st_" .. id .. "_bar", 180, y, 4, 78, PAL.teal))
        add(c, lbl("st_" .. id .. "_t", 204, y + 12, 520, 26, title, 18, PAL.white, "left"))
        add(c, lbl("st_" .. id .. "_d", 204, y + 42, 520, 22, about, 12, PAL.muted, "left"))
        return y + 17
    end
    local function pick(id, x, y, w, text, chosen, on_click)
        add(c, btn(id, x, y, w, 44, text, on_click, chosen and PAL.red or PAL.button, chosen and PAL.white or PAL.muted, 14))
    end
    local function switch(id, title, about, field)
        local y = line(id, title, about)
        pick("st_" .. id .. "_on", 744, y, 164, tr("ВКЛ"), set[field], change(field, true))
        pick("st_" .. id .. "_off", 916, y, 164, tr("ВЫКЛ"), not set[field], change(field, false))
    end

    local y = line("lang", tr("Язык"), tr("Все тексты мода, имена противников и задания в бою."))
    pick("st_lang_ru", 744, y, 164, "РУССКИЙ", Lang.current == "ru", change("lang", "ru"))
    pick("st_lang_en", 916, y, 164, "ENGLISH", Lang.current == "en", change("lang", "en"))

    y = line("music", tr("Музыка меню"), tr("A World of Assassination. При 0% играет обычная музыка додзё."))
    local at = 1
    for i = 1, #MUSIC_STEPS do
        if MUSIC_STEPS[i] <= set.music then at = i end
    end
    local less, more = btn("st_music_less", 744, y, 60, 44, "-", change("music", MUSIC_STEPS[math.max(1, at - 1)]), PAL.button, PAL.white, 20),
        btn("st_music_more", 1020, y, 60, 44, "+", change("music", MUSIC_STEPS[math.min(#MUSIC_STEPS, at + 1)]), PAL.button, PAL.white, 20)
    less.enabled = at > 1
    more.enabled = at < #MUSIC_STEPS
    add(c, less)
    add(c, more)
    add(c, lbl("st_music_v", 812, y + 8, 200, 28, tostring(set.music) .. "%", 18, set.music > 0 and PAL.teal or PAL.muted, "center"))

    switch("anim", tr("Анимации меню"), tr("Плавное появление экранов и приближение карты."), "animate")
    switch("hud", tr("Задания в бою"), tr("Список заданий в углу экрана во время боя."), "fight_hud")
    switch("bars", tr("Полоски здоровья"), tr("Штрихкод на контрактах. ВЫКЛ возвращает обычные полоски игры."), "hp_bars")

    add(c, btn("st_back", 500, 596, 280, 56, tr("НАЗАД"), function()
        UIHub.open_hub(sf2, deps)
    end, PAL.red, PAL.white, 15))
    open_view(sf2, deps, "freelancer_settings", c)
end

-- Where "contracts" leads from the hub and from the screens around a contract.
function UIHub.open_contracts(sf2, deps)
    local state = deps.load_state()
    if deps.contracts.phase(state) == "choose_pack" then
        UIHub.open_packs(sf2, deps)
    elseif contract_settled and map_focus_id ~= nil
        and deps.contracts.territory_status(state, map_focus_id) == "open" then
        UIHub.open_contract(sf2, deps)
    else
        contract_settled = false
        UIHub.open_map(sf2, deps)
    end
end

-- ============================================================================
-- CONTRACT BOOKS ON THE DESK (take the syndicate of the stage)
-- ============================================================================
-- Every book lies a little askew.
local BOOK_TILT = { -2.4, 1.2, -1.0, 1.8, 2.0, -1.6, 1.0, -2.2 }
-- The cover inside the picture of the book (assets/textures/fl_book.png), as shares of its size.
local COVER_X, COVER_Y, COVER_W, COVER_H = 0.130, 0.044, 0.783, 0.806

-- Where the books lie: up to four in a row, two rows when there are more.
local function desk_slots(n)
    local cols = (n <= 4) and n or math.ceil(n / 2)
    local rows = math.ceil(n / cols)
    local bw, bh, gap_x, gap_y, top
    if rows == 1 then
        bw, bh, gap_x, gap_y, top = 300, 400, 36, 0, 150
    else
        bw, bh, gap_x, gap_y, top = 228, 304, 30, 10, 64
    end
    local slots = {}
    for i = 1, n do
        local col = (i - 1) % cols
        local row = math.floor((i - 1) / cols)
        local in_row = (row < rows - 1) and cols or (n - cols * (rows - 1))
        local row_w = in_row * bw + (in_row - 1) * gap_x
        slots[i] = {
            x = (Theme.W - row_w) * 0.5 + col * (bw + gap_x),
            y = top + row * (bh + gap_y),
            w = bw, h = bh,
            tilt = BOOK_TILT[((i - 1) % #BOOK_TILT) + 1],
            small = rows > 1,
        }
    end
    return slots
end

function UIHub.open_packs(sf2, deps)
    local state = deps.load_state()
    if deps.contracts.phase(state) ~= "choose_pack" then
        UIHub.open_map(sf2, deps)
        return
    end
    local offer = deps.packs.offer(state)
    local slots = desk_slots(#offer)
    local bosses = (state.syndicates_in_stage >= 6) and tr("2 ФИНАЛЬНЫХ ГЛАВАРЯ") or tr("ГЛАВАРЬ")
    local book_art = Theme.art("fl_book")

    -- The book under the brackets: the one looked at last, else the first.
    local focus_index = 1
    for i = 1, #offer do
        if offer[i].id == desk_focus_id then
            focus_index = i
        end
    end
    desk_focus_id = offer[focus_index].id

    local c = {}
    Theme.backdrop(c, "fl_desk")

    corner_row(c, "pk_o_main", 1, "fl_ico_target", PAL.white, tr("ВЫБЕРИ КНИГУ КОНТРАКТОВ"), PAL.white)
    add(c, lbl("pk_o_sub", 52, 42, 420, 18,
        tr("ЭТАП ") .. tostring(state.stage_index) .. tr("  •  СИНДИКАТОВ: ") .. tostring(state.syndicates_in_stage)
        .. tr("  •  В КОНЦЕ: ") .. bosses, 10, PAL.muted, "left"))
    draw_marks(c, "pk_pip", state, Theme.W * 0.5, 22, 20, MARKS_DARK, true)
    corner_money(c, state)

    -- Where the brackets go for a slot: around the cover, with a small margin.
    local function bracket_rect(s)
        local m = s.small and 9 or 12
        return s.x + s.w * COVER_X - m, s.y + s.h * COVER_Y - m, s.w * COVER_W + m * 2, s.h * COVER_H + m * 2
    end

    local function info_text(pk)
        return Theme.upper(pk.pack_name) .. "  •  " .. Theme.upper(pk.bonus_label)
    end

    local function open_book(view, pack_id)
        book_preview_id = pack_id
        UIHub.open_book(sf2, deps)
    end

    -- Pressing a book moves the brackets to it; pressing the book under the brackets opens it.
    local function press(view, index)
        local pk = offer[index]
        if desk_focus_id == pk.id then
            open_book(view, pk.id)
            return
        end
        local old = focus_index
        focus_index = index
        desk_focus_id = pk.id
        local s = slots[index]
        local bx, by, bw, bh = bracket_rect(s)
        Theme.tween(sf2, view, "bk" .. tostring(old), { scale = 1, rotation = slots[old].tilt }, 0.3)
        Theme.tween(sf2, view, "bk" .. tostring(index), { scale = 1.05, rotation = 0 }, 0.3)
        Theme.tween(sf2, view, "pk_brk", { x = Theme.cx(bx, bw), y = Theme.cy(by, bh) }, 0.28, 0, "in_out")
        sf2.ui.update(view, "pk_info", { text = info_text(pk) })
    end

    for i = 1, #offer do
        local pk = offer[i]
        local s = slots[i]
        local p = "bk" .. tostring(i)
        local book, B = Theme.group(p, s.x, s.y, s.w, s.h)
        local kids = book.children
        if book_art then
            add(kids, B.img(p .. "_art", 0, 0, s.w, s.h, book_art))
        else
            add(kids, B.box(p .. "_art", s.w * COVER_X, s.h * COVER_Y, s.w * COVER_W, s.h * COVER_H, PAL.leather))
        end
        local cx0, cy0 = s.w * COVER_X, s.h * COVER_Y
        local cw, ch = s.w * COVER_W, s.h * COVER_H
        local emb = Theme.art(pk.emblem)
        local es = cw * 0.60
        if emb then
            add(kids, B.img(p .. "_emb", cx0 + (cw - es) * 0.5, cy0 + ch * 0.07, es, es, emb))
        else
            add(kids, B.img(p .. "_emb", cx0 + (cw - es * 0.7) * 0.5, cy0 + ch * 0.10, es * 0.7, es * 0.7, sprite_for(sf2, pk.icon)))
        end
        local my = cy0 + ch * 0.60
        local f_motto, f_name = s.small and 8 or 10, s.small and 14 or 18
        add(kids, B.box(p .. "_l1", cx0 + cw * 0.06, my + f_motto * 0.8, cw * 0.09, 1, "#FFFFFFB3"))
        add(kids, B.box(p .. "_l2", cx0 + cw * 0.85, my + f_motto * 0.8, cw * 0.09, 1, "#FFFFFFB3"))
        add(kids, B.lbl(p .. "_motto", cx0 + cw * 0.16, my, cw * 0.68, f_motto * 2 + 2, Theme.upper(pk.motto), f_motto, "#FFFFFFD9", "center"))
        add(kids, B.lbl(p .. "_name", cx0 + cw * 0.05, my + f_motto * 2 + 2, cw * 0.90, f_name * 2.7, Theme.upper(pk.pack_name), f_name, PAL.white, "center"))
        add(kids, B.box(p .. "_l3", cx0 + cw * 0.10, my + f_motto * 2 + 6 + f_name * 2.7, cw * 0.80, 1, "#FFFFFFB3"))
        local index = i
        add(kids, B.hit(p .. "_hit", cx0, cy0, cw, ch, function(view)
            press(view, index)
        end))

        book.rotation = (i == focus_index) and 0 or s.tilt
        if i == focus_index then
            book.scale = 1.05
        end
        Theme.from(sf2, book, { alpha = 0, dy = 34 })
        add(c, book)
    end

    -- The brackets around the book that will be opened.
    do
        local bx, by, bw, bh = bracket_rect(slots[focus_index])
        local brk
        if Theme.art("fl_brackets") then
            brk = img("pk_brk", bx, by, bw, bh, Theme.art("fl_brackets"))
        else
            brk = box("pk_brk", bx, by + bh - 3, bw, 3, PAL.white)
        end
        Theme.from(sf2, brk, { alpha = 0, scale = 1.12 })
        add(c, brk)
    end

    add(c, btn("pk_open", 24, 672, 150, 36, tr("ОТКРЫТЬ"), function(view)
        open_book(view, desk_focus_id)
    end, PAL.red, PAL.white, 13))
    add(c, btn("pk_back", 184, 672, 150, 36, tr("НАЗАД"), function(view)
        UIHub.open_hub(sf2, deps)
    end, PAL.button, PAL.white, 13))
    add(c, lbl("pk_info", 700, 680, 556, 20, info_text(offer[focus_index]), 12, PAL.white, "right"))

    open_view(sf2, deps, "freelancer_packs", c, {
        animate = false,
        after = function(view, fresh)
            if not Theme.can_animate(sf2) then
                return
            end
            -- The books are dealt onto the desk one after another.
            for i = 1, #offer do
                local s = slots[i]
                local delay = fresh and (0.08 + (i - 1) * 0.06) or 0
                Theme.tween(sf2, view, "bk" .. tostring(i), { alpha = 1, y = Theme.cy(s.y, s.h) }, fresh and 0.5 or 0.01, delay)
            end
            Theme.tween(sf2, view, "pk_brk", { alpha = 1, scale = 1 }, fresh and 0.4 or 0.01, fresh and (0.2 + #offer * 0.06) or 0)
        end,
    })
end

-- ============================================================================
-- THE OPEN CONTRACT BOOK (the syndicate on the left page, its regions on the right)
-- ============================================================================
-- Must match the pages painted into assets/textures/fl_book_open.png.
local PAGE_L, PAGE_R, PAGE_W = 108, 672, 500
local INK_MAP_W, INK_MAP_H = 472, 265.5

function UIHub.open_book(sf2, deps)
    local state = deps.load_state()
    if type(state.pending_report) == "table" then
        UIHub.open_report(sf2, deps)
        return
    end

    -- Before a book is taken the screen shows the book picked on the desk;
    -- afterwards it shows the book of the stage, to read it again.
    local preview = deps.contracts.phase(state) == "choose_pack"
    local pack = nil
    if preview then
        local offer = deps.packs.offer(state)
        for i = 1, #offer do
            if offer[i].id == book_preview_id then
                pack = offer[i]
            end
        end
        if not pack then
            UIHub.open_packs(sf2, deps)
            return
        end
    else
        pack = deps.packs.resolve(state)
    end

    local c = {}
    if Theme.art("fl_book_open") then
        Theme.backdrop(c, "fl_book_open")
    else
        Theme.backdrop(c, "fl_desk")
        add(c, box("bo_cover", 60, 34, 1160, 652, PAL.leather))
        add(c, box("bo_pages", 80, 48, 1120, 624, PAL.paper))
        add(c, box("bo_gutter", 638, 48, 4, 624, PAL.ink_line))
    end

    -- ---------------- Left page: who they are and what they may ask for ----------------
    local left = Theme.layer("bo_left")
    local L = left.children
    add(L, lbl("bo_kind", PAGE_L, 62, PAGE_W, 16, tr("СИНДИКАТ"), 11, PAL.ink_soft, "left"))
    add(L, lbl("bo_title", PAGE_L, 76, PAGE_W, 42, Theme.upper(pack.pack_name), 30, PAL.ink, "left"))
    add(L, Theme.rule(Theme, "bo_rule1", PAGE_L, 122, PAGE_W, PAL.ink_soft))
    add(L, lbl("bo_about", PAGE_L, 132, PAGE_W, 66, pack.about or "", 13, PAL.ink, "left"))
    add(L, lbl("bo_way_h", PAGE_L, 204, PAGE_W, 16, tr("ПОЧЕРК"), 11, PAL.ink_soft, "left"))
    add(L, lbl("bo_way", PAGE_L, 218, PAGE_W, 32, Theme.upper(pack.motto), 21, PAL.ink, "left"))
    add(L, Theme.rule(Theme, "bo_rule2", PAGE_L, 254, PAGE_W, PAL.ink_soft))
    add(L, lbl("bo_task_h", PAGE_L, 262, PAGE_W, 16, tr("ВОЗМОЖНЫЕ ЗАДАНИЯ"), 11, PAL.ink_soft, "left"))

    -- The tasks the book favours are written large, the rest small.
    local tags = {}
    for i = 1, #pack.task_tags do
        tags[pack.task_tags[i]] = true
    end
    local y = 284
    local n = 0
    local function task_row(q, big)
        n = n + 1
        local p = "bo_t" .. tostring(n)
        local tile = big and 22 or 16
        local row_h = big and 30 or 22
        add(L, box(p .. "_bg", PAGE_L, y + (row_h - tile) * 0.5, tile, tile, PAL.ink))
        add(L, Theme.icon(Theme, p .. "_i", PAGE_L + 2, y + (row_h - tile) * 0.5 + 2, tile - 4, task_icon(q), PAL.white))
        add(L, lbl(p, PAGE_L + tile + 8, y + (big and 3 or 2), PAGE_W - tile - 8, row_h - 4,
            q.title .. " (+" .. Theme.money(q.money) .. ")", big and 16 or 11, PAL.ink, "left"))
        y = y + row_h
    end
    local all = deps.quests.PAYOUT
    for i = 1, #all do
        if tags[all[i].tag] then
            task_row(all[i], true)
        end
    end
    for i = 1, #all do
        if not tags[all[i].tag] and y <= 508 then
            task_row(all[i], false)
        end
    end

    add(L, Theme.rule(Theme, "bo_rule3", PAGE_L, 540, PAGE_W, PAL.ink_soft))
    add(L, lbl("bo_bonus_h", PAGE_L, 548, PAGE_W, 16, tr("ЧТО ДАЁТ ЭТА КНИГА"), 11, PAL.ink_soft, "left"))
    add(L, lbl("bo_bonus", PAGE_L, 564, PAGE_W, 26, Theme.upper(pack.bonus_label), 17, PAL.ink_red, "left"))

    -- ---------------- Right page: the stage and the regions on the map ----------------
    local right = Theme.layer("bo_right")
    local R = right.children
    add(R, lbl("bo_prog_h", PAGE_R, 62, PAGE_W, 16, tr("ПРОГРЕСС ЭТАПА ") .. tostring(state.stage_index), 11, PAL.ink_soft, "left"))
    draw_marks(R, "bo_pip", state, PAGE_R, 88, 20, MARKS_INK, false)
    add(R, Theme.rule(Theme, "bo_rule4", PAGE_R, 122, PAGE_W, PAL.ink_soft))

    local map_x, map_y = PAGE_R + (PAGE_W - INK_MAP_W) * 0.5, 134
    local ink_map = Theme.art("fl_map_ink")
    if ink_map then
        add(R, img("bo_map", map_x, map_y, INK_MAP_W, INK_MAP_H, ink_map))
    else
        add(R, box("bo_map", map_x, map_y, INK_MAP_W, INK_MAP_H, PAL.ink_ghost))
    end
    -- the emblem of the syndicate, pale, in the corner of the page
    if Theme.art(pack.emblem) then
        add(R, img("bo_mark", PAGE_R + PAGE_W - 236, 432, 230, 230, Theme.art(pack.emblem), PAL.ink, 0.10))
    end
    add(R, Theme.rule(Theme, "bo_rule5", PAGE_R, 410, PAGE_W, PAL.ink_soft))
    add(R, lbl("bo_reg_h", PAGE_R, 418, PAGE_W, 16, tr("РЕГИОНЫ"), 11, PAL.ink_soft, "left"))

    local ids = deps.packs.territories_for(pack, state)
    local scale = INK_MAP_W / Theme.W
    local two_cols = #ids > 5
    local dots = {}
    for i = 1, #ids do
        local t = deps.territories.get(ids[i])
        if t then
            local p = "bo_r" .. tostring(i)
            local status = preview and "open" or deps.contracts.territory_status(state, t.id)
            local mx, my = map_x + t.map_x * scale, map_y + t.map_y * scale
            local dot = Theme.icon(Theme, p .. "_dot", mx - 7, my - 7, 14, "fl_dot", (status == "open") and PAL.ink_red or PAL.ink_soft)
            Theme.from(sf2, dot, { scale = 0, alpha = 0 })
            add(R, dot)
            dots[#dots + 1] = p .. "_dot"

            local col = two_cols and ((i - 1) % 2) or 0
            local rowi = two_cols and math.floor((i - 1) / 2) or (i - 1)
            local rx = PAGE_R + col * 250
            local ry = 440 + rowi * (two_cols and 30 or 32)
            add(R, box(p .. "_bg", rx, ry + 2, 22, 22, PAL.ink))
            add(R, Theme.icon(Theme, p .. "_i", rx + 2, ry + 4, 18, "fl_ico_region", PAL.white))
            local text = t.name .. ", " .. t.region
            if status == "done" then
                text = t.name .. tr(" (зачищено)")
            end
            add(R, lbl(p, rx + 30, ry + (two_cols and 5 or 2), (two_cols and 250 or PAGE_W) - 30, 22, text,
                two_cols and 12 or 16, (status == "open") and PAL.ink or PAL.ink_soft, "left"))
        end
    end

    Theme.from(sf2, left, { alpha = 0, dx = -24 })
    Theme.from(sf2, right, { alpha = 0, dx = 24 })
    add(c, left)
    add(c, right)

    -- ---------------- Actions ----------------
    if preview then
        add(c, btn("bo_take", PAGE_L, 610, 250, 46, tr("ВЗЯТЬ ЭТУ КНИГУ"), function(view)
            local st = deps.load_state()
            local ok, err = deps.contracts.choose_pack(st, pack.id)
            if ok then
                deps.save_state(st)
                map_focus_id = nil
                map_zoom_from = nil
                contract_settled = false
                UIHub.open_map(sf2, deps)
            else
                UIHub.open_hub(sf2, deps)
            end
        end, PAL.red, PAL.white, 15))
        add(c, btn("bo_back", PAGE_L + 258, 610, 242, 46, tr("К ДРУГИМ КНИГАМ"), function(view)
            UIHub.open_packs(sf2, deps)
        end, PAL.button, PAL.white, 13))
    else
        add(c, btn("bo_take", PAGE_L, 610, 250, 46, tr("К КАРТЕ КОНТРАКТОВ"), function(view)
            UIHub.open_map(sf2, deps)
        end, PAL.red, PAL.white, 14))
        add(c, btn("bo_back", PAGE_L + 258, 610, 242, 46, tr("В УБЕЖИЩЕ"), function(view)
            UIHub.open_hub(sf2, deps)
        end, PAL.button, PAL.white, 13))
    end

    open_view(sf2, deps, "freelancer_book", c, {
        animate = false,
        replay = true,
        after = function(view)
            if not Theme.can_animate(sf2) then
                return
            end
            -- The pages fill in from the spine outwards, then the regions are marked one by one.
            Theme.tween(sf2, view, "bo_left", { alpha = 1, x = 0 }, 0.45, 0.15)
            Theme.tween(sf2, view, "bo_right", { alpha = 1, x = 0 }, 0.45, 0.25)
            for i = 1, #dots do
                Theme.tween(sf2, view, dots[i], { scale = 1, alpha = 1 }, 0.35, 0.55 + (i - 1) * 0.09)
            end
        end,
    })
end

-- ============================================================================
-- THE CONTRACT MAP (the relief map of the world; pick the region of the next contract)
-- ============================================================================
-- How far the map closes in on a region, and where on the screen the region then sits.
local ZOOM, ZOOM_X, ZOOM_Y = 2.3, 300, 360

-- The look of the map picture when it is closed in on the map point (px, py),
-- kept inside its edges, and where any other map point then lands on the screen.
local function zoom_on(px, py)
    local ox = (ZOOM_X - Theme.W * 0.5) - ZOOM * (px - Theme.W * 0.5)
    local oy = (ZOOM_Y - Theme.H * 0.5) - ZOOM * (py - Theme.H * 0.5)
    local lim_x = Theme.W * 0.5 * (ZOOM - 1)
    local lim_y = Theme.H * 0.5 * (ZOOM - 1)
    if ox > lim_x then ox = lim_x end
    if ox < -lim_x then ox = -lim_x end
    if oy > lim_y then oy = lim_y end
    if oy < -lim_y then oy = -lim_y end
    local function project(x, y)
        return Theme.W * 0.5 + ox + ZOOM * (x - Theme.W * 0.5), Theme.H * 0.5 + oy + ZOOM * (y - Theme.H * 0.5)
    end
    return ox, oy, project
end

-- The world under the screen: the relief map, or a flat sea when the art is off.
local function world_backdrop(list, id)
    add(list, box("bg_fill", 0, 0, Theme.W, Theme.H, PAL.bg))
    local art = Theme.art("fl_world")
    if art then
        return add(list, img(id, 0, 0, Theme.W, Theme.H, art))
    end
    return add(list, box(id, 0, 0, Theme.W, Theme.H, "#0B1A17"))
end

local function map_corner(list, deps, state, target, prefix)
    corner_row(list, prefix .. "_o_main", 1, "fl_ico_target", PAL.white,
        tr("ЦЕЛЬ: ") .. Theme.upper(target.title) .. "  •  " .. Theme.upper(target.label), PAL.white)
    corner_row(list, prefix .. "_o_gear", 2, "fl_ico_weapon", PAL.white,
        tr("В РУКАХ: ") .. weapon_line(deps, deps.inventory.equipped(state, "weapon")) .. tr("  •  ЗДОРОВЬЕ ") .. tostring(state.player_hp_pct) .. "%", PAL.white)
    corner_money(list, state)
end

-- The label is TIP_BOX high; the strip of the Black Market hangs under it.
local TIP_W, TIP_H, TIP_BOX = 310, 96, 62

function UIHub.open_map(sf2, deps)
    local state = deps.load_state()
    if type(state.pending_report) == "table" then
        UIHub.open_report(sf2, deps)
        return
    end
    if deps.contracts.phase(state) == "choose_pack" then
        UIHub.open_packs(sf2, deps)
        return
    end
    contract_settled = false

    local list_t = deps.territories.LIST
    local pack = deps.packs.resolve(state)
    local target = deps.contracts.current_target(state)
    local is_boss = target.is_boss

    -- The region under the label: the one pressed last, else the marked one.
    local focus = deps.territories.get(map_focus_id or "")
    if not focus or deps.contracts.territory_status(state, focus.id) ~= "open" then
        focus = deps.territories.get(state.selected_pack_id)
        if focus and deps.contracts.territory_status(state, focus.id) ~= "open" then
            focus = nil
        end
    end
    map_focus_id = focus and focus.id or nil

    local c = {}
    local map_node = world_backdrop(c, "mp_map")
    local came_from = deps.territories.get(map_zoom_from or "")
    map_zoom_from = nil

    local pins = Theme.layer("mp_pins")
    local P = pins.children
    local info = {}        -- what the label says about every open region
    local open_ids = {}

    for i = 1, #list_t do
        local t = list_t[i]
        local status = deps.contracts.territory_status(state, t.id)
        local p = "mp_t" .. tostring(i)
        if status == "open" then
            local roster = deps.contracts.roster(state, t.id)
            local obj = deps.contracts.objectives(state, t.id, pack)
            info[t.id] = {
                pin = p,
                x = t.map_x, y = t.map_y,
                name = Theme.upper(t.name) .. ", " .. Theme.upper(t.region),
                count = is_boss and tr("ГЛАВАРЬ") or tostring(#roster.targets),
                market = deps.contracts.has_market(state, t.id),
                icons = { task_icon(obj.payout[1]), task_icon(obj.payout[2]), task_icon(obj.payout[3]) },
            }
            open_ids[#open_ids + 1] = t.id
            local pin = Theme.icon(Theme, p, t.map_x - 15, t.map_y - 15, 30, "fl_pin", is_boss and "#FF8A90" or PAL.white)
            if focus and focus.id == t.id then
                pin.scale = 1.4
            end
            add(P, pin)
            local terr_id = t.id
            add(P, hit(p .. "_hit", t.map_x - 26, t.map_y - 26, 52, 52, function(view)
                UIHub.map_press(sf2, deps, view, terr_id)
            end))
        elseif status == "done" then
            add(P, Theme.icon(Theme, p, t.map_x - 7, t.map_y - 7, 14, "fl_dot", PAL.teal_dim))
        elseif status == "locked" then
            add(P, Theme.icon(Theme, p, t.map_x - 6, t.map_y - 6, 12, "fl_dot", PAL.red_dim))
        else
            add(P, Theme.icon(Theme, p, t.map_x - 5, t.map_y - 5, 10, "fl_dot", PAL.dot_dim))
        end
    end

    -- The label beside the picked region: its name, how many targets, which tasks.
    local function tip_place(d)
        local tx = d.x + 26
        if d.x > 880 then
            tx = d.x - 26 - TIP_W
        end
        local ty = d.y - 18
        if ty + TIP_H > 548 then
            ty = 548 - TIP_H
        end
        return tx, ty
    end
    local first = focus and info[focus.id] or info[open_ids[1] or ""]
    local tip, T
    do
        local tx, ty = 0, 0
        if first then
            tx, ty = tip_place(first)
        end
        tip, T = Theme.group("mp_tip", tx, ty, TIP_W, TIP_H)
        local K = tip.children
        add(K, T.box("mp_tip_bg", 0, 0, TIP_W, TIP_BOX, PAL.navy_soft))
        add(K, T.lbl("mp_tip_name", 10, 5, TIP_W - 20, 20, first and first.name or "", 13, PAL.white, "left"))
        add(K, Theme.rule(T, "mp_tip_rule", 10, 28, TIP_W - 20, PAL.white))
        add(K, Theme.icon(T, "mp_tip_ti", 10, 37, 18, "fl_ico_target", PAL.white))
        add(K, T.lbl("mp_tip_count", 32, 36, 90, 20, first and first.count or "", 12, PAL.white, "left"))
        for k = 1, 3 do
            local n = tostring(k)
            add(K, T.box("mp_tip_b" .. n, TIP_W - 10 - (4 - k) * 24, 36, 20, 20, "#FFFFFF2E"))
            add(K, Theme.icon(T, "mp_tip_i" .. n, TIP_W - 8 - (4 - k) * 24, 38, 16,
                first and first.icons[k] or "fl_ico_target", PAL.white))
        end
        local strip, M = T.group("mp_tip_mk", 0, TIP_BOX + 4, TIP_W, 30)
        add(strip.children, M.box("mp_tip_mk_bg", 0, 0, TIP_W, 30, PAL.market_panel))
        add(strip.children, M.box("mp_tip_mk_bar", 0, 0, 3, 30, PAL.gold))
        add(strip.children, Theme.icon(M, "mp_tip_mk_i", 10, 4, 22, "fl_ico_market", PAL.gold))
        add(strip.children, M.lbl("mp_tip_mk_t", 40, 5, TIP_W - 50, 20, tr("ЧЁРНЫЙ РЫНОК ДОСТУПЕН"), 12, PAL.gold, "left"))
        strip.visible = first ~= nil and first.market == true
        add(K, strip)
        if not focus then
            tip.alpha = 0
        end
    end
    add(P, tip)
    add(c, pins)

    -- Top corners.
    map_corner(c, deps, state, target, "mp")

    -- The progress of the stage, bottom right.
    local foot = Theme.layer("mp_foot")
    local F = foot.children
    add(F, box("mp_prog_bg", 600, 574, 650, 80, PAL.navy_soft))
    add(F, lbl("mp_prog_h", 614, 580, 400, 18, tr("ПРОГРЕСС ЭТАПА ") .. tostring(state.stage_index), 11, PAL.white, "left"))
    add(F, lbl("mp_prog_n", 880, 580, 356, 18, Theme.upper(pack.pack_name) .. "  •  " .. Theme.upper(pack.bonus_label), 10, PAL.muted, "right"))
    draw_marks(F, "mp_pip", state, 616, 610, 30, MARKS_DARK, false)

    add(F, lbl("mp_hint", 24, 632, 560, 20,
        focus and tr("Нажми на регион ещё раз или «Подробности», чтобы изучить контракт.")
            or tr("Нажми на отмеченный регион, чтобы выбрать контракт."), 11, PAL.muted, "left"))
    local details = btn("mp_details", 24, 664, 150, 36, tr("ПОДРОБНОСТИ"), function(view)
        if map_focus_id then
            UIHub.open_contract(sf2, deps)
        end
    end, PAL.red, PAL.white, 12)
    details.enabled = focus ~= nil
    add(F, details)
    add(F, btn("mp_book", 182, 664, 128, 36, tr("КНИГА"), function(view)
        UIHub.open_book(sf2, deps)
    end, PAL.button, PAL.white, 12))
    add(F, btn("mp_inv", 318, 664, 128, 36, tr("АРСЕНАЛ"), function(view)
        UIHub.open_inventory(sf2, deps)
    end, PAL.button, PAL.white, 12))
    add(F, btn("mp_back", 454, 664, 128, 36, tr("НАЗАД"), function(view)
        UIHub.open_hub(sf2, deps)
    end, PAL.button, PAL.muted, 12))
    add(c, foot)

    -- What a press on a region needs to know, kept for UIHub.map_press.
    UIHub._map = { info = info, tip_place = tip_place }

    -- Entrance: the map pulls back from the region just left, or settles in from a little closer.
    local moving = Theme.can_animate(sf2)
    if moving then
        if came_from then
            local ox, oy = zoom_on(came_from.map_x, came_from.map_y)
            map_node.scale, map_node.x, map_node.y = ZOOM, ox, oy
        else
            map_node.scale = 1.07
            map_node.alpha = 0
        end
        pins.alpha = 0
        foot.alpha = 0
        foot.y = 20
    end

    open_view(sf2, deps, "freelancer_map", c, {
        animate = false,
        replay = true,
        after = function(view)
            if not moving then
                return
            end
            if came_from then
                Theme.tween(sf2, view, "mp_map", { scale = 1, x = 0, y = 0 }, 0.7, 0, "in_out")
                Theme.tween(sf2, view, "mp_pins", { alpha = 1 }, 0.35, 0.5)
            else
                Theme.tween(sf2, view, "mp_map", { scale = 1, alpha = 1 }, 0.7)
                Theme.tween(sf2, view, "mp_pins", { alpha = 1 }, 0.4, 0.35)
            end
            Theme.tween(sf2, view, "mp_foot", { alpha = 1, y = 0 }, 0.4, 0.3)
        end,
    })
end

-- A press on a region of the contract map: the first one moves the label to it,
-- a press on the region already picked opens its contract.
function UIHub.map_press(sf2, deps, view, territory_id)
    local map = UIHub._map
    local d = map and map.info[territory_id] or nil
    if not d then
        return
    end
    if map_focus_id == territory_id then
        UIHub.open_contract(sf2, deps)
        return
    end
    local old = map_focus_id and map.info[map_focus_id] or nil
    map_focus_id = territory_id
    if old then
        Theme.tween(sf2, view, old.pin, { scale = 1 }, 0.25)
    end
    Theme.tween(sf2, view, d.pin, { scale = 1.4 }, 0.25)

    local tx, ty = map.tip_place(d)
    sf2.ui.update(view, "mp_tip_name", { text = d.name })
    sf2.ui.update(view, "mp_tip_count", { text = d.count })
    sf2.ui.update(view, "mp_tip_mk", { visible = d.market == true })
    for k = 1, 3 do
        local art = Theme.art(d.icons[k])
        if art then
            sf2.ui.update(view, "mp_tip_i" .. tostring(k), { sprite = art })
        end
    end
    -- the label blinks out, jumps to the new region and comes back
    sf2.ui.update(view, "mp_tip", { alpha = 0, x = Theme.cx(tx, TIP_W) - 14, y = Theme.cy(ty, TIP_H) })
    Theme.tween(sf2, view, "mp_tip", { alpha = 1, x = Theme.cx(tx, TIP_W) }, 0.3)
    sf2.ui.update(view, "mp_details", { enabled = true })
    sf2.ui.update(view, "mp_hint", { text = tr("Нажми на регион ещё раз или «Подробности», чтобы изучить контракт.") })
end

-- ============================================================================
-- THE CONTRACT (the map closed in on the region; targets, rewards, tasks, departure)
-- ============================================================================
local PANEL_X, PANEL_Y, PANEL_W, PANEL_H = 596, 60, 648, 600

function UIHub.open_contract(sf2, deps)
    local state = deps.load_state()
    if type(state.pending_report) == "table" then
        UIHub.open_report(sf2, deps)
        return
    end
    if deps.contracts.phase(state) == "choose_pack" then
        UIHub.open_packs(sf2, deps)
        return
    end
    local focus = deps.territories.get(map_focus_id or state.selected_pack_id or "")
    if not focus or deps.contracts.territory_status(state, focus.id) ~= "open" then
        map_focus_id = nil
        UIHub.open_map(sf2, deps)
        return
    end
    map_focus_id = focus.id
    local focus_id = focus.id

    -- Looking at a contract marks it: the safehouse then shows what it asks for.
    if state.selected_pack_id ~= focus_id then
        if deps.contracts.select_territory(state, focus_id) then
            deps.save_state(state)
        end
    end

    local settled = contract_settled
    contract_settled = false

    local pack = deps.packs.resolve(state)
    local target = deps.contracts.current_target(state, focus_id, pack)
    local obj = deps.contracts.objectives(state, focus_id, pack)
    local is_boss = target.is_boss
    local equipped = deps.inventory.equipped(state, "weapon")
    local list_t = deps.territories.LIST

    local c = {}
    local map_node = world_backdrop(c, "ct_map")
    local ox, oy, project = zoom_on(focus.map_x, focus.map_y)
    local moving = Theme.can_animate(sf2) and not settled

    -- The other regions drift apart as the map closes in.
    local dots = {}
    for i = 1, #list_t do
        local t = list_t[i]
        if t.id ~= focus_id then
            local zx, zy = project(t.map_x, t.map_y)
            if zx > -40 and zx < PANEL_X - 30 and zy > 90 and zy < Theme.H - 70 then
                local p = "ct_d" .. tostring(i)
                local dot = Theme.icon(Theme, p, zx - 11, zy - 11, 22, "fl_dot", PAL.dot)
                dots[#dots + 1] = { id = p, x = dot.x, y = dot.y }
                if moving then
                    dot.x, dot.y = Theme.cx(t.map_x - 11, 22), Theme.cy(t.map_y - 11, 22)
                    dot.scale = 0.45
                    dot.alpha = 0.6
                end
                add(c, dot)
            end
        end
    end
    local pin_x, pin_y = project(focus.map_x, focus.map_y)
    local pin = Theme.icon(Theme, "ct_pin", pin_x - 36, pin_y - 36, 72, "fl_pin", is_boss and "#FF8A90" or PAL.white)
    local pin_to = { x = pin.x, y = pin.y }
    if moving then
        pin.x, pin.y = Theme.cx(focus.map_x - 36, 72), Theme.cy(focus.map_y - 36, 72)
        pin.scale = 0.58
        map_node.scale, map_node.x, map_node.y = 1, 0, 0
    else
        map_node.scale, map_node.x, map_node.y = ZOOM, ox, oy
    end
    add(c, pin)

    map_corner(c, deps, state, target, "ct")

    -- ---------------- The panel ----------------
    local panel, S = Theme.group("ct_panel", PANEL_X, PANEL_Y, PANEL_W, PANEL_H)
    add(panel.children, S.box("ct_bg", 0, 0, PANEL_W, PANEL_H, PAL.navy))
    local M = 24                    -- the margin inside the panel
    local IW = PANEL_W - M * 2      -- the width of what is inside
    local parts = {}
    local function part(id)
        local node = { id = id, kind = "stack", x = 0, y = 0, width = PANEL_W, height = PANEL_H, children = {} }
        add(panel.children, node)
        parts[#parts + 1] = id
        return node.children
    end
    local function heading(list, id, y, text)
        add(list, S.lbl(id, M, y, IW, 16, text, 11, PAL.white, "left"))
        add(list, Theme.rule(S, id .. "_r", M, y + 18, IW, "#FFFFFFB3"))
    end
    local function tile(list, id, x, y, size, art_name, tint)
        add(list, S.box(id .. "_b", x, y, size, size, "#FFFFFF24"))
        add(list, Theme.icon(S, id, x + 2, y + 2, size - 4, art_name, tint or PAL.white))
    end

    -- Where and for how much.
    local H = part("ct_head")
    add(H, S.lbl("ct_reg", M, 16, IW, 14, Theme.upper(focus.region), 10, PAL.muted, "left"))
    add(H, S.lbl("ct_name", M, 30, IW, 36, Theme.upper(focus.name), 26, PAL.white, "left"))
    if deps.contracts.has_market(state, focus_id) then
        add(H, S.box("ct_mk_bg", PANEL_W - M - 236, 16, 236, 44, PAL.market_panel))
        add(H, S.box("ct_mk_bar", PANEL_W - M - 236, 16, 3, 44, PAL.gold))
        add(H, Theme.icon(S, "ct_mk_i", PANEL_W - M - 226, 24, 28, "fl_ico_market", PAL.gold))
        add(H, S.lbl("ct_mk_t", PANEL_W - M - 190, 20, 186, 18, tr("ЧЁРНЫЙ РЫНОК"), 13, PAL.gold, "left"))
        add(H, S.lbl("ct_mk_s", PANEL_W - M - 190, 38, 186, 18, tr("Откроется перед боем, один раз"), 9, PAL.muted, "left"))
    end
    add(H, S.box("ct_pay_bg", M, 72, IW, 30, PAL.white))
    add(H, S.lbl("ct_pay", M + 10, 76, IW - 20, 22,
        tr("ВЫПЛАТА ЗА КОНТРАКТ: ") .. Theme.money(target.reward_money)
        .. "   •   BLOOD CRYSTALS: +" .. tostring(target.reward_crystals), 14, PAL.navy_ink, "left"))

    -- What the contract is made of.
    local I = part("ct_intel")
    heading(I, "ct_i_h", 114, tr("СВЕДЕНИЯ О КОНТРАКТЕ"))
    local cells = {
        { tr("ЦЕЛИ:"), tostring(target.target_count), "fl_ico_target" },
        { tr("ОРУЖИЕ:"), tostring(target.weapon_chance) .. "%", "fl_ico_drop" },
        is_boss and { tr("ВАУЧЕР:"), tostring(target.voucher_chance) .. "%", "fl_ico_voucher" }
            or { tr("ЧАСТЬ:"), tostring(target.fragment_chance) .. "%", "fl_ico_voucher" },
        { tr("ЛЕЧЕНИЕ:"), "+" .. tostring(target.heal_pp), "fl_ico_heal" },
    }
    local cell_w = IW / 4
    for k = 1, #cells do
        local x = M + (k - 1) * cell_w
        local n = tostring(k)
        add(I, S.lbl("ct_c" .. n .. "_l", x, 142, 74, 22, cells[k][1], 12, PAL.white, "left"))
        add(I, S.lbl("ct_c" .. n .. "_v", x + 66, 141, 46, 24, cells[k][2], 14, PAL.white, "right"))
        tile(I, "ct_c" .. n .. "_i", x + 118, 142, 22, cells[k][3])
    end
    add(I, S.lbl("ct_drop", M, 168, IW, 16,
        rarity_odds(target.drop_table, deps.catalog)
            .. (is_boss and tr("  •  иначе случайный ваучер") or "") .. tr(".  Метательное реже в 2 раза, магия в 3."),
        10, PAL.muted, "left"))

    -- Who waits there.
    local G = part("ct_targets")
    if is_boss then
        local boss = target.targets[1]
        heading(G, "ct_t_h", 192, tr("ГЛАВАРЬ  •  ДВА ЗАЧАРОВАНИЯ"))
        add(G, S.box("ct_boss_bg", M, 218, 84, 84, "#FFFFFF24"))
        add(G, S.img("ct_boss_ava", M + 2, 220, 80, 80, sprite_for(sf2, deps.enemies.avatar_sprite(boss))))
        add(G, S.lbl("ct_boss_name", M + 98, 218, IW - 98, 26, Theme.upper(boss.name), 18, PAL.white, "left"))
        add(G, S.lbl("ct_boss_gear", M + 98, 246, IW - 98, 30, deps.enemies.gear_line(boss), 11, PAL.muted, "left"))
        add(G, S.lbl("ct_boss_ench", M + 98, 278, IW - 98, 24, deps.enemies.enchant_line(boss), 11, PAL.red_text, "left"))
    else
        heading(G, "ct_t_h", 192,
            tr("ЦЕЛИ: ") .. tostring(target.target_count) .. (target.target_count > 1 and tr("  •  БОИ ИДУТ ПОДРЯД, БЕЗ ПЕРЕДЫШКИ") or ""))
        local col_w = IW / 4
        for k = 1, #target.targets do
            local entry = target.targets[k]
            local x = M + (k - 1) * col_w
            local n = tostring(k)
            add(G, S.box("ct_t" .. n .. "_bg", x, 218, 48, 48, "#FFFFFF24"))
            add(G, S.img("ct_t" .. n .. "_ava", x + 2, 220, 44, 44, sprite_for(sf2, deps.enemies.avatar_sprite(entry))))
            add(G, S.lbl("ct_t" .. n .. "_name", x + 54, 218, col_w - 56, 48, Theme.upper(entry.name), 11, PAL.white, "left"))
            add(G, S.lbl("ct_t" .. n .. "_gear", x, 268, col_w - 8, 38, deps.enemies.gear_line(entry), 9, PAL.muted, "left"))
        end
    end

    -- What pays extra.
    local Q = part("ct_tasks")
    heading(Q, "ct_q_h", 312, tr("ОПЛАЧИВАЕМЫЕ ЗАДАНИЯ"))
    for k = 1, #obj.payout do
        local q = obj.payout[k]
        local n = tostring(k)
        local x = M + ((k - 1) % 2) * (IW / 2)
        local y = 338 + math.floor((k - 1) / 2) * 34
        tile(Q, "ct_q" .. n .. "_i", x, y + 2, 24, task_icon(q))
        add(Q, S.lbl("ct_q" .. n, x + 32, y, IW / 2 - 40, 30, q.title .. " (+" .. Theme.money(q.money) .. ")", 11, PAL.white, "left"))
    end
    heading(Q, "ct_p_h", 412, tr("ПРЕСТИЖ-ЗАДАНИЕ  •  НАГРАДА - ЧАСТИ ВАУЧЕРА"))
    tile(Q, "ct_p_i", M, 440, 24, "fl_ico_prestige", PAL.prestige)
    if obj.prestige then
        add(Q, S.lbl("ct_p", M + 32, 441, IW - 220, 24,
            obj.prestige.title .. "  (+" .. tostring(obj.prestige.fragments) .. tr(" фрагм.)"), 12, PAL.prestige, "left"))
    else
        add(Q, S.lbl("ct_p", M + 32, 441, IW - 220, 24, tr("Не выбрано"), 12, PAL.muted, "left"))
    end

    -- What the player does about it. The buttons come last, on top of everything.
    local A = part("ct_actions")
    add(A, S.btn("ct_p_btn", PANEL_W - M - 170, 438, 170, 28, obj.prestige and tr("СМЕНИТЬ") or tr("ВЫБРАТЬ"), function(view)
        contract_settled = true
        UIHub.open_prestige(sf2, deps)
    end, PAL.button, PAL.prestige, 12))
    add(A, S.lbl("ct_gear", M, 474, IW, 28,
        tr("В РУКАХ: ") .. weapon_line(deps, equipped) .. tr("   •   ЗДОРОВЬЕ ") .. tostring(state.player_hp_pct) .. "%\n"
        .. tr("При поражении всё, что взято на контракт, пропадает вместе с зачарованием."), 10, PAL.muted, "left"))
    add(A, S.btn("ct_go", M, 508, IW, 50, tr("ОТПРАВИТЬСЯ НА КОНТРАКТ"), function(view)
        local st = deps.load_state()
        local sel_ok, sel_err = deps.contracts.select_territory(st, focus_id)
        if not sel_ok then
            UIHub.open_map(sf2, deps)
            return
        end
        local armed, arm_err = deps.contracts.arm_contract(st)
        if not armed then
            UIHub.open_map(sf2, deps)
            return
        end
        -- The region of the Black Market: the road first leads to the smuggler.
        local to_market = deps.market.check(st, armed.kind)
        deps.save_state(st)
        if to_market then
            UIHub.open_market(sf2, deps)
        else
            start_contract_fight(sf2, deps)
        end
    end, PAL.white, PAL.navy_ink, 17))

    local panel_x = panel.x
    if moving then
        panel.alpha = 0
        panel.x = panel_x + 60
        for i = 1, #panel.children do
            local node = panel.children[i]
            if node.id ~= "ct_bg" then
                node.alpha = 0
                node.y = 14
            end
        end
    end
    add(c, panel)

    -- Bottom-left: back to the whole map, or to the gear wall.
    add(c, btn("ct_back", 24, 664, 150, 36, tr("НАЗАД К КАРТЕ"), function(view)
        map_zoom_from = focus_id
        UIHub.open_map(sf2, deps)
    end, PAL.button, PAL.white, 12))
    add(c, btn("ct_inv", 182, 664, 128, 36, tr("АРСЕНАЛ"), function(view)
        contract_settled = true
        UIHub.open_inventory(sf2, deps)
    end, PAL.button, PAL.white, 12))
    add(c, btn("ct_home", 318, 664, 128, 36, tr("В УБЕЖИЩЕ"), function(view)
        UIHub.open_hub(sf2, deps)
    end, PAL.button, PAL.muted, 12))

    open_view(sf2, deps, "freelancer_contract", c, {
        animate = false,
        replay = true,
        after = function(view)
            if not moving then
                return
            end
            -- The map closes in on the region, its pin grows, the others drift off;
            -- then the panel slides in and fills up part by part.
            Theme.tween(sf2, view, "ct_map", { scale = ZOOM, x = ox, y = oy }, 0.8, 0, "in_out")
            Theme.tween(sf2, view, "ct_pin", { scale = 1, x = pin_to.x, y = pin_to.y }, 0.8, 0, "in_out")
            for i = 1, #dots do
                Theme.tween(sf2, view, dots[i].id, { scale = 1, alpha = 1, x = dots[i].x, y = dots[i].y }, 0.8, 0, "in_out")
            end
            Theme.tween(sf2, view, "ct_panel", { alpha = 1, x = panel_x }, 0.45, 0.35)
            for i = 1, #parts do
                Theme.tween(sf2, view, parts[i], { alpha = 1, y = 0 }, 0.35, 0.55 + (i - 1) * 0.09)
            end
        end,
    })
end

-- Kept for callers of the older name.
function UIHub.open_intel(sf2, deps)
    UIHub.open_contracts(sf2, deps)
end

-- ============================================================================
-- BRIEFING BOARD CARDS (Guilded Quests and enchantments share the layout)
-- ============================================================================
local CARD_W, CARD_H, CARD_Y = 290, 452, 122
local CARD_X = { 180, 495, 810 }

-- spec = { icon, emblem_text, emblem_color, title, sub, lines, footer, footer_color,
--          button, selected, on_click }
local function board_card(sf2, list, slot, spec)
    local x = CARD_X[slot]
    local p = "card" .. tostring(slot)
    add(list, box(p .. "_bg", x, CARD_Y, CARD_W, CARD_H, spec.selected and PAL.card_sel or PAL.card))
    add(list, box(p .. "_head", x, CARD_Y, CARD_W, 132, PAL.card_head))
    if spec.icon then
        add(list, img(p .. "_ico", x + (CARD_W - 104) * 0.5, CARD_Y + 14, 104, 104, sprite_for(sf2, spec.icon)))
    else
        local mark = Theme.art("fl_marker")
        if mark then
            add(list, img(p .. "_ico", x + (CARD_W - 64) * 0.5, CARD_Y + 14, 64, 64, mark, spec.emblem_color or PAL.white))
        else
            add(list, box(p .. "_ico", x + (CARD_W - 40) * 0.5, CARD_Y + 26, 40, 40, spec.emblem_color or PAL.white))
        end
        add(list, lbl(p .. "_emb", x, CARD_Y + 88, CARD_W, 26, spec.emblem_text or "", 14, spec.emblem_color or PAL.white, "center"))
    end
    add(list, lbl(p .. "_title", x + 10, CARD_Y + 144, CARD_W - 20, 52, spec.title, 18, PAL.white, "center"))
    add(list, lbl(p .. "_sub", x + 10, CARD_Y + 198, CARD_W - 20, 22, spec.sub or "", 12, spec.sub_color or PAL.muted, "center"))
    add(list, box(p .. "_rule", x + 20, CARD_Y + 226, CARD_W - 40, 1, PAL.line))
    local lines = spec.lines or {}
    for i = 1, math.min(#lines, 3) do
        add(list, lbl(p .. "_ln" .. tostring(i), x + 18, CARD_Y + 236 + (i - 1) * 44, CARD_W - 36, 42,
            "- " .. lines[i], 13, PAL.white, "left"))
    end
    add(list, lbl(p .. "_foot", x + 10, CARD_Y + 370, CARD_W - 20, 24, spec.footer or "", 13, spec.footer_color or PAL.teal, "center"))
    add(list, btn(p .. "_btn", x + 20, CARD_Y + 398, CARD_W - 40, 44, spec.button, spec.on_click,
        spec.selected and PAL.teal_dim or PAL.red, PAL.white, 14))
    if spec.selected then
        Theme.frame(list, p .. "_fr", x, CARD_Y, CARD_W, CARD_H, PAL.teal, 2)
    end
end

function UIHub.open_prestige(sf2, deps)
    local state = deps.load_state()
    if deps.contracts.phase(state) == "choose_pack" then
        UIHub.open_packs(sf2, deps)
        return
    end
    local target = deps.contracts.current_target(state)
    local offer = deps.quests.offer_prestige(state)
    local cats = deps.quests.CATEGORIES
    local chances = {}
    for i = 1, #cats do
        chances[#chances + 1] = cats[i].label .. " " .. tostring(cats[i].weight) .. "%"
    end

    local c = {}
    Theme.backdrop(c, "fl_board")
    add(c, lbl("pr_title", 180, 26, 920, 36, tr("ПРЕСТИЖ-ЗАДАНИЯ (GUILDED QUESTS)"), 24, PAL.white, "left"))
    add(c, lbl("pr_sub", 180, 64, 920, 24,
        tr("ЦЕЛЬ: ") .. Theme.upper(target.title) .. "   •   " .. Theme.upper(target.label)
        .. tr("   •   ШАНСЫ: ") .. table.concat(chances, " / "), 13, PAL.muted, "left"))
    add(c, box("pr_rule", 180, 98, 920, 2, PAL.line))

    for i = 1, #offer do
        local q = offer[i]
        local cat = deps.quests.category_meta(q.category)
        local chosen = (state.prestige_selected == q.id)
        board_card(sf2, c, i, {
            emblem_text = cat.label,
            emblem_color = PAL.prestige,
            title = q.title,
            sub = tr("НЕОБЯЗАТЕЛЬНО  •  ОДНО НА КОНТРАКТ"),
            lines = q.lines,
            footer = "+" .. tostring(q.fragments) .. tr(" ФРАГМ. ВАУЧЕРА  (") .. tostring(deps.vouchers.FRAGMENTS_PER_VOUCHER) .. tr(" = ВАУЧЕР)"),
            footer_color = PAL.prestige,
            button = chosen and tr("ВЫБРАНО") or tr("ВЗЯТЬ ЗАДАНИЕ"),
            selected = chosen,
            on_click = function(view)
                local st = deps.load_state()
                local ok, err = deps.contracts.select_prestige(st, q.id)
                if ok then
                    deps.save_state(st)
                end
                UIHub.open_contracts(sf2, deps)
            end,
        })
    end

    add(c, btn("pr_none", 400, 596, 230, 46, tr("БЕЗ ЗАДАНИЯ"), function(view)
        local st = deps.load_state()
        deps.contracts.select_prestige(st, "")
        deps.save_state(st)
        UIHub.open_contracts(sf2, deps)
    end, PAL.button, PAL.white, 14))
    add(c, btn("pr_back", 650, 596, 230, 46, tr("НАЗАД К КОНТРАКТУ"), function(view)
        UIHub.open_contracts(sf2, deps)
    end, PAL.button, PAL.muted, 14))

    open_view(sf2, deps, "freelancer_prestige", c)
end

-- ============================================================================
-- SCREENS THAT CHANGE IN PLACE
-- ============================================================================
-- The Arsenal and the Black Market never open again after a press. What can change on them is
-- described once as "look": widget id -> fields. The same table fills the widgets before the
-- screen opens and updates the open screen afterwards.

-- Puts a look into the widgets of a screen that is not open yet.
local function fill_nodes(nodes, look)
    for i = 1, #nodes do
        local node = nodes[i]
        local want = look[node.id]
        if want then
            for k, v in pairs(want) do
                node[k] = v
            end
        end
        if node.children then
            fill_nodes(node.children, look)
        end
    end
end

-- Sends only what differs from the look shown before.
local function apply_look(sf2, view, before, look)
    for id, want in pairs(look) do
        local had = before[id] or {}
        local changes, any = {}, false
        for k, v in pairs(want) do
            if had[k] ~= v then
                changes[k] = v
                any = true
            end
        end
        if any then
            sf2.ui.update(view, id, changes)
        end
    end
end

-- ============================================================================
-- BLACK MARKET (once per contract book, before the fight in its region)
-- ============================================================================
local TILE_W, TILE_H = 256, 250
local TILE_X = { 440, 712, 984 }
local TILE_Y = { 124, 392 }

local function market_look(deps, state, note)
    local look = {
        bm_money = { text = Theme.money(state.money) .. tr(" ДЕНЕГ") },
        bm_crystals = { text = tostring(state.blood_crystals) .. " BLOOD CRYSTALS" },
        bm_vouchers = { text = tr("Ваучеры: ") .. tostring(deps.vouchers.total(state)) .. tr("   •   Части: ")
            .. tostring(deps.vouchers.fragments_total(state)) .. tr("\nЗдоровье: ") .. tostring(state.player_hp_pct) .. "%" },
        bm_note = { text = note or "" },
    }
    local offers = deps.market.offers(state)
    for i = 1, math.min(#offers, 6) do
        local o = offers[i]
        local p = "bm_o" .. tostring(i)
        local status = ""
        if o.sold then
            status = tr("Больше нет")
        elseif o.blocked then
            status = o.blocked
        elseif not o.affordable then
            status = (o.currency == "money") and tr("Не хватает денег") or tr("Не хватает Blood Crystals")
        end
        look[p .. "_sub"] = { text = o.sub }
        look[p .. "_st"] = { text = status }
        look[p .. "_pic"] = { alpha = o.sold and 0.3 or 1 }
        look[p .. "_buy"] = { text = o.sold and tr("ПРОДАНО") or tr("КУПИТЬ"), enabled = (not o.sold) and (not o.blocked) and o.affordable }
    end
    return look
end

function UIHub.open_market(sf2, deps)
    local state = deps.load_state()
    if type(state.pending_report) == "table" then
        UIHub.open_report(sf2, deps)
        return
    end
    local offers = deps.market.offers(state)
    local target = deps.contracts.current_target(state)
    local seller = deps.market.SELLER

    local c = {}
    Theme.backdrop(c, "fl_market")

    -- The seller, his line and the player's purse.
    add(c, box("bm_panel", 30, 30, 380, 660, PAL.market_panel))
    add(c, box("bm_panel_top", 30, 30, 380, 3, PAL.gold))
    add(c, box("bm_ava_bg", 50, 52, 164, 164, PAL.market_tile))
    add(c, img("bm_ava", 52, 54, 160, 160, sprite_for(sf2, seller.portrait)))
    add(c, lbl("bm_name", 228, 60, 172, 28, seller.name, 20, PAL.gold, "left"))
    add(c, lbl("bm_role", 228, 92, 172, 60, seller.title, 12, PAL.muted, "left"))
    add(c, box("bm_say_bg", 50, 232, 340, 136, PAL.strip))
    add(c, box("bm_say_bar", 50, 232, 3, 136, PAL.gold))
    add(c, lbl("bm_say", 66, 240, 312, 120, "«" .. deps.market.phrase(state) .. "»", 14, PAL.white, "left"))

    add(c, lbl("bm_purse_h", 50, 384, 340, 18, tr("ТВОИ СРЕДСТВА"), 11, PAL.muted, "left"))
    add(c, lbl("bm_money", 50, 404, 340, 28, "", 20, PAL.white, "left"))
    add(c, lbl("bm_crystals", 50, 434, 340, 24, "", 15, PAL.red_text, "left"))
    add(c, lbl("bm_vouchers", 50, 462, 340, 40, "", 12, PAL.muted, "left"))
    add(c, lbl("bm_note", 50, 516, 340, 44, "", 13, PAL.gold, "left"))
    add(c, lbl("bm_go_n", 50, 574, 340, 34, tr("Рынок закроется до следующей книги, как только ты уйдёшь. Дальше - бой."), 11, PAL.muted, "left"))
    add(c, btn("bm_go", 50, 616, 340, 58, tr("К БОЮ"), function()
        local st = deps.load_state()
        deps.market.leave(st)
        deps.save_state(st)
        start_contract_fight(sf2, deps)
    end, PAL.red, PAL.white, 18))

    -- The stall.
    add(c, box("bm_head", 426, 30, 824, 80, PAL.market_panel))
    add(c, lbl("bm_title", 440, 36, 600, 40, tr("ЧЁРНЫЙ РЫНОК"), 28, PAL.gold, "left"))
    add(c, lbl("bm_sub", 440, 78, 800, 22,
        tr("ПЕРЕД КОНТРАКТОМ: ") .. Theme.upper(target.title) .. "   •   "
        .. Theme.upper(target.territory and target.territory.name or "") .. tr("   •   ЦЕЛЕЙ: ") .. tostring(target.target_count),
        12, PAL.muted, "left"))

    local shown = nil      -- the look the open screen has now
    local fragment_art = Theme.art("fl_fragment")
    for i = 1, math.min(#offers, 6) do
        local o = offers[i]
        local x = TILE_X[((i - 1) % 3) + 1]
        local y = TILE_Y[math.floor((i - 1) / 3) + 1]
        local p = "bm_o" .. tostring(i)
        local index = o.index

        add(c, box(p .. "_bg", x, y, TILE_W, TILE_H, PAL.market_tile))
        add(c, box(p .. "_top", x, y, TILE_W, 3, o.color))
        local pic, B = Theme.group(p .. "_pic", x + 16, y + 18, 92, 92)
        if o.sprite then
            add(pic.children, B.img(p .. "_ico", 0, 0, 92, 92, sprite_for(sf2, o.sprite)))
        elseif o.icon == "fragment" and fragment_art then
            add(pic.children, B.img(p .. "_ico", 0, 0, 92, 92, fragment_art, o.color))
        elseif o.icon == "heal" then
            add(pic.children, B.box(p .. "_ico", 34, 10, 24, 72, o.color))
            add(pic.children, B.box(p .. "_ico2", 10, 34, 72, 24, o.color))
        else
            add(pic.children, B.box(p .. "_ico", 18, 18, 56, 56, o.color))
        end
        add(c, pic)
        add(c, lbl(p .. "_title", x + 118, y + 18, TILE_W - 128, 46, o.title, 14, PAL.white, "left"))
        add(c, lbl(p .. "_sub", x + 118, y + 66, TILE_W - 128, 54, "", 11, o.color, "left"))
        add(c, lbl(p .. "_price", x + 16, y + 124, TILE_W - 32, 28,
            Theme.money(o.price) .. (o.currency == "money" and tr(" ДЕНЕГ") or " BLOOD CRYSTALS"), 17,
            o.currency == "money" and PAL.gold or PAL.red_text, "left"))
        add(c, lbl(p .. "_st", x + 16, y + 154, TILE_W - 32, 22, "", 12, PAL.muted, "left"))
        add(c, btn(p .. "_buy", x + 16, y + 190, TILE_W - 32, 44, "", function(view)
            if deps.music then deps.music.tick(sf2) end
            local st = deps.load_state()
            local ok, err = deps.market.buy(st, index)
            if ok then
                deps.save_state(st)
            end
            local look = market_look(deps, st, ok and tr("Сделка состоялась. Товар твой.") or tostring(err))
            apply_look(sf2, view, shown, look)
            shown = look
        end, PAL.gold, "#1A1206", 15))
    end

    shown = market_look(deps, state, "")
    fill_nodes(c, shown)
    open_view(sf2, deps, "freelancer_market", c)
end

-- ============================================================================
-- ARSENAL: glass stands of 40 cabinets; weapons, ranged weapons and magic have their own
-- ============================================================================
-- Must match the cabinets painted into assets/textures/fl_arsenal.png.
local STAND_X, STAND_Y, STAND_COLS, STAND_ROWS, CELL_W, CELL_H = 100, 126, 10, 4, 108, 82
local PER_STAND = STAND_COLS * STAND_ROWS
local TAB_X, TAB_W, TAB_Y = 100, 172, 84
local TAB_ICONS = { weapon = "fl_ico_weapon", ranged = "fl_ico_ranged", magic = "fl_ico_magic" }

local inv_category, inv_page = "weapon", 1

local function stand_count(deps, category)
    return math.max(1, math.ceil(#deps.catalog.of_category(category) / PER_STAND))
end

-- Turns the wall to the stand the given piece hangs on.
local function show_piece(tpl)
    inv_selected_key = tpl.key
    inv_category = tpl.category
    inv_page = math.floor((tpl.slot - 1) / PER_STAND) + 1
end

local function how_to_get(tpl, deps)
    local rarer = deps.catalog.category_meta(tpl.category).rarer
    local text
    if tpl.rarity == "epic" then
        text = tr("Выпадает с главарей (50%).")
    elseif tpl.rarity == "legendary" then
        text = tr("Выпадает с главарей (25%).")
    else
        local odds = { common = "40%", uncommon = "30%", rare = "20%" }
        text = tr("Выпадает с синдикатов (") .. odds[tpl.rarity] .. ")."
    end
    if rarer > 1 then
        text = text .. " " .. (tpl.category == "magic" and tr("Магия выпадает") or tr("Метательное выпадает"))
            .. tr(" в ") .. tostring(rarer) .. tr(" раза реже оружия.")
    end
    return text .. tr(" Бывает на Чёрном рынке.")
end

-- Everything on the Arsenal that can change, for the saved state and the chosen stand.
local function arsenal_look(sf2, deps, state)
    local catalog, inventory, vouchers = deps.catalog, deps.inventory, deps.vouchers
    local list = catalog.of_category(inv_category)
    local meta, tab_index = catalog.category_meta(inv_category)
    local stands = stand_count(deps, inv_category)
    local tpl = catalog.get(inv_selected_key)
    local look = {}
    local owned = inventory.index(state)
    local art = Theme.art("fl_white") ~= nil

    look.ars_sub = { text = inv_note ~= "" and inv_note
        or (meta.label .. tr(": НАЙДЕНО ") .. tostring(inventory.owned_count(state, inv_category)) .. "/" .. tostring(#list)
            .. tr("  •  ВСЕГО ") .. tostring(inventory.owned_count(state)) .. "/" .. tostring(#catalog.ITEMS)
            .. tr("  •  ВСЁ, ЧТО ВИСИТ НА СТЕНДАХ, В БЕЗОПАСНОСТИ")) }
    look.ars_tab_mark = { x = Theme.cx(TAB_X + (tab_index - 1) * (TAB_W + 8), TAB_W) }
    look.ars_page = { text = tr("СТЕНД ") .. tostring(inv_page) .. "/" .. tostring(stands) }
    look.ars_prev = { enabled = inv_page > 1 }
    look.ars_next = { enabled = inv_page < stands }

    -- The cabinets: lit when the piece hangs there, a faint shape when it is not found yet,
    -- red when it is taken on the contract.
    local frame_shown = false
    for i = 1, PER_STAND do
        local t = list[(inv_page - 1) * PER_STAND + i]
        local p = "ars_w" .. tostring(i)
        if t then
            local own = owned[t.key]
            local where, item = own and own.where, own and own.item
            local tint, alpha = PAL.empty_slot, 0.55
            if where == "stash" then
                tint, alpha = "#FFFFFF", 1
            elseif where == "loadout" then
                tint, alpha = "#FF8A90", 0.9
            end
            look[p] = { visible = true, sprite = sprite_for(sf2, t.sprite), color = tint, alpha = alpha,
                scale = (t.key == inv_selected_key) and 1.18 or 1 }
            look[p .. "_r"] = { visible = true, alpha = where and 1 or 0.35 }
            if art then
                look[p .. "_r"].color = catalog.rarity_meta(t.rarity).color
            end
            local ench = vouchers.item_enchant(item)
            look[p .. "_e"] = { visible = ench ~= nil }
            if ench then
                look[p .. "_e"].sprite = sprite_for(sf2, ench.icon)
            end
            look[p .. "_hit"] = { enabled = true }
            if t.key == inv_selected_key then
                frame_shown = true
                local col, rowi = (i - 1) % STAND_COLS, math.floor((i - 1) / STAND_COLS)
                look.ars_frame = { visible = true,
                    x = Theme.cx(STAND_X + col * CELL_W, CELL_W), y = Theme.cy(STAND_Y + rowi * CELL_H, CELL_H) }
            end
        else
            look[p] = { visible = false }
            look[p .. "_r"] = { visible = false }
            look[p .. "_e"] = { visible = false }
            look[p .. "_hit"] = { enabled = false }
        end
    end
    if not frame_shown then
        look.ars_frame = { visible = false }
    end

    -- What goes on the next contract: one slot per category.
    for k = 1, #catalog.CATEGORIES do
        local cat = catalog.CATEGORIES[k]
        local p = "ars_lo" .. tostring(k)
        local item = inventory.equipped(state, cat.id)
        if item then
            local rm = catalog.rarity_meta(item.rarity)
            local ench = vouchers.item_enchant(item)
            look[p .. "_i"] = { visible = true, sprite = sprite_for(sf2, inventory.get_sprite_id(item)) }
            look[p .. "_n"] = { text = Theme.upper(inventory.get_display_name(item)) }
            look[p .. "_s"] = { text = rm.label .. (ench and ("  •  " .. ench.name) or "") }
            look[p .. "_b"] = { visible = true }
            look[p .. "_c"] = art and { alpha = 1, color = rm.color } or { alpha = 1 }
        else
            look[p .. "_i"] = { visible = false }
            look[p .. "_n"] = { text = cat.none }
            look[p .. "_s"] = { text = tr("Слот свободен") }
            look[p .. "_b"] = { visible = false }
            look[p .. "_c"] = art and { alpha = 0.3, color = PAL.dim } or { alpha = 0.3 }
        end
    end

    -- The inspector: the selected cabinet.
    local where, item = inventory.where(state, tpl.key)
    local ench = vouchers.item_enchant(item)
    local is_weapon = tpl.category == "weapon"
    look.ars_in_ico = { sprite = sprite_for(sf2, tpl.sprite), color = where and "#FFFFFF" or PAL.silhouette }
    look.ars_in_e_ico = { visible = ench ~= nil }
    if ench then
        look.ars_in_e_ico.sprite = sprite_for(sf2, ench.icon)
    end
    look.ars_in_e = { text = ench and Theme.upper(ench.name) or ((where and is_weapon) and tr("БЕЗ ЗАЧАРОВАНИЯ") or "") }
    look.ars_in_e_d = { text = ench and ench.desc or "" }
    look.ars_in_name = { text = Theme.upper(tpl.name) }
    for k = 1, #catalog.RARITIES do
        local rm = catalog.RARITIES[k]
        look["ars_in_rar" .. tostring(k)] = { visible = rm.id == tpl.rarity,
            text = Theme.upper(rm.label) .. "  •  " .. Theme.upper(catalog.category_meta(tpl.category).one)
                .. "  •  " .. Theme.upper(tostring(tpl.subtype)) }
    end
    look.ars_in_dmg = { text = tr("СИЛА УДАРА +") .. tostring(power_pct(tpl)) .. "%   •   " .. tostring(tpl.note or "") }
    look.ars_in_no = { visible = where == nil }
    look.ars_in_how = { visible = where == nil, text = how_to_get(tpl, deps) }
    look.ars_in_v_h = { visible = where ~= nil,
        text = (not is_weapon) and tr("Ваучеры зачаровывают только оружие.")
            or (ench and tr("ЗАМЕНИТЬ ЗАЧАРОВАНИЕ ВАУЧЕРОМ:") or tr("ЗАЧАРОВАТЬ ВАУЧЕРОМ:")) }
    look.ars_equip = { visible = where == "stash",
        text = inventory.equipped(state, tpl.category) and tr("ВЗЯТЬ ВМЕСТО ТЕКУЩЕГО") or tr("ВЗЯТЬ НА КОНТРАКТ") }
    look.ars_in_taken = { visible = where == "loadout" }

    -- Vouchers and the fragments they are made of.
    for k = 1, #vouchers.TIERS do
        local tier = vouchers.TIERS[k]
        local n = vouchers.count(state, tier.id)
        local have = vouchers.fragments(state, tier.id)
        look["ars_in_v" .. tostring(k)] = { visible = where ~= nil and is_weapon, enabled = n > 0,
            text = Theme.upper(tier.short) .. " ×" .. tostring(n) }
        look["ars_sd_n" .. tostring(k)] = { text = "×" .. tostring(n) }
        look["ars_sd_f" .. tostring(k)] = { text = tostring(have) .. "/" .. tostring(vouchers.FRAGMENTS_PER_VOUCHER) }
        look["ars_make" .. tostring(k)] = { enabled = vouchers.can_assemble(state, tier.id) }
    end
    return look
end

function UIHub.open_inventory(sf2, deps)
    local state = deps.load_state()
    local catalog = deps.catalog
    local vouchers = deps.vouchers

    -- The selected cabinet: the last pressed one, else the first piece the player has.
    local selected = catalog.get(inv_selected_key)
    if not selected then
        local own = state.stash[1] or state.loadout[1]
        selected = own and catalog.find_exact(own.base_item_id) or catalog.ITEMS[1]
    end
    show_piece(selected)

    local shown = nil      -- the look the open screen has now
    local function refresh(view, st)
        if deps.music then deps.music.tick(sf2) end
        local look = arsenal_look(sf2, deps, st or deps.load_state())
        apply_look(sf2, view, shown, look)
        shown = look
    end
    local function turn(view, category, page)
        inv_category = category
        inv_page = page
        inv_note = ""
        refresh(view)
    end

    local c = {}
    Theme.backdrop(c, "fl_arsenal")
    if not Theme.art("fl_arsenal") then
        add(c, box("ars_wall_flat", STAND_X, STAND_Y, STAND_COLS * CELL_W, STAND_ROWS * CELL_H, PAL.glass))
    end

    add(c, lbl("ars_title", 40, 14, 500, 36, tr("АРСЕНАЛ"), 26, PAL.white, "left"))
    add(c, lbl("ars_sub", 40, 52, 820, 22, "", 12, PAL.muted, "left"))
    add(c, lbl("ars_money", 880, 16, 360, 30, Theme.money(state.money), 24, PAL.money, "right"))
    add(c, lbl("ars_money_l", 880, 48, 360, 20, tr("ДЕНЬГИ"), 11, PAL.muted, "right"))

    -- The stands: what kind of gear, and which wall of it.
    for k = 1, #catalog.CATEGORIES do
        local cat = catalog.CATEGORIES[k]
        local id = cat.id
        local x = TAB_X + (k - 1) * (TAB_W + 8)
        add(c, btn("ars_tab" .. tostring(k), x, TAB_Y, TAB_W, 28, cat.label, function(view)
            if inv_category ~= id then
                turn(view, id, 1)
            end
        end, PAL.button, PAL.white, 12))
        add(c, Theme.icon(Theme, "ars_tab_i" .. tostring(k), x + 10, TAB_Y + 5, 18, TAB_ICONS[id], PAL.teal))
    end
    add(c, box("ars_tab_mark", TAB_X, TAB_Y + 28, TAB_W, 3, PAL.teal))
    add(c, btn("ars_prev", 914, TAB_Y, 52, 28, "<", function(view)
        turn(view, inv_category, math.max(1, inv_page - 1))
    end, PAL.button, PAL.white, 15))
    add(c, lbl("ars_page", 970, TAB_Y + 4, 154, 20, "", 13, PAL.white, "center"))
    add(c, btn("ars_next", 1128, TAB_Y, 52, 28, ">", function(view)
        turn(view, inv_category, math.min(stand_count(deps, inv_category), inv_page + 1))
    end, PAL.button, PAL.white, 15))

    -- The 40 cabinets of a stand; what hangs in them comes from the look.
    local any_sprite = sprite_for(sf2, DEFAULT_ICON)
    local white = Theme.art("fl_white")
    for i = 1, PER_STAND do
        local x = STAND_X + ((i - 1) % STAND_COLS) * CELL_W
        local y = STAND_Y + math.floor((i - 1) / STAND_COLS) * CELL_H
        local p = "ars_w" .. tostring(i)
        add(c, img(p, x + (CELL_W - 56) * 0.5, y + 5, 56, 56, any_sprite))
        if white then
            add(c, img(p .. "_r", x + (CELL_W - 30) * 0.5, y + 67, 30, 3, white))
        else
            add(c, box(p .. "_r", x + (CELL_W - 30) * 0.5, y + 67, 30, 3, PAL.white))
        end
        add(c, img(p .. "_e", x + CELL_W * 0.5 + 20, y + 52, 18, 18, any_sprite))
        add(c, hit(p .. "_hit", x, y, CELL_W, CELL_H, function(view)
            local t = catalog.of_category(inv_category)[(inv_page - 1) * PER_STAND + i]
            if t then
                inv_selected_key = t.key
                inv_note = ""
                refresh(view)
            end
        end))
    end
    local frame, F = Theme.group("ars_frame", STAND_X, STAND_Y, CELL_W, CELL_H)
    Theme.frame(frame.children, "ars_fr", 6, 2, CELL_W - 12, CELL_H - 12, PAL.white, 2, F)
    add(c, frame)

    -- The contract case (Loadout): what goes on the next contract and is lost on defeat.
    add(c, box("ars_lo_bg", 40, 486, 330, 214, PAL.panel))
    add(c, box("ars_lo_top", 40, 486, 330, 3, PAL.red))
    add(c, lbl("ars_lo_h", 56, 494, 300, 20, tr("НА КОНТРАКТ"), 13, PAL.white, "left"))
    add(c, lbl("ars_lo_w", 56, 513, 300, 16, tr("ПРОПАДЁТ ПРИ ПОРАЖЕНИИ ВМЕСТЕ С ЗАЧАРОВАНИЕМ"), 9, PAL.red_text, "left"))
    for k = 1, #catalog.CATEGORIES do
        local cat = catalog.CATEGORIES[k]
        local y = 534 + (k - 1) * 54
        local p = "ars_lo" .. tostring(k)
        if white then
            add(c, img(p .. "_c", 56, y, 3, 46, white))
        else
            add(c, box(p .. "_c", 56, y, 3, 46, PAL.white))
        end
        add(c, img(p .. "_i", 64, y, 46, 46, any_sprite))
        add(c, lbl(p .. "_n", 118, y + 3, 170, 20, "", 12, PAL.white, "left"))
        add(c, lbl(p .. "_s", 118, y + 23, 170, 18, "", 10, PAL.muted, "left"))
        add(c, btn(p .. "_b", 292, y + 9, 64, 28, tr("СНЯТЬ"), function(view)
            local st = deps.load_state()
            local item = deps.inventory.equipped(st, cat.id)
            if not item then
                return
            end
            local moved, err = deps.foundation.move_loadout_to_stash(st, item.instance_id)
            if moved then
                deps.save_state(st)
                show_piece(catalog.find_exact(item.base_item_id))
                inv_note = ""
            end
            refresh(view)
        end, PAL.button, PAL.white, 10))
    end

    -- Inspector: the selected cabinet.
    add(c, box("ars_in_bg", 390, 486, 560, 214, PAL.panel))
    add(c, box("ars_in_top", 390, 486, 560, 3, PAL.teal))
    add(c, img("ars_in_ico", 404, 498, 112, 112, any_sprite))
    add(c, img("ars_in_e_ico", 404, 616, 24, 24, any_sprite))
    add(c, lbl("ars_in_e", 434, 614, 114, 30, "", 11, PAL.prestige, "left"))
    add(c, lbl("ars_in_e_d", 404, 646, 142, 48, "", 9, PAL.muted, "left"))
    add(c, lbl("ars_in_name", 556, 496, 384, 28, "", 20, PAL.white, "left"))
    for k = 1, #catalog.RARITIES do
        add(c, lbl("ars_in_rar" .. tostring(k), 556, 526, 384, 20, "", 12, catalog.RARITIES[k].color, "left"))
    end
    add(c, lbl("ars_in_dmg", 556, 548, 384, 22, "", 13, PAL.white, "left"))
    add(c, lbl("ars_in_no", 556, 580, 384, 24, tr("ЕЩЁ НЕ НАЙДЕНО"), 15, PAL.red_text, "left"))
    add(c, lbl("ars_in_how", 556, 608, 384, 60, "", 12, PAL.muted, "left"))
    add(c, lbl("ars_in_v_h", 556, 574, 384, 18, "", 10, PAL.muted, "left"))
    for k = 1, #vouchers.TIERS do
        local tier = vouchers.TIERS[k]
        add(c, btn("ars_in_v" .. tostring(k), 556 + (k - 1) * 97, 594, 91, 36, "", function()
            ench_key, ench_tier = inv_selected_key, tier.id
            UIHub.open_enchant(sf2, deps)
        end, PAL.button, tier.color, 10))
    end
    add(c, btn("ars_equip", 556, 642, 384, 46, "", function(view)
        local st = deps.load_state()
        local id = "w_" .. tostring(inv_selected_key)
        local moved, err = deps.inventory.equip_into_loadout(st, id)
        if moved then
            deps.save_state(st)
            inv_note = ""
        end
        refresh(view)
    end, PAL.red, PAL.white, 14))
    add(c, lbl("ars_in_taken", 556, 650, 384, 30, tr("УЖЕ ВЗЯТО: ПОЙДЁТ С ТОБОЙ НА КОНТРАКТ"), 12, PAL.red_text, "left"))

    -- Vouchers: 5 fragments of a tier make one.
    add(c, box("ars_sd_bg", 970, 486, 270, 214, PAL.panel))
    add(c, box("ars_sd_top", 970, 486, 270, 3, PAL.prestige))
    add(c, lbl("ars_sd_h", 986, 494, 240, 20, tr("ВАУЧЕРЫ"), 13, PAL.white, "left"))
    add(c, lbl("ars_sd_s", 986, 513, 240, 16, tr("ИЗ ") .. tostring(vouchers.FRAGMENTS_PER_VOUCHER) .. tr(" ЧАСТЕЙ ОДНОЙ РЕДКОСТИ"), 9, PAL.muted, "left"))
    for k = 1, #vouchers.TIERS do
        local tier = vouchers.TIERS[k]
        local y = 533 + (k - 1) * 28
        add(c, lbl("ars_sd_v" .. tostring(k), 986, y + 3, 74, 18, tier.short, 11, tier.color, "left"))
        add(c, lbl("ars_sd_n" .. tostring(k), 1058, y + 3, 36, 18, "", 12, PAL.white, "left"))
        add(c, lbl("ars_sd_f" .. tostring(k), 1094, y + 3, 40, 18, "", 11, PAL.muted, "left"))
        add(c, btn("ars_make" .. tostring(k), 1136, y, 88, 24, tr("СОБРАТЬ"), function(view)
            local st = deps.load_state()
            local ok, made = deps.vouchers.assemble(st, tier.id)
            if ok then
                deps.save_state(st)
                inv_note = tr("СОБРАН ") .. Theme.upper(made.label)
            end
            refresh(view)
        end, PAL.button, PAL.prestige, 10))
    end
    add(c, btn("ars_back", 986, 652, 238, 38, tr("НАЗАД"), function()
        inv_note = ""
        if contract_settled then
            UIHub.open_contracts(sf2, deps)
        else
            UIHub.open_hub(sf2, deps)
        end
    end, PAL.button, PAL.white, 13))

    shown = arsenal_look(sf2, deps, state)
    fill_nodes(c, shown)
    open_view(sf2, deps, "freelancer_inventory", c)
end

-- ============================================================================
-- ENCHANTMENT: a voucher gives a choice of three enchantments for one weapon
-- ============================================================================
function UIHub.open_enchant(sf2, deps)
    local state = deps.load_state()
    local vouchers = deps.vouchers
    local tpl = ench_key and deps.catalog.get(ench_key) or nil
    local tier = vouchers.tier(ench_tier)
    local where, item = nil, nil
    if tpl then
        where, item = deps.inventory.where(state, tpl.key)
    end
    if not tpl or not tier or not where or vouchers.count(state, tier.id) < 1 then
        UIHub.open_inventory(sf2, deps)
        return
    end
    local current = vouchers.item_enchant(item)
    local options = vouchers.options(tier.id)
    local weapon_key = tpl.key
    local tier_id = tier.id

    local c = {}
    Theme.backdrop(c, "fl_board")
    add(c, lbl("en_title", 180, 26, 920, 36, tr("ЗАЧАРОВАНИЕ: ") .. Theme.upper(tpl.name), 24, PAL.white, "left"))
    add(c, lbl("en_sub", 180, 64, 920, 24,
        Theme.upper(tier.label) .. tr("  •  ОСТАЛОСЬ: ") .. tostring(vouchers.count(state, tier.id))
        .. tr("  •  СЕЙЧАС НА ОРУЖИИ: ") .. (current and Theme.upper(current.name) or tr("НИЧЕГО"))
        .. (current and tr("  •  НОВОЕ ЗАМЕНИТ СТАРОЕ") or ""), 13, tier.color, "left"))
    add(c, box("en_rule", 180, 98, 920, 2, PAL.line))

    for i = 1, math.min(#options, 3) do
        local e = options[i]
        local same = current and current.id == e.id
        local enchant_id = e.id
        board_card(sf2, c, i, {
            icon = e.icon,
            title = Theme.upper(e.name),
            sub = Theme.upper(tier.label),
            sub_color = tier.color,
            lines = {
                e.desc,
                tr("Срабатывает от ударов оружием. Шанс: ") .. tostring(math.floor(e.chance * 100 + 0.5)) .. "%.",
                tr("Пропадает, если оружие потеряно в бою."),
            },
            footer = same and tr("УЖЕ НА ЭТОМ ОРУЖИИ") or tr("ТРАТИТСЯ 1 ВАУЧЕР"),
            footer_color = same and PAL.muted or PAL.prestige,
            button = tr("ЗАЧАРОВАТЬ"),
            selected = same,
            on_click = function(view)
                local st = deps.load_state()
                local target_item = deps.inventory.find_item(st, "w_" .. weapon_key)
                local ok, err = deps.vouchers.apply(st, target_item, tier_id, enchant_id)
                if ok then
                    deps.save_state(st)
                    inv_selected_key = weapon_key
                    inv_note = tr("ЗАЧАРОВАНО: ") .. Theme.upper(tpl.name) .. " - " .. Theme.upper(e.name)
                end
                UIHub.open_inventory(sf2, deps)
            end,
        })
    end

    add(c, btn("en_back", 525, 596, 230, 46, tr("НАЗАД В АРСЕНАЛ"), function(view)
        UIHub.open_inventory(sf2, deps)
    end, PAL.button, PAL.muted, 14))

    open_view(sf2, deps, "freelancer_enchant", c)
end

-- ============================================================================
-- REPORT
-- ============================================================================
function UIHub.open_report(sf2, deps)
    if active_report_view ~= nil and type(sf2.ui.is_open) == "function" and sf2.ui.is_open(active_report_view) then
        return
    end
    active_report_view = nil

    local state = deps.load_state()
    local report = state.pending_report
    if type(report) ~= "table" then
        UIHub.open_hub(sf2, deps)
        return
    end

    local is_win = report.outcome == "win"
    local accent = is_win and PAL.teal or PAL.red_text
    local rows = type(report.objectives) == "table" and report.objectives or {}
    local targets = tonumber(report.target_count) or 1

    local c = {}
    Theme.backdrop(c, "fl_board")
    add(c, lbl("rp_title", 180, 26, 920, 36, is_win and tr("КОНТРАКТ ВЫПОЛНЕН") or tr("КОНТРАКТ ПРОВАЛЕН"), 26, accent, "left"))
    add(c, lbl("rp_sub", 180, 64, 920, 24,
        Theme.upper(tostring(report.target_title)) .. "   •   " .. Theme.upper(tostring(report.target_label))
        .. "   •   " .. Theme.upper(tostring(report.location_label or ""))
        .. tr("   •   ЦЕЛЕЙ: ") .. tostring(targets), 13, PAL.muted, "left"))
    add(c, box("rp_rule", 180, 98, 920, 2, accent))

    -- Left: the optional objectives and how they went.
    add(c, lbl("rp_obj_h", 180, 116, 560, 20, tr("ЗАДАНИЯ"), 12, PAL.muted, "left"))
    if #rows == 0 then
        add(c, lbl("rp_obj_none", 180, 144, 560, 24, tr("На этом контракте заданий не было."), 14, PAL.dim, "left"))
    end
    for i = 1, math.min(#rows, 5) do
        local r = rows[i]
        local y = 142 + (i - 1) * 50
        local done = r.done == true
        local mark = done and PAL.teal or PAL.red_dim
        add(c, box("rp_o_bg" .. tostring(i), 180, y, 560, 44, PAL.card))
        add(c, box("rp_o_mk" .. tostring(i), 180, y, 5, 44, r.kind == "prestige" and PAL.prestige or mark))
        add(c, lbl("rp_o_t" .. tostring(i), 198, y + 2, 360, 22, tostring(r.title), 14, done and PAL.white or PAL.muted, "left"))
        add(c, lbl("rp_o_s" .. tostring(i), 198, y + 22, 360, 20,
            (r.kind == "prestige" and tr("ПРЕСТИЖ-ЗАДАНИЕ  •  ") or "") .. (done and tr("ВЫПОЛНЕНО") or tr("НЕ ВЫПОЛНЕНО")), 11,
            done and PAL.teal or PAL.red_text, "left"))
        add(c, lbl("rp_o_r" .. tostring(i), 560, y + 10, 170, 24, tostring(r.reward), 13, done and PAL.white or PAL.dim, "right"))
    end
    if is_win and report.tracked ~= true and #rows > 0 then
        add(c, lbl("rp_untracked", 180, 142 + math.min(#rows, 5) * 50 + 4, 560, 40,
            tr("Счётчик боя не сработал, поэтому задания не засчитаны. Подробности в логе мода."), 12, PAL.red_text, "left"))
    end

    -- Right: what the contract paid.
    local rx, rw = 770, 330
    add(c, lbl("rp_pay_h", rx, 116, rw, 20, is_win and tr("ПОЛУЧЕНО") or tr("ПОТЕРИ"), 12, PAL.muted, "left"))
    add(c, box("rp_pay_bg", rx, 142, rw, 168, PAL.card))
    local body
    if is_win then
        body = tr("Контракт: +") .. Theme.money(report.reward_money) .. tr(" денег\n")
            .. tr("Задания: +") .. Theme.money(report.task_money or 0) .. tr(" денег\n")
            .. "Blood Crystals: +" .. tostring(report.reward_crystals) .. "\n"
            .. tr("Части ваучеров за задание: +") .. tostring(report.reward_fragments or 0)
            .. (deps.vouchers.tier(report.fragment_tier) and (" (" .. deps.vouchers.tier(report.fragment_tier).short .. ")") or "") .. "\n"
            .. tr("Здоровье: ") .. tostring(report.hp_before) .. "% → " .. tostring(report.hp_after)
            .. "% (+" .. tostring(report.heal_pp) .. tr(" п.п.)")
    else
        local lost = tr("На контракт ничего не бралось")
        if (tonumber(report.lost_items) or 0) > 0 then
            lost = tr("Потеряно: ") .. tostring(report.lost_name or tr("оружие"))
            if type(report.lost_enchant) == "string" and report.lost_enchant ~= "" then
                lost = lost .. tr("\nВместе с зачарованием: ") .. report.lost_enchant
            end
        end
        body = lost .. "\n"
            .. tr("На стендах уцелело: ") .. tostring(report.stash_count) .. tr(" ед.\n")
            .. tr("Здоровье восстановлено до 100%.\n")
            .. tr("Деньги, кристаллы и ваучеры не тронуты.")
    end
    add(c, lbl("rp_pay", rx + 16, 150, rw - 32, 154, body, 14, PAL.white, "left"))

    -- What dropped: up to three pieces of gear, then a voucher or a part of one.
    local dropped = {}
    local first_key = nil
    local keys = type(report.drops) == "table" and report.drops or {}
    for i = 1, #keys do
        local tpl = deps.catalog.get(keys[i])
        if tpl then
            first_key = first_key or tpl.key
            local rm = deps.catalog.rarity_meta(tpl.rarity)
            dropped[#dropped + 1] = {
                sprite = sprite_for(sf2, tpl.sprite), color = rm.color, title = Theme.upper(tpl.name),
                sub = deps.catalog.category_meta(tpl.category).one .. "  •  " .. rm.label .. tr("  •  сила +") .. tostring(power_pct(tpl)) .. "%",
            }
        end
    end
    local vtier = deps.vouchers.tier(report.voucher_drop)
    if vtier then
        dropped[#dropped + 1] = { sprite = Theme.art("fl_voucher"), tint = vtier.color, color = vtier.color,
            title = Theme.upper(vtier.label), sub = tr("Используй в Арсенале, чтобы зачаровать оружие.") }
    end
    local ftier = deps.vouchers.tier(report.fragment_drop)
    if ftier then
        dropped[#dropped + 1] = { sprite = Theme.art("fl_fragment"), tint = ftier.color, color = ftier.color,
            title = tr("ЧАСТЬ ВАУЧЕРА"), sub = ftier.label .. tr(": собрано ") .. tostring(deps.vouchers.fragments(state, ftier.id)) .. "/"
                .. tostring(deps.vouchers.FRAGMENTS_PER_VOUCHER) }
    end
    for i = 1, math.min(#dropped, 4) do
        local d = dropped[i]
        local p = "rp_d" .. tostring(i)
        local y = 316 + (i - 1) * 40
        add(c, box(p .. "_bg", rx, y, rw, 37, PAL.card))
        add(c, box(p .. "_bar", rx, y, 4, 37, d.color))
        if d.sprite then
            add(c, img(p .. "_ico", rx + 12, y + 1, 35, 35, d.sprite, d.tint))
        end
        add(c, lbl(p .. "_n", rx + 56, y + 1, rw - 64, 19, d.title, 13, PAL.white, "left"))
        add(c, lbl(p .. "_s", rx + 56, y + 19, rw - 64, 16, d.sub, 10, d.color, "left"))
    end
    local note = type(report.drop_note) == "string" and report.drop_note or ""
    if is_win and #dropped == 0 and note == "" then
        note = tr("В этот раз снаряжение не выпало.")
    end
    if note ~= "" and #dropped < 4 then
        add(c, lbl("rp_drop_n", rx, 318 + #dropped * 40, rw, 36, note, 12, PAL.muted, "left"))
    end

    add(c, box("rp_prog_bg", 180, 476, 920, 56, PAL.strip))
    add(c, lbl("rp_prog", 196, 480, 888, 48, tostring(report.progress_text), 15, PAL.white, "left"))

    local function acknowledge(next_screen)
        return function(view)
            active_report_view = nil
            local st = deps.load_state()
            deps.contracts.clear_report(st)
            deps.save_state(st)
            next_screen(sf2, deps)
        end
    end
    if #dropped > 0 then
        inv_selected_key = first_key or inv_selected_key
        inv_note = ""
        add(c, btn("rp_wall", 400, 560, 230, 56, tr("В АРСЕНАЛ"), acknowledge(UIHub.open_inventory), PAL.button, PAL.white, 14))
        add(c, btn("rp_ok", 650, 560, 230, 56, tr("В УБЕЖИЩЕ"), acknowledge(UIHub.open_hub), PAL.red, PAL.white, 15))
    else
        add(c, btn("rp_ok", 500, 560, 280, 56, tr("В УБЕЖИЩЕ"), acknowledge(UIHub.open_hub), PAL.red, PAL.white, 15))
    end

    active_report_view = open_view(sf2, deps, "freelancer_report", c)
end

return UIHub
