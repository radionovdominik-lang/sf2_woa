-- Inventory: five vertical sockets left of the weapon icon, selected weapon
-- details, EQUIP / SALVAGE / FORGE / REROLL, right panel WEAPONS | GEMS.
local sf2 = require("sf2")
local C = require("ui.common")
local codec = require("core.codec")
local loot = require("core.loot")
local forge = require("core.forge")
local combos = require("core.combos")
local G = require("data.gems")
local W = require("data.weapons")
local audit = require("core.audit")

local M = {}
local selected_uid = nil
local mode = "weapons"
local held_gem = nil
local notice = nil

local function refresh(view)
    sf2.ui.close(view)
    M.open { keep = true }
end

local function gem_sprite_name(token)
    local info = combos.parse_token(token)
    if not info then return "gem_slot_empty" end
    return "gem_" .. info.mineral .. "_t" .. tostring(info.tier)
end

local function slot_clicked(view, uid, index, slots, token)
    if index > slots then return end
    if token ~= "0" then
        local ok, what = loot.extract(uid, index)
        if ok then
            local info = combos.parse_token(what)
            notice = C.F("forge.extracted") .. " " .. C.T("gem." .. info.mineral) .. " " .. C.T(G.tier_name_keys[info.tier])
        end
        refresh(view)
        return
    end
    if not held_gem then
        notice = C.T("inventory.no_gem")
        refresh(view)
        return
    end
    local ok = loot.socket(uid, index, held_gem.mineral, held_gem.tier)
    if ok then
        notice = C.F("inventory.socketed", C.T("gem." .. held_gem.mineral), C.T(G.tier_name_keys[held_gem.tier]), index)
        if forge.count(held_gem.mineral, held_gem.tier) < 1 then held_gem = nil end
    end
    refresh(view)
end

