-- The Black Market. Exactly one region of every contract book has a smuggler's stall:
-- the map shows its icon when the region is picked, and the stall opens before the fight there.
-- It opens once per book. Gear and healing cost money, voucher fragments cost Blood Crystals.

local WeaponCatalog = require("weapon_catalog")
local InventoryPoC = require("inventory_poc")
local Vouchers = require("vouchers")
local Rng = require("rng")

local tr = require("lang").t
local BlackMarket = {}

-- The seller: a core portrait (Core IDs -> Art, ui/users).
BlackMarket.SELLER = {
    name = "КОРСАР",
    title = "Контрабандист Чёрного рынка",
    portrait = "core:ui/users/character_corsair",
}

BlackMarket.PHRASES = {
    "Тише. Смотри, плати и уходи. Синдикат платит мне, чтобы я молчал, а ты заплатишь, чтобы я продавал.",
    "О, наёмник. Товар свежий, хозяева уже не спросят.",
    "Всё честно украдено. Гарантии не даю, зато цены без пошлины.",
    "Не спрашивай, откуда это. Спроси, сколько стоит.",
    "Сегодня на тебя ставят немного. Купи что-нибудь и удиви их.",
    "Кристаллы крови беру охотнее золота. Золото пахнет, кристаллы молчат.",
    "Выбирай быстрее: за этим углом уже ждут твои цели.",
    "Мёртвым оружие ни к чему. Тебе пока пригодится.",
    "Обрывки ваучеров настоящие. Рвал сам, склеишь сам.",
    "Я тебя не видел, ты меня не видел. Но чек я запомню.",
    "Лекарь у меня свой. Дорогой, зато не болтает.",
    "Бери, пока стража меняется. Потом будет дороже.",
}

local WEAPON_PRICE = { common = 600, uncommon = 1000, rare = 1800, epic = 3200, legendary = 5500 }
local WEAPON_WEIGHTS = {
    { id = "common", weight = 25 }, { id = "uncommon", weight = 30 }, { id = "rare", weight = 25 },
    { id = "epic", weight = 15 }, { id = "legendary", weight = 5 },
}
-- How many fragments of a tier the smuggler has with him.
local EPIC_FRAGMENTS = 5
local OTHER_FRAGMENTS = 3
local HEAL = { pp = 30, price = 500 }

function BlackMarket.ensure_fields(state)
    if type(state.market_key) ~= "string" then state.market_key = "" end
    if type(state.market_pending) ~= "boolean" then state.market_pending = false end
    if type(state.market_used) ~= "boolean" then state.market_used = false end
    if type(state.market_stock) ~= "string" then state.market_stock = "" end
    if type(state.market_phrase) ~= "number" then state.market_phrase = 1 end
    return state
end

