-- Project Eclipse 1.2.5 (Luau 0.749) — Freelancer Mastery Levels (1–200)
-- БЕЗ pcall (ограничение песочницы Project Eclipse).
-- Все 30 сюжетных предметов имеют единую редкость "story" (#9B59F6),
-- сохраняют исходный бонус hit power и при потере возвращаются ТОЛЬКО через Чёрный рынок (×3).

local Levels = {}

Levels.MAX_LEVEL = 200
Levels.XP_PER_LEVEL = 1000
Levels.STORY_RARITY = {
    id = "story",
    label = "Сюжетное",
    color = "#9B59F6",
    lost_market_mult = 3,
}

-- Оружие (уровни 10..200)
Levels.STORY_WEAPONS = {
    [10]  = "silver_glaive",
    [20]  = "silver_spear",
    [30]  = "golden_katana",
    [40]  = "super_glaive",                    -- Sapphire Fang
    [50]  = "super_kusarigama",                -- Blood Reaper
    [60]  = "ind21_keris",                     -- Krises of an Intercessor
    [70]  = "c4_z1_warlock_staff",             -- Shepherd's Staff
    [80]  = "butcher_knives",                  -- Butcher's Knives
    [90]  = "super_composite_sword",           -- Composite Sword
    [100] = "power_fists",                     -- Pneumo Fists
    [120] = "knuckles_sparks_of_prometheus_25",-- Sparks of Prometheus
    [140] = "sword_shadow_lord_25",            -- Shadow Lord
    [160] = "new_year_25",                     -- Lost Desire
    [180] = "tonfa_guns",                      -- Blaster Tonfas
    [200] = "titan_giant_sword",               -- Titan's Desolator
}

-- Магия (уровни 5..195)
Levels.STORY_MAGIC = {
    [5]   = "m_fire_pillar",
    [15]  = "m_lightning_arrow",
    [25]  = "m_hw17_voodoo",                   -- Dark Blood Magic
    [35]  = "m_asteroid",
    [45]  = "m_fire_aura",                     -- Wrath of Flame
    [55]  = "m_bp_s2_skanda",                  -- Kundalini
    [65]  = "m_cards_hw_24",                   -- Major Arcana
    [75]  = "m_c2_z3_sentinel_dragon",         -- Sentinel's Spirit
    [85]  = "m_acid_cloud",                    -- Toxic Cloud
    [95]  = "m_c2_z2_monk_root_stun",          -- Monk's Amulet
    [115] = "m_forest_demon_25",               -- Requiem
    [135] = "m_futurist_25",                   -- Plasma Cutter
    [155] = "m_karcer_hunger_set",             -- Mandibula
    [175] = "m_raid_volcano_set",              -- Roaring Caldera
    [195] = "m_sawmill",                       -- Torturer's Rage
}

local STORY_KEY_SET = {}
for _, k in pairs(Levels.STORY_WEAPONS) do
    STORY_KEY_SET[k] = true
end
for _, k in pairs(Levels.STORY_MAGIC) do
    STORY_KEY_SET[k] = true
end

function Levels.is_story_key(key)
    return STORY_KEY_SET[key] == true
end

-- После уровня с магией следующий уровень всегда выдаёт части ваучеров
local function post_magic_voucher(lvl)
    local magic_lvl = lvl - 1
    if not Levels.STORY_MAGIC[magic_lvl] then
        return nil
    end
    if lvl >= 100 then
        return { tier = "epic", count = 3 }
    elseif lvl >= 60 then
        return { tier = "epic", count = 1 }
    elseif lvl >= 40 then
        return { tier = "rare", count = 1 }
    elseif lvl >= 15 then
        return { tier = "uncommon", count = 1 }
    end
    return { tier = "common", count = 1 }
end

local function round_step(val, step)
    return math.floor(val / step + 0.5) * step
end

function Levels.reward_for(level)
    local lvl = math.max(1, math.min(Levels.MAX_LEVEL, math.floor(level)))

    local wk = Levels.STORY_WEAPONS[lvl]
    if wk then
        return { level = lvl, kind = "item", item_key = wk, rarity = "story", money = 0, crystals = 0 }
    end

    local mk = Levels.STORY_MAGIC[lvl]
    if mk then
        return { level = lvl, kind = "item", item_key = mk, rarity = "story", money = 0, crystals = 0 }
    end

    local v = post_magic_voucher(lvl)
    if v then
        return {
            level = lvl,
            kind = "vouchers",
            voucher_tier = v.tier,
            voucher_count = v.count,
            money = 0,
            crystals = 0,
        }
    end

    -- Монеты: рост до капа 5000 к 200 уровню
    local raw_money = 200 + ((lvl - 1) / (Levels.MAX_LEVEL - 1)) * 4800
    local money = math.min(5000, round_step(raw_money, 50))

    -- В 2 из 9 уровней: +1..+10 кристаллов (кап 10)
    local mod9 = ((lvl - 1) % 9) + 1
    local crystals = 0
    if mod9 == 3 or mod9 == 7 then
        crystals = math.min(10, 1 + math.floor(((lvl - 1) / (Levels.MAX_LEVEL - 1)) * 9))
    end

    return { level = lvl, kind = "currency", money = money, crystals = crystals }
end

-- Начислить опыт и вернуть количество полученных уровней
function Levels.grant_xp(state, amount)
    local xp = math.max(0, math.floor(amount or 0))
    if xp == 0 then return 0 end
    local old_lvl = state.mastery_level or 1
    local total = (state.mastery_xp or 0) + xp
    local max_xp = (Levels.MAX_LEVEL - 1) * Levels.XP_PER_LEVEL
    if total > max_xp then total = max_xp end
    local new_lvl = math.min(Levels.MAX_LEVEL, 1 + math.floor(total / Levels.XP_PER_LEVEL))
    state.mastery_xp = total
    state.mastery_level = new_lvl
    return math.max(0, new_lvl - old_lvl)
end

-- Проверить, забрана ли награда за уровень
function Levels.is_claimed(state, level)
    local list = state.claimed_levels or {}
    for i = 1, #list do
        if list[i] == level then return true end
    end
    return false
end

-- Забрать награду за уровень
-- give_story_fn(key) должен сохранить original_rarity и power_override предмета!
function Levels.claim(state, level, give_story_fn)
    local cur = state.mastery_level or 1
    if level < 1 or level > cur or Levels.is_claimed(state, level) then
        return false, nil
    end

    state.claimed_levels = state.claimed_levels or {}
    state.claimed_levels[#state.claimed_levels + 1] = level

    local r = Levels.reward_for(level)
    if r.kind == "currency" then
        state.money = (state.money or 0) + r.money
        state.blood_crystals = (state.blood_crystals or 0) + r.crystals
    elseif r.kind == "vouchers" then
        state.fragments = state.fragments or {}
        state.fragments[r.voucher_tier] = (state.fragments[r.voucher_tier] or 0) + r.voucher_count
    elseif r.kind == "item" and give_story_fn then
        give_story_fn(r.item_key)
    end
    return true, r
end

-- Отметить сюжетный предмет потерянным (появляется ТОЛЬКО на Чёрном рынке по цене ×3)
function Levels.mark_story_lost(state, item_key)
    if not Levels.is_story_key(item_key) then return false end
    state.lost_story_keys = state.lost_story_keys or {}
    for i = 1, #state.lost_story_keys do
        if state.lost_story_keys[i] == item_key then return false end
    end
    state.lost_story_keys[#state.lost_story_keys + 1] = item_key
    return true
end

-- Сохраняем исходный бонус hit power при смене редкости на "story"
function Levels.story_power_of(item_instance, catalog_entry)
    if item_instance and item_instance.power_override then
        return item_instance.power_override
    end
    if catalog_entry and catalog_entry.power then
        return catalog_entry.power
    end
    return 1.0
end

return Levels