function M.open(opts)
    opts = opts or {}
    if not opts.keep then
        selected_uid = nil; mode = "weapons"; held_gem = nil; notice = nil
    end
    local records = loot.read_records(true)
    local equipped = sf2.state.get("equipped_uid")
    if selected_uid == nil or not codec.find(records, selected_uid) then
        selected_uid = codec.find(records, equipped) and equipped or (records[1] and records[1].uid or nil)
    end
    local rec = selected_uid and codec.find(records, selected_uid) or nil
    if held_gem and forge.count(held_gem.mineral, held_gem.tier) < 1 then held_gem = nil end
    if mode == "gems" and not notice then notice = C.T("inventory.gems_selected") end
    local children = { C.bg("map_preface_bg") }
    children[#children + 1] = C.text("title",
        C.T("inventory.title") .. "  •  " .. C.F("inventory.stats", sf2.state.get("preface_coins")),
        1100, 42, 34, C.INK)
    children[#children + 1] = C.text("sockets_label", C.T("inventory.sockets"), 240, 24, 20, C.CINNABAR)
    local slot_y0, step = -156, 96
    local pat, tier, pat_start, pat_len = nil, nil, nil, nil
    if rec then pat, tier, pat_start, pat_len = combos.active(rec) end
    -- Slot pictures first.
    for i = 1, 5 do
        local sprite_name
        if rec and i <= rec.slots then
            sprite_name = gem_sprite_name(rec.g[i])
        else
            sprite_name = "gem_slot_locked"
        end
        children[#children + 1] = {
            kind = "image", id = "slot_img_" .. i, sprite = sf2.assets.sprite("sprites/" .. sprite_name),
            width = 96, height = 96, x = -560, y = slot_y0 + (i - 1) * step,
        }
    end
    -- Gold thread overlay for the active Resonance Pattern only.
    if rec and pat then
        local threadH = (pat_len - 1) * step + 96
        local cy = slot_y0 + (pat_start - 1) * step + ((pat_len - 1) * step) / 2
        children[#children + 1] = {
            kind = "image", id = "resonance_thread", sprite = sf2.assets.sprite("sprites/resonance_thread"),
            width = 16, height = threadH, x = -560, y = cy,
        }
    end
    -- Invisible click targets over each socket.
    if rec then
        for i = 1, 5 do
            local idx = i
            local token = rec.g[i]
            local enabled = i <= rec.slots
            local uid = rec.uid
            children[#children + 1] = {
                kind = "button", id = "slot_" .. i, width = 96, height = 96, text = "",
                enabled = enabled, x = -560, y = slot_y0 + (i - 1) * step,
                -- font_size is validated by sf2.ui.open against 8..128 even
                -- when the button label is transparent; 1 caused a runtime
                -- "UI font_size must be an integer from 8 to 128" failure.
                style = { background_color = "#00000000", text_color = "#00000000", font_size = 8 },
                on_click = function(view) slot_clicked(view, uid, idx, rec.slots, token) end,
            }
        end
    end
    -- Selected weapon details.
    if rec then
        local w = W.by_idx[rec.arch]
        children[#children + 1] = {
            kind = "image", id = "weapon_icon", sprite = sf2.assets.sprite(w.icon),
            width = 206, height = 206, x = -250, y = -92,
        }
        children[#children + 1] = {
            kind = "image", id = "rarity_frame", sprite = sf2.assets.sprite("sprites/frame_" .. loot.rarity_names[rec.rar]:lower()),
            width = 256, height = 256, x = -250, y = -92,
        }
        children[#children + 1] = C.text("weapon_name", C.T("item." .. w.key), 380, 38, 30, C.INK)
        children[#children + 1] = C.text("power_rating", C.T("inventory.power") .. " " .. tostring(loot.power_rating(rec)), 380, 30, 24, C.CINNABAR)
        children[#children + 1] = C.text("affix_header", C.T("inventory.affixes") .. "  •  " .. C.T("rarity." .. rec.rar) .. "  •  " .. C.F("inventory.uid", rec.uid), 400, 24, 19, C.CINNABAR)
        local labels = loot.affix_labels(rec)
        children[#children + 1] = C.text("affix_line", #labels > 0 and table.concat(labels, "   ") or C.T("inventory.affix.none"), 400, 26, 20, C.INK)
        children[#children + 1] = C.text("pattern_line", pat and C.F("inventory.active_pattern", combos.pattern_name(pat), tier) or C.T("inventory.no_pattern"), 400, 26, 20, C.WOOD)
        children[#children + 1] = C.text("notice", notice or "", 410, 26, 19, C.CINNABAR)
    else
        children[#children + 1] = C.text("empty", C.T("inventory.empty"), 560, 80, 26, C.WOOD)
        children[#children + 1] = C.text("notice", notice or "", 410, 26, 19, C.CINNABAR)
    end
    local is_enabled = rec ~= nil
    local function uid() return rec and rec.uid or 0 end
    local row1 = {
        kind = "row", id = "actions1", width = 380, height = 46, gap = 8,
        children = {
            C.button("equip", C.T("inventory.equip"), 186, 46, function(view)
                if not rec then return end
                local ok = loot.equip(uid())
                notice = ok and C.T("inventory.equipped") or tostring(ok)
                refresh(view)
            end, is_enabled),
            C.button("salvage", C.T("inventory.salvage"), 186, 46, function(view)
                if not rec then return end
                local ok, why = loot.salvage(uid())
                if ok then notice = C.F("inventory.salvaged", why)
                elseif why == "equipped" then notice = C.T("inventory.cannot_equipped")
                elseif why == "last" then notice = C.T("inventory.cannot_last")
                elseif why == "locked" then notice = C.T("inventory.cannot_locked")
                else notice = C.T("msg.cannot_salvage") end
                refresh(view)
            end, is_enabled),
        },
    }
    local row2 = {
        kind = "row", id = "actions2", width = 380, height = 46, gap = 8,
        children = {
            C.button("forge", C.T("inventory.forge"), 186, 46, function(view)
                sf2.ui.close(view)
                require("ui.gem_forge_view").open()
            end, is_enabled),
            C.button("reroll", C.T("forge.reroll"), 186, 46, function(view)
                if not rec then return end
                local ok, res = loot.reroll(uid())
                if ok then notice = C.F("inventory.rerolled", res)
                elseif res == "coins" then notice = C.T("msg.not_enough_coins")
                else notice = tostring(res) end
                refresh(view)
            end, is_enabled),
        },
    }
    children[#children + 1] = row1
    children[#children + 1] = row2
    -- Right panel mode switch.
    children[#children + 1] = {
        kind = "row", id = "mode_row", width = 400, height = 44, gap = 8,
        children = {
            C.button("mode_weapons", C.T("inventory.weapons"), 196, 44, function(view)
                mode = "weapons"; held_gem = nil; notice = nil; refresh(view)
            end),
            C.button("mode_gems", C.T("inventory.gems"), 196, 44, function(view)
                mode = "gems"; notice = nil; refresh(view)
            end),
        },
    }
    if mode == "weapons" then
        local list = {}
        for _, r in ipairs(records) do
            local w = W.by_idx[r.arch]
            local label = C.F("inventory.weapon.option", C.T("item." .. w.key), C.T("rarity." .. r.rar))
            if r.uid == selected_uid then label = "▶ " .. label end
            if r.uid == equipped then label = label .. " ✓" end
            local ruid = r.uid
            list[#list + 1] = C.button("weapon_" .. r.uid, label, 400, 38, function(view)
                selected_uid = ruid; held_gem = nil; notice = nil; refresh(view)
            end)
        end
        if #list == 0 then
            children[#children + 1] = {
                kind = "text", id = "right_empty", width = 400, height = 40, x = 430, y = -160,
                text = C.T("inventory.empty"), style = { font_size = 20, text_align = "center", text_color = C.WOOD },
            }
        else
            local height = #list * 38 + (#list - 1) * 4
            children[#children + 1] = {
                kind = "column", id = "right_list", width = 400, height = height, gap = 4, x = 430, y = 5, children = list,
            }
        end
    else
        local cells = {}
        for _, mineral in ipairs(G.minerals) do
            for tier = 1, 4 do
                local m, t = mineral, tier
                local count = forge.count(m, t)
                local label = C.F("inventory.gem.option", C.T("gem." .. m), C.T(G.tier_name_keys[t]), count)
                cells[#cells + 1] = C.button("gem_" .. m .. "_" .. t, label, 196, 36, function(view)
                    if forge.count(m, t) < 1 then return end
                    held_gem = { mineral = m, tier = t }
                    notice = C.F("inventory.selected_gem", C.T("gem." .. m), C.T(G.tier_name_keys[t]), forge.count(m, t))
                    refresh(view)
                end, count > 0)
            end
        end
        children[#children + 1] = {
            kind = "grid", id = "gem_grid", width = 400, height = 400, columns = 2,
            cell_width = 196, cell_height = 36, gap = 4, x = 430, y = 20, children = cells,
        }
    end
    children[#children + 1] = C.text("help", C.T("inventory.help"), 1140, 22, 16, C.WOOD)
    children[#children + 1] = C.button("menu", C.T("ui.back"), 250, 44, function(view)
        sf2.ui.close(view); require("ui.scroll_menu").open()
    end)
    children[#children + 1] = C.button("close", C.T("ui.close"), 180, 44, function(view) sf2.ui.close(view) end)
    -- Fixed look coordinates applied by stack-relative index.
    local n = #children
    -- title, sockets_label are early; apply by ids for clarity.
    for _, node in ipairs(children) do
        if node.id == "title" then node.y = -320
        elseif node.id == "sockets_label" then node.x = -560; node.y = -214
        elseif node.id == "weapon_icon" then node.x = -250; node.y = -135
        elseif node.id == "rarity_frame" then node.x = -250; node.y = -135
        elseif node.id == "weapon_name" then node.x = -250; node.y = 18
        elseif node.id == "power_rating" then node.x = -250; node.y = 55
        elseif node.id == "affix_header" then node.x = -250; node.y = 90
        elseif node.id == "affix_line" then node.x = -250; node.y = 115
        elseif node.id == "pattern_line" then node.x = -250; node.y = 145
        elseif node.id == "notice" then node.x = -250; node.y = 179
        elseif node.id == "empty" then node.x = -250; node.y = -40
        elseif node.id == "actions1" then node.x = -250; node.y = 215
        elseif node.id == "actions2" then node.x = -250; node.y = 269
        elseif node.id == "mode_row" then node.x = 430; node.y = -242
        elseif node.id == "help" then node.y = -285
        elseif node.id == "menu" then node.x = -470; node.y = 331
        elseif node.id == "close" then node.x = 470; node.y = 331
        end
    end
    local root = { kind = "stack", id = "inventory_root", width = 1280, height = 720, children = children }
    audit.log("INVENTORY opened mode=" .. mode .. " records=" .. tostring(#records)
        .. " selected=" .. tostring(selected_uid) .. " equipped=" .. tostring(equipped)
        .. " pattern=" .. (pat and pat.id or "none"))
    return sf2.ui.open {
        id = "preface_inventory", mount = "modal", root = root,
        on_back = function(v) sf2.ui.close(v) end,
    }
end

return M