-- Puts the stall into one of the regions of a book that was just taken.
function BlackMarket.assign(state, territory_ids)
    BlackMarket.ensure_fields(state)
    state.market_used = false
    state.market_pending = false
    state.market_stock = ""
    state.market_key = (#territory_ids > 0) and territory_ids[Rng.state_roll(state, #territory_ids)] or ""
end

-- A book taken before v0.12.0 has no stall yet: put one into a region that is still open.
function BlackMarket.repair(state, territory_ids, visited)
    BlackMarket.ensure_fields(state)
    if state.market_used then
        return
    end
    local open = {}
    for i = 1, #territory_ids do
        if territory_ids[i] == state.market_key then
            return
        end
        if not visited[territory_ids[i]] then
            open[#open + 1] = territory_ids[i]
        end
    end
    if #open > 0 then
        state.market_key = open[(Rng.mix(state.stage_index or 1, state.syndicate_index or 1, 77) % #open) + 1]
        state.market_pending = false
        state.market_stock = ""
    end
end

-- true when the smuggler waits in this region.
function BlackMarket.is_at(state, territory_id)
    BlackMarket.ensure_fields(state)
    return not state.market_used and territory_id ~= "" and state.market_key == territory_id
end

local function encode(offers)
    local parts = {}
    for i = 1, #offers do
        local o = offers[i]
        parts[#parts + 1] = o.kind .. ":" .. tostring(o.id) .. ":" .. tostring(o.price) .. ":" .. tostring(o.left)
    end
    return table.concat(parts, ";")
end

local function decode(text)
    local offers = {}
    if type(text) ~= "string" then
        return offers
    end
    for token in text:gmatch("[^;]+") do
        local kind, id, price, left = token:match("^(%a):([%w_]+):(%d+):(%d+)$")
        if kind then
            offers[#offers + 1] = { kind = kind, id = id, price = tonumber(price) or 0, left = tonumber(left) or 0 }
        end
    end
    return offers
end

function BlackMarket.build_stock(state)
    BlackMarket.ensure_fields(state)
    local offers = {}
    local taken = {}
    -- Two weapons and one ranged weapon or magic, none of which the player has yet.
    local kinds = { "weapon", "weapon", (Rng.state_roll(state, 5) <= 3) and "ranged" or "magic" }
    for n = 1, #kinds do
        local open, total = {}, 0
        for i = 1, #WEAPON_WEIGHTS do
            local pool = {}
            local unowned = InventoryPoC.unowned(state, WEAPON_WEIGHTS[i].id, kinds[n])
            for k = 1, #unowned do
                if not taken[unowned[k].key] then
                    pool[#pool + 1] = unowned[k]
                end
            end
            if #pool > 0 then
                open[#open + 1] = { pool = pool, weight = WEAPON_WEIGHTS[i].weight }
                total = total + WEAPON_WEIGHTS[i].weight
            end
        end
        if #open > 0 then
            local r = Rng.state_roll(state, total)
            local acc = 0
            local chosen = open[#open]
            for i = 1, #open do
                acc = acc + open[i].weight
                if r <= acc then
                    chosen = open[i]
                    break
                end
            end
            local tpl = chosen.pool[Rng.state_roll(state, #chosen.pool)]
            taken[tpl.key] = true
            offers[#offers + 1] = { kind = "w", id = tpl.key, price = WEAPON_PRICE[tpl.rarity] or 1000, left = 1 }
        end
    end
    -- Epic fragments are sold nowhere else and never drop; the other kind is a lucky extra.
    local epic = Vouchers.tier("epic")
    offers[#offers + 1] = { kind = "f", id = epic.id, price = epic.price, left = EPIC_FRAGMENTS }
    local other = Vouchers.roll_fragment_tier(state)
    offers[#offers + 1] = { kind = "f", id = other.id, price = other.price, left = OTHER_FRAGMENTS }
    offers[#offers + 1] = { kind = "h", id = tostring(HEAL.pp), price = HEAL.price, left = 1 }
    state.market_stock = encode(offers)
    state.market_phrase = Rng.state_roll(state, #BlackMarket.PHRASES)
    return offers
end

-- Called when a contract is armed. true when the stall must be shown before the fight.
function BlackMarket.check(state, target_kind)
    if target_kind ~= "syndicate" or not BlackMarket.is_at(state, state.selected_pack_id or "") then
        return false
    end
    if not state.market_pending then
        state.market_pending = true
        BlackMarket.build_stock(state)
    end
    return true
end

-- The player has left the stall: it is gone until the next book, and the fight comes next.
function BlackMarket.leave(state)
    BlackMarket.ensure_fields(state)
    if state.market_pending then
        state.market_used = true
    end
    state.market_pending = false
end

function BlackMarket.phrase(state)
    BlackMarket.ensure_fields(state)
    local i = math.floor(state.market_phrase or 1)
    if i < 1 or i > #BlackMarket.PHRASES then
        i = 1
    end
    return BlackMarket.PHRASES[i]
end

-- What is on the stall, ready to draw: title, sub, icon, colour, price and whether it can be bought.
function BlackMarket.offers(state)
    BlackMarket.ensure_fields(state)
    local raw = decode(state.market_stock)
    local out = {}
    for i = 1, #raw do
        local o = raw[i]
        local view = {
            index = i, kind = o.kind, id = o.id, price = o.price, sold = o.left < 1,
            currency = (o.kind == "w" or o.kind == "h") and "money" or "crystals",
            title = "", sub = "", color = "#F4F7F7", blocked = nil,
        }
        if o.kind == "w" then
            local tpl = WeaponCatalog.get(o.id)
            if tpl then
                local rm = WeaponCatalog.rarity_meta(tpl.rarity)
                view.title = tpl.name
                view.sub = WeaponCatalog.category_meta(tpl.category).one .. "  •  " .. rm.label
                    .. tr("  •  сила +") .. tostring(math.floor((tpl.power - 1) * 100 + 0.5)) .. "%"
                view.sprite = tpl.sprite
                view.color = rm.color
                if InventoryPoC.where(state, tpl.key) then
                    view.blocked = tr("Уже есть в Арсенале")
                end
            else
                view.blocked = tr("Товар пропал")
            end
        elseif o.kind == "f" then
            local tier = Vouchers.tier(o.id)
            if tier then
                view.title = tr("Часть: ") .. tier.label
                view.sub = tr("Собрано ") .. tostring(Vouchers.fragments(state, tier.id)) .. "/"
                    .. tostring(Vouchers.FRAGMENTS_PER_VOUCHER) .. tr("  •  у продавца ") .. tostring(o.left)
                view.color = tier.color
                view.icon = "fragment"
            else
                view.blocked = tr("Товар пропал")
            end
        elseif o.kind == "h" then
            view.title = tr("Лекарь: +") .. tostring(o.id) .. tr(" п.п. здоровья")
            view.sub = tr("Сейчас ") .. tostring(state.player_hp_pct or 100) .. "%"
            view.color = "#5FF0D0"
            view.icon = "heal"
            if (state.player_hp_pct or 100) >= 100 then
                view.blocked = tr("Здоровье полное")
            end
        end
        local balance = (view.currency == "money") and (state.money or 0) or (state.blood_crystals or 0)
        view.affordable = balance >= o.price
        out[#out + 1] = view
    end
    return out
end

-- Buys the offer with the given position. Returns true, or false and the reason in Russian.
function BlackMarket.buy(state, index)
    BlackMarket.ensure_fields(state)
    local raw = decode(state.market_stock)
    local o = raw[index]
    if not o then
        return false, tr("Такого товара нет.")
    end
    if o.left < 1 then
        return false, tr("Уже продано.")
    end
    local views = BlackMarket.offers(state)
    local view = views[index]
    if view.blocked then
        return false, view.blocked .. "."
    end
    if not view.affordable then
        return false, (view.currency == "money") and tr("Не хватает денег.") or tr("Не хватает Blood Crystals.")
    end

    if o.kind == "w" then
        local ok, err = InventoryPoC.grant(state, WeaponCatalog.get(o.id))
        if not ok then
            return false, tr("Не удалось забрать товар (") .. tostring(err) .. ")."
        end
    elseif o.kind == "f" then
        Vouchers.add_fragments(state, o.id, 1)
    elseif o.kind == "h" then
        local hp = (state.player_hp_pct or 100) + (tonumber(o.id) or 0)
        if hp > 100 then hp = 100 end
        state.player_hp_pct = hp
    end

    if view.currency == "money" then
        state.money = state.money - o.price
    else
        state.blood_crystals = state.blood_crystals - o.price
    end
    o.left = o.left - 1
    state.market_stock = encode(raw)
    return true, nil
end

require("lang").bind({ BlackMarket.SELLER, BlackMarket.PHRASES })

return BlackMarket
