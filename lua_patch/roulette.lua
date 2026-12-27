-- Project Eclipse 1.2.5 (Luau 0.749) — Special Roulette "47" & Assassination Token
-- БЕЗ pcall (ограничение песочницы Project Eclipse).
-- Подключать из scripts/ui_hub.lua, scripts/black_market.lua и scripts/contract_flow.lua.

local Roulette = {}

Roulette.TOKEN_PRICE_CRYSTALS = 100
Roulette.CONTRABAND = {
    id = "contraband",
    label = "Контрабанда",
    color = "#E03C46",
    bg_start = "#121212",
    bg_end = "#4A1014",
}

-- Точные шансы: ничего 30%, common 25%, uncommon 15%, rare 15%, epic 10%, legendary 5%
Roulette.ODDS = {
    { rarity = "nothing",   weight = 30 },
    { rarity = "common",    weight = 25 },
    { rarity = "uncommon",  weight = 15 },
    { rarity = "rare",      weight = 15 },
    { rarity = "epic",      weight = 10 },
    { rarity = "legendary", weight = 5  },
}

-- Ваучеры НИКОГДА не бывают легендарными
local VOUCHER_TIERS = {
    common = true,
    uncommon = true,
    rare = true,
    epic = true,
}

local function roll_rarity(rng_next)
    local r = rng_next(100) -- 1..100
    local acc = 0
    for i = 1, #Roulette.ODDS do
        local entry = Roulette.ODDS[i]
        acc = acc + entry.weight
        if r <= acc then
            return entry.rarity
        end
    end
    return "nothing"
end

-- Прокрут рулетки за 1 токен "47".
-- pool_fn(rarity) -> список ключей предметов указанной редкости (weapon/ranged/magic)
-- give_item_fn(key) -> добавляет предмет в арсенал
-- give_fragments_fn(tier, count) -> начисляет части ваучера (всегда 2 шт.)
-- give_currency_fn(rarity) -> возвращает { money = N, crystals = M }
function Roulette.spin(state, rng_next, pool_fn, give_item_fn, give_fragments_fn, give_currency_fn)
    local tokens = state.assassination_tokens or 0
    if tokens < 1 then
        return nil, "no_tokens"
    end

    state.assassination_tokens = tokens - 1
    local rarity = roll_rarity(rng_next)

    if rarity == "nothing" then
        return {
            rarity = "nothing",
            reward_kind = "nothing",
            label = "Пусто",
        }
    end

    -- Тип награды: предмет / части ваучера (×2, без legendary) / валюта
    local kind_roll = rng_next(100)
    if VOUCHER_TIERS[rarity] and kind_roll <= 35 then
        local count = 2
        if give_fragments_fn then
            give_fragments_fn(rarity, count)
        else
            state.fragments = state.fragments or {}
            state.fragments[rarity] = (state.fragments[rarity] or 0) + count
        end
        return {
            rarity = rarity,
            reward_kind = "vouchers",
            voucher_tier = rarity,
            voucher_count = count,
            label = "+" .. tostring(count) .. " ч. ваучера (" .. rarity .. ")",
        }
    end

    if kind_roll <= 75 then
        local pool = pool_fn and pool_fn(rarity) or {}
        if #pool > 0 then
            local pick = pool[rng_next(#pool)]
            if give_item_fn then
                give_item_fn(pick)
            end
            return {
                rarity = rarity,
                reward_kind = "item",
                item_key = pick,
                label = pick,
            }
        end
    end

    -- Fallback / валюта
    local cur = give_currency_fn and give_currency_fn(rarity) or {
        money = (rarity == "legendary" and 5000) or (rarity == "epic" and 3000) or (rarity == "rare" and 1800) or (rarity == "uncommon" and 1000) or 500,
        crystals = (rarity == "legendary" and 25) or (rarity == "epic" and 12) or (rarity == "rare" and 6) or (rarity == "uncommon" and 3) or 1,
    }
    state.money = (state.money or 0) + (cur.money or 0)
    state.blood_crystals = (state.blood_crystals or 0) + (cur.crystals or 0)
    return {
        rarity = rarity,
        reward_kind = "currency",
        money = cur.money or 0,
        crystals = cur.crystals or 0,
        label = "+$" .. tostring(cur.money or 0) .. " / +" .. tostring(cur.crystals or 0) .. " BC",
    }
end

return Roulette
