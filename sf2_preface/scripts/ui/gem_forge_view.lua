-- Own Gem Forge screen: three gem slots, result, AUTO-FILL, MERGE, BUY SHARD
-- and the 20-type pouch grid (v3.0 §7, §9.5).
local sf2 = require("sf2")
local C = require("ui.common")
local G = require("data.gems")
local forge = require("core.forge")
local audit = require("core.audit")

local M = {}
local sel_mineral, sel_tier, notice = nil, nil, nil

local function refresh(view)
    sf2.ui.close(view)
    M.open { keep = true }
end

local function gem_name(mineral, tier)
    return C.T("gem." .. mineral) .. " " .. C.T(G.tier_name_keys[tier])
end

function M.open(opts)
    opts = opts or {}
    if not opts.keep then sel_mineral, sel_tier, notice = nil, nil, nil end
    local coins = sf2.state.get("preface_coins")
    local cost = sel_tier and G.merge_cost[sel_tier] or 50
    local children = { C.bg("gem_forge_bg") }
    children[#children + 1] = C.text("title", C.T("forge.title"), 1000, 44, 38, C.INK)
    children[#children + 1] = C.text("pouch", C.T("forge.title.gems"), 500, 28, 21, C.CINNABAR)
    local cost_text = (sel_tier == 4) and C.T("msg.flawless_locked") or C.F("forge.cost", cost)
    children[#children + 1] = C.text("cost", cost_text, 700, 30, 24, C.WOOD)
    local slot_x = { -210, -80, 50 }
    for i = 1, 3 do
        local sprite = sel_mineral and ("gem_" .. sel_mineral .. "_t" .. tostring(sel_tier)) or "gem_slot_empty"
        children[#children + 1] = {
            kind = "image", id = "forge_slot_" .. i, sprite = sf2.assets.sprite("sprites/" .. sprite),
            width = 96, height = 96, x = slot_x[i], y = -180,
        }
    end
    local result_sprite = "gem_slot_empty"
    if sel_mineral then
        local rt = math.min(4, sel_tier + 1)
        result_sprite = "gem_" .. sel_mineral .. "_t" .. tostring(rt)
    end
    children[#children + 1] = {
        kind = "image", id = "forge_result", sprite = sf2.assets.sprite("sprites/" .. result_sprite),
        width = 104, height = 104, x = 350, y = -180,
    }
    children[#children + 1] = C.text("arrow", "→", 100, 40, 40, C.CINNABAR)
    children[#children + 1].x = 190; children[#children + 1].y = -180
    children[#children + 1] = {
        kind = "row", id = "forge_actions", width = 720, height = 48, gap = 8,
        children = {
            C.button("auto_fill", C.T("forge.auto_fill"), 220, 48, function(view)
                local mineral, tier = forge.auto_fill()
                if mineral then
                    sel_mineral, sel_tier = mineral, tier
                    notice = C.T("forge.fill_done") .. " " .. gem_name(mineral, tier)
                    audit.log("AUTO-FILL " .. mineral .. " t" .. tostring(tier) .. " count=" .. tostring(forge.count(mineral, tier)))
                else
                    notice = C.T("forge.fill_none")
                end
                refresh(view)
            end),
            C.button("merge", C.T("forge.merge"), 220, 48, function(view)
                if not sel_mineral then notice = C.T("forge.need"); refresh(view); return end
                local ok, why = forge.merge(sel_mineral, sel_tier)
                if ok then
                    notice = C.F("forge.merged", C.T("gem." .. sel_mineral), C.T(G.tier_name_keys[sel_tier + 1]))
                elseif why == "flawless" then notice = C.T("msg.flawless_locked")
                elseif why == "gems" then notice = C.T("msg.no_merge")
                elseif why == "coins" then notice = C.T("msg.not_enough_coins")
                else notice = C.T("forge.need") end
                refresh(view)
            end),
            C.button("buy_shard", C.T("forge.buy_shard"), 250, 48, function(view)
                local ok, why = forge.buy_shard()
                if ok then notice = C.T("forge.buy_done") .. " " .. C.T("gem." .. why) .. " " .. C.T("tier.1")
                elseif why == "locked" then notice = C.T("forge.buy_locked")
                elseif why == "coins" then notice = C.T("forge.buy_need")
                else notice = tostring(why) end
                refresh(view)
            end),
        },
    }
    children[#children + 1] = C.text("notice", notice or C.T("forge.auto_hint"), 1160, 30, 20, C.CINNABAR)
    -- Pouch grid: every mineral x tier with a live count, clickable to select.
    local cells = {}
    for _, mineral in ipairs(G.minerals) do
        for tier = 1, 4 do
            local m, t = mineral, tier
            local count = forge.count(m, t)
            local label = gem_name(m, t) .. "  ×" .. tostring(count)
            cells[#cells + 1] = C.button("pouch_" .. m .. "_" .. t, label, 180, 42, function(view)
                if forge.count(m, t) < 1 then return end
                sel_mineral, sel_tier = m, t
                notice = gem_name(m, t) .. " — ×" .. tostring(forge.count(m, t))
                refresh(view)
            end, count > 0)
        end
    end
    children[#children + 1] = {
        kind = "grid", id = "pouch_grid", width = 760, height = 230, columns = 4,
        cell_width = 180, cell_height = 42, gap = 4, x = 0, y = 132, children = cells,
    }
    children[#children + 1] = C.text("coins", C.F("inventory.stats", coins) .. "   •   " .. C.T("forge.auto_hint"), 1160, 26, 18, C.WOOD)
    children[#children + 1] = C.button("to_inventory", C.T("inventory.forge"), 220, 44, function(view)
        sf2.ui.close(view); require("ui.inventory_view").open { keep = true }
    end)
    children[#children + 1] = C.button("to_menu", C.T("ui.back"), 230, 44, function(view)
        sf2.ui.close(view); require("ui.scroll_menu").open()
    end)
    children[#children + 1] = C.button("close", C.T("ui.close"), 180, 44, function(view) sf2.ui.close(view) end)
    for _, node in ipairs(children) do
        if node.id == "title" then node.y = -322
        elseif node.id == "pouch" then node.x = -475; node.y = -278
        elseif node.id == "cost" then node.y = -95
        elseif node.id == "forge_actions" then node.y = -30
        elseif node.id == "notice" then node.y = 262
        elseif node.id == "coins" then node.y = 291
        elseif node.id == "to_inventory" then node.x = -360; node.y = 333
        elseif node.id == "to_menu" then node.x = -100; node.y = 333
        elseif node.id == "close" then node.x = 470; node.y = 333
        end
    end
    local root = { kind = "stack", id = "forge_root", width = 1280, height = 720, children = children }
    audit.log("GEM_FORGE opened selected=" .. tostring(sel_mineral) .. " t" .. tostring(sel_tier or 0)
        .. " coins=" .. tostring(coins))
    return sf2.ui.open {
        id = "preface_gem_forge", mount = "modal", root = root,
        on_back = function(v) sf2.ui.close(v) end,
    }
end

return M
