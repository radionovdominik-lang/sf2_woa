-- Project Eclipse 1.2.5 (Luau 0.749) — Единые константы экономики, дропа, квестов и строгого стиля Hitman
-- БЕЗ pcall (ограничение песочницы Project Eclipse).

local Config = {}

-- Строгий стиль Hitman с минимумом ярких акцентов
Config.THEME_HITMAN = {
    bg_panel    = "#0B0F13",
    bg_subtle   = "#12181E",
    border_dim  = "#2B343D",
    text_main   = "#ECEFF2",
    text_muted  = "#8C98A4",
    accent_red  = "#C82832",
    accent_gold = "#C9A14A",
    story       = "#9B59F6",
    contraband  = "#E03C46",
}

Config.RARITIES = {
    story      = { id = "story",      label = "Сюжетное",    color = "#9B59F6" },
    contraband = { id = "contraband", label = "Контрабанда", color = "#E03C46", bg_start = "#121212", bg_end = "#4A1014" },
}

local RARITY_ORDER = { "common", "uncommon", "rare", "epic", "legendary" }
local function rarity_index(r)
    for i = 1, #RARITY_ORDER do
        if RARITY_ORDER[i] == r then return i end
    end
    return 1
end

Config.COMMON_BASE_PRICE = 2000
Config.TOKEN_PRICE_CRYSTALS = 100
Config.STORY_LOST_MULT = 3

function Config.compute_weapon_price(base_rarity, extra_pct_0_to_15, is_story)
    local price = Config.COMMON_BASE_PRICE
    local idx = rarity_index(base_rarity)
    local step_pct = math.max(0, math.min(15, extra_pct_0_to_15 or 0))
    for _ = 2, idx do
        local mult = 1.20 + (step_pct / 100)
        price = math.floor((price * mult) / 50 + 0.5) * 50
    end
    if is_story then
        price = price * Config.STORY_LOST_MULT
    end
    return price
end

-- На рынке продаются ТОЛЬКО common, uncommon и rare части ваучеров
Config.MARKET_FRAGMENT_DROP = {
    { id = "common",   weight = 50 },
    { id = "uncommon", weight = 30 },
    { id = "rare",     weight = 20 },
}

Config.ENEMY_ENCHANT_MULT = 0.5
Config.LIFESTEAL_HEAL_PCT = 0.15
Config.RARE_EPIC_VOUCHER_CHANCE = 0.10
Config.RARE_EPIC_ENCHANTS = {
    bleeding = true,
    time_bomb = true,
    stun = true,
    frenzy = true,
    lifesteal = true,
    magic_recharge = true,
}

Config.SINGLE_DROP_CHANCES = {
    { rarity = "epic",     chance = 10 },
    { rarity = "rare",     chance = 30 },
    { rarity = "uncommon", chance = 40 },
    { rarity = "common",   chance = 50 },
}
Config.HARDMODE_LEGENDARY_CHANCE = 10

function Config.roll_single_fight_drop(rng_next, is_hardmode)
    if is_hardmode and rng_next(100) <= Config.HARDMODE_LEGENDARY_CHANCE then
        return "legendary"
    end
    for i = 1, #Config.SINGLE_DROP_CHANCES do
        local row = Config.SINGLE_DROP_CHANCES[i]
        if rng_next(100) <= row.chance then
            return row.rarity
        end
    end
    return nil
end

Config.HARDCORE_QUEST_CHANCE = 25

function Config.roll_guilded_reward(rng_next, is_hardcore)
    local money = 1000 + (rng_next(11) - 1) * 100
    local epic_parts = is_hardcore and 2 or 1
    local tokens = is_hardcore and 1 or 0
    return {
        money = money,
        epic_fragments = epic_parts,
        tokens = tokens,
    }
end

function Config.roll_is_hardcore(rng_next)
    return rng_next(100) <= Config.HARDCORE_QUEST_CHANCE
end

function Config.csv_to_list(csv, as_number)
    local out = {}
    if not csv or csv == "" then return out end
    for token in string.gmatch(csv, "[^,]+") do
        if as_number then
            local n = tonumber(token)
            if n then out[#out + 1] = n end
        else
            out[#out + 1] = token
        end
    end
    return out
end

function Config.list_to_csv(list)
    if not list or #list == 0 then return "" end
    local parts = {}
    for i = 1, #list do
        parts[i] = tostring(list[i])
    end
    return table.concat(parts, ",")
end

return Config
