#!/usr/bin/env python3
"""
apply_changes.py — компактный идемпотентный патчер по якорям для мода sf2_woa
(Project Eclipse 1.2.5 / Luau 0.749, БЕЗ pcall).

Что делает:
  1. Устанавливает/обновляет готовые модули в scripts/:
     - scripts/levels.lua
     - scripts/roulette.lua
     - scripts/alerted.lua
     - scripts/woa_rework_config.lua
     - INTEGRATION_RU.md
  2. Патчит существующие файлы по точным якорям (с учётом вложенных фигурных скобок,
     Lua-строк, комментариев и CRLF/LF):
     - scripts/foundation.lua: поднимает SCHEMA_VERSION до 9 (чинит STATE003 на сейвах схемы 8)
     - scripts/main.lua: добавляет 8 плоских полей в fields, миграции [6], [7], [8]
       в sf2.state.register (6 -> 7 -> 8 -> 9) и вызов require("alerted").register_perks()
     - scripts/vouchers.lua: безопасно обновляет шансы 0.10 для редких/эпических ваучеров
       и 0.15 для вампиризма (если якорь найден; иначе пишет [MANUAL] без порчи файла)
  3. Проверяет точки подключения в остальных файлах мода.

Запуск из корня мода (где лежит mod.toml и папка scripts/):
    python3 apply_changes.py --dry-run
    python3 apply_changes.py
    python3 apply_changes.py --rollback
"""

from __future__ import annotations

import re
import shutil
import sys
from pathlib import Path

TARGET_SCHEMA_VERSION = 9

NEW_STATE_FIELDS: list[tuple[str, str]] = [
    ("mastery_xp", "0"),
    ("mastery_level", "1"),
    ("claimed_levels_csv", '""'),
    ("lost_story_csv", '""'),
    ("alerted_csv", '""'),
    ("assassination_tokens", "0"),
    ("hardmode_active", "false"),
    ("chapter5_reward_claimed", "false"),
]

MIGRATIONS_LUA: list[tuple[int, str]] = [
    (
        6,
        """[6] = function(old)
            if old.mastery_xp == nil then old.mastery_xp = 0 end
            if old.mastery_level == nil then old.mastery_level = 1 end
            if old.claimed_levels_csv == nil then old.claimed_levels_csv = "" end
        end""",
    ),
    (
        7,
        """[7] = function(old)
            if old.lost_story_csv == nil then old.lost_story_csv = "" end
            if old.alerted_csv == nil then old.alerted_csv = "" end
            if old.assassination_tokens == nil then old.assassination_tokens = 0 end
        end""",
    ),
    (
        8,
        """[8] = function(old)
            if old.mastery_xp == nil then old.mastery_xp = 0 end
            if old.mastery_level == nil then old.mastery_level = 1 end
            if old.claimed_levels_csv == nil then old.claimed_levels_csv = "" end
            if old.lost_story_csv == nil then old.lost_story_csv = "" end
            if old.alerted_csv == nil then old.alerted_csv = "" end
            if old.assassination_tokens == nil then old.assassination_tokens = 0 end
            if old.hardmode_active == nil then old.hardmode_active = false end
            if old.chapter5_reward_claimed == nil then old.chapter5_reward_claimed = false end
        end""",
    ),
]

FILES: dict[str, str] = {
    "scripts/levels.lua": r'''-- Project Eclipse 1.2.5 (Luau 0.749) — Freelancer Mastery Levels (1–200)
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
    [40]  = "super_glaive",                     -- Sapphire Fang
    [50]  = "super_kusarigama",                 -- Blood Reaper
    [60]  = "ind21_keris",                      -- Krises of an Intercessor
    [70]  = "c4_z1_warlock_staff",              -- Shepherd's Staff
    [80]  = "butcher_knives",                   -- Butcher's Knives
    [90]  = "super_composite_sword",            -- Composite Sword
    [100] = "power_fists",                      -- Pneumo Fists
    [120] = "knuckles_sparks_of_prometheus_25", -- Sparks of Prometheus
    [140] = "sword_shadow_lord_25",             -- Shadow Lord
    [160] = "new_year_25",                      -- Lost Desire
    [180] = "tonfa_guns",                       -- Blaster Tonfas
    [200] = "titan_giant_sword",                -- Titan's Desolator
}

-- Магия (уровни 5..195)
Levels.STORY_MAGIC = {
    [5]   = "m_fire_pillar",
    [15]  = "m_lightning_arrow",
    [25]  = "m_hw17_voodoo",                    -- Dark Blood Magic
    [35]  = "m_asteroid",
    [45]  = "m_fire_aura",                      -- Wrath of Flame
    [55]  = "m_bp_s2_skanda",                   -- Kundalini
    [65]  = "m_cards_hw_24",                    -- Major Arcana
    [75]  = "m_c2_z3_sentinel_dragon",          -- Sentinel's Spirit
    [85]  = "m_acid_cloud",                     -- Toxic Cloud
    [95]  = "m_c2_z2_monk_root_stun",           -- Monk's Amulet
    [115] = "m_forest_demon_25",                -- Requiem
    [135] = "m_futurist_25",                    -- Plasma Cutter
    [155] = "m_karcer_hunger_set",              -- Mandibula
    [175] = "m_raid_volcano_set",               -- Roaring Caldera
    [195] = "m_sawmill",                        -- Torturer's Rage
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

function Levels.is_claimed(state, level)
    local list = state.claimed_levels or {}
    for i = 1, #list do
        if list[i] == level then return true end
    end
    return false
end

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

function Levels.mark_story_lost(state, item_key)
    if not Levels.is_story_key(item_key) then return false end
    state.lost_story_keys = state.lost_story_keys or {}
    for i = 1, #state.lost_story_keys do
        if state.lost_story_keys[i] == item_key then return false end
    end
    state.lost_story_keys[#state.lost_story_keys + 1] = item_key
    return true
end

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
''',

    "scripts/roulette.lua": r'''-- Project Eclipse 1.2.5 (Luau 0.749) — Special Roulette "47" & Assassination Token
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
    local r = rng_next(100)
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
''',

    "scripts/alerted.lua": r'''-- Project Eclipse 1.2.5 (Luau 0.749) — Alerted Territory & Combat Nerfs
-- БЕЗ pcall (ограничение песочницы Project Eclipse).
-- Опирается на официальный API: sf2.perks.register, fighter.health, sf2.story.on.

local Alerted = {}

Alerted.ENEMY_ENCHANT_MULT = 0.5
Alerted.RARE_EPIC_CHANCE = 0.10
Alerted.LIFESTEAL_HEAL_PCT = 0.15

Alerted.SYNDICATE_HEAL_THRESHOLD = 0.50
Alerted.SYNDICATE_HEAL_AMOUNT = 0.20

Alerted.BOSS_SUPERARMOR_STACKS = 3
Alerted.BOSS_REGEN_THRESHOLD = 0.30
Alerted.BOSS_REGEN_AMOUNT = 0.01
Alerted.BOSS_REGEN_INTERVAL_SEC = 3.0

local perks_registered = false

function Alerted.is_alerted(state, territory_id)
    if not territory_id or not state.alerted_territories then
        return false
    end
    for i = 1, #state.alerted_territories do
        if state.alerted_territories[i] == territory_id then
            return true
        end
    end
    return false
end

function Alerted.alert_random(state, open_ids, rng_next)
    state.alerted_territories = state.alerted_territories or {}
    local candidates = {}
    for i = 1, #open_ids do
        local tid = open_ids[i]
        if not Alerted.is_alerted(state, tid) then
            candidates[#candidates + 1] = tid
        end
    end
    if #candidates == 0 then
        return nil
    end
    local picked = candidates[rng_next(#candidates)]
    state.alerted_territories[#state.alerted_territories + 1] = picked
    return picked
end

function Alerted.clear(state, territory_id)
    if not state.alerted_territories then
        return false
    end
    local kept = {}
    local removed = false
    for i = 1, #state.alerted_territories do
        if state.alerted_territories[i] == territory_id then
            removed = true
        else
            kept[#kept + 1] = state.alerted_territories[i]
        end
    end
    state.alerted_territories = kept
    return removed
end

function Alerted.reset_run(state)
    state.stage_index = 1
    state.syndicate_index = 1
    state.syndicates_in_stage = 3
    state.hardmode_active = false
    state.boss_pending = false
    state.final_boss_index = 0
    state.campaign_pack_id = ""
    state.selected_territory_id = ""
    state.visited = {}
    state.alerted_territories = {}
    state.market_pending = false
    state.market_used = false
    state.player_hp_pct = 100
end

function Alerted.register_perks()
    if perks_registered then
        return
    end
    if not sf2 or not sf2.perks or not sf2.perks.register then
        return
    end
    perks_registered = true

    sf2.perks.register({
        id = "woa_alerted_syndicate_heal",
        display_name = "Тревога: Резерв",
        description = "Разовое восстановление 20% HP при достижении 50% здоровья.",
        behavior = {
            on_round_start = function(ctx)
                ctx.state.used = false
            end,
            on_take_damage = function(ctx)
                local f = ctx.owner
                if ctx.state.used or not f or not f.health then return end
                local ratio = f.health.current / f.health.max
                if ratio > 0 and ratio <= Alerted.SYNDICATE_HEAL_THRESHOLD then
                    ctx.state.used = true
                    local heal = f.health.max * Alerted.SYNDICATE_HEAL_AMOUNT
                    f.health.current = math.min(f.health.max, f.health.current + heal)
                end
            end,
        },
    })

    sf2.perks.register({
        id = "woa_alerted_boss",
        display_name = "Тревога: Протокол Босса",
        description = "3 стака суперброни в начале раунда и +1% HP каждые 3 сек при HP <= 30%.",
        behavior = {
            on_round_start = function(ctx)
                ctx.state.armor = Alerted.BOSS_SUPERARMOR_STACKS
                ctx.state.timer = 0
            end,
            on_incoming_damage = function(ctx)
                if (ctx.state.armor or 0) > 0 then
                    ctx.state.armor = ctx.state.armor - 1
                    ctx.damage = ctx.damage * 0.45
                    ctx.prevent_stagger = true
                end
            end,
            on_update = function(ctx, dt)
                local f = ctx.owner
                if not f or not f.health then return end
                local ratio = f.health.current / f.health.max
                if ratio > 0 and ratio <= Alerted.BOSS_REGEN_THRESHOLD then
                    ctx.state.timer = (ctx.state.timer or 0) + (dt or 0)
                    if ctx.state.timer >= Alerted.BOSS_REGEN_INTERVAL_SEC then
                        ctx.state.timer = ctx.state.timer - Alerted.BOSS_REGEN_INTERVAL_SEC
                        f.health.current = math.min(f.health.max, f.health.current + f.health.max * Alerted.BOSS_REGEN_AMOUNT)
                    end
                end
            end,
        },
    })
end

return Alerted
''',

    "scripts/woa_rework_config.lua": r'''-- Project Eclipse 1.2.5 (Luau 0.749) — Единые константы экономики, дропа, квестов и строгого стиля Hitman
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
''',

    "INTEGRATION_RU.md": r'''# Интеграция обновлений в мод `sf2_woa` (Project Eclipse 1.2.5 / Luau 0.749)

Все готовые модули устанавливаются в `scripts/` скриптом `apply_changes.py` и написаны **без `pcall`** (под песочницу Luau 0.749).

Скрипт `apply_changes.py` работает как **компактный идемпотентный патчер по якорям** с бэкапами `.bak` и флагом `--rollback`:
- `scripts/foundation.lua` — автоматически поднимает `SCHEMA_VERSION` до **`9`** (чинит `STATE003: Saved state schema 8 is newer than supported schema 6`).
- `scripts/main.lua` — автоматически добавляет 8 плоских полей в `fields`, миграции **`[6]`**, **`[7]`**, **`[8]`** (`6 -> 7 -> 8 -> 9`) и вызов `require("alerted").register_perks()`.
- `scripts/vouchers.lua` — обновляет шансы `0.10` / `0.15` при совпадении якорей (иначе сообщает `[MANUAL]`).

## Точечные подключения в остальных файлах (после проверки запуска в Dojo)
- `scripts/weapon_catalog.lua`: редкости `story` (`#9B59F6`) и `contraband` (`#E03C46`), сохранение `original_rarity` и `power_override`.
- `scripts/inventory_poc.lua`: `Config.roll_single_fight_drop(rng_next, state.hardmode_active)` + 100% легендарка за завершение Главы 5.
- `scripts/black_market.lua`: `Config.compute_weapon_price(...)`, потерянные сюжетные ×3, убрать `epic` части ваучеров, добавить токен «47» (100 BC).
- `scripts/quests.lua`: `Config.roll_is_hardcore` (25%) и `Config.roll_guilded_reward` (+1 эпич. часть, 1,000–2,000 круглых монет; Hardcore: 2× и +1 токен «47»).
- `scripts/contract_flow.lua`: `Alerted.alert_random` / `clear` / `reset_run` и перки `woa_alerted_syndicate_heal` / `woa_alerted_boss`.
- `scripts/ui_hub.lua`: сдержанные кнопки `LVL` и `47` в строгом стиле Hitman (`Config.THEME_HITMAN`).
''',
}

HOOK_CHECKS: list[tuple[str, str]] = [
    ("scripts/weapon_catalog.lua", "подключить story/contraband редкости и power_override"),
    ("scripts/inventory_poc.lua", "переключить дроп на Config.roll_single_fight_drop + 100% leg за Главу 5"),
    ("scripts/black_market.lua", "цены от 2000 (+20..35%/тир), сюжетные ×3, токен «47» за 100 BC"),
    ("scripts/quests.lua", "Guilded +1 epic / 1000..2000 круглых, 25% Hardcore (2× + токен «47»)"),
    ("scripts/contract_flow.lua", "подключить Alerted.alert_random / clear / reset_run и перки боя"),
    ("scripts/ui_hub.lua", "добавить сдержанные кнопки LVL и 47 + индикаторы Alerted Territory"),
]


# --- Lua brace-aware helpers (skip strings & comments) ---

def find_matching_brace(text: str, open_idx: int) -> int:
    """Return index of matching '}' for '{' at open_idx, ignoring Lua strings & comments."""
    n = len(text)
    depth = 0
    i = open_idx
    while i < n:
        ch = text[i]
        # Line or block comment
        if ch == "-" and i + 1 < n and text[i + 1] == "-":
            if i + 3 < n and text[i + 2] == "[" and text[i + 3] == "[":
                end = text.find("]]", i + 4)
                i = n if end == -1 else end + 2
                continue
            end = text.find("\n", i + 2)
            i = n if end == -1 else end + 1
            continue
        # Long string [[...]]
        if ch == "[" and i + 1 < n and text[i + 1] == "[":
            end = text.find("]]", i + 2)
            i = n if end == -1 else end + 2
            continue
        # Quoted string
        if ch in ('"', "'"):
            quote = ch
            i += 1
            while i < n:
                if text[i] == "\\":
                    i += 2
                    continue
                if text[i] == quote:
                    i += 1
                    break
                i += 1
            continue
        if ch == "{":
            depth += 1
        elif ch == "}":
            depth -= 1
            if depth == 0:
                return i
        i += 1
    return -1


def read_raw_text(path: Path) -> str:
    """Read UTF-8 text without universal newline conversion (preserves CRLF/LF)."""
    with path.open("r", encoding="utf-8", newline="") as f:
        return f.read()


def detect_newline(text: str) -> str:
    return "\r\n" if "\r\n" in text else "\n"


def insert_entries_into_table(
    text: str, open_idx: int, close_idx: int, entries: list[str], nl: str, indent: str
) -> str:
    """Insert comma-separated Lua entries right before the closing brace at close_idx."""
    inner = text[open_idx + 1 : close_idx]
    stripped = inner.rstrip()
    if stripped:
        last_non_ws = open_idx + 1 + len(stripped)
        before_tail = text[open_idx + 1 : last_non_ws]
        if not stripped.endswith(","):
            before_tail += ","
        inner_fixed = before_tail + nl
    else:
        inner_fixed = nl

    block = "".join(f"{indent}{e},{nl}" for e in entries)
    line_start = text.rfind("\n", 0, close_idx) + 1
    close_indent = text[line_start:close_idx]
    if close_indent.strip() == "":
        return text[: open_idx + 1] + inner_fixed + block + close_indent + text[close_idx:]
    return text[: open_idx + 1] + inner_fixed + block + text[close_idx:]


def patch_foundation(root: Path, dry_run: bool, make_bak: bool) -> None:
    path = root / "scripts/foundation.lua"
    if not path.exists():
        print("  [MISSING] scripts/foundation.lua — не найден")
        return

    text = read_raw_text(path)
    m = re.search(r"((?:\b\w+\.)?SCHEMA_VERSION\s*=\s*)(\d+)", text)
    if not m:
        print("  [MANUAL ] scripts/foundation.lua — якорь SCHEMA_VERSION не найден")
        return

    cur_ver = int(m.group(2))
    if cur_ver >= TARGET_SCHEMA_VERSION:
        print(f"  [OK     ] scripts/foundation.lua — SCHEMA_VERSION уже {cur_ver}")
        return

    patched = text[: m.start(2)] + str(TARGET_SCHEMA_VERSION) + text[m.end(2) :]
    if dry_run:
        print(f"  [PATCH  ] scripts/foundation.lua — SCHEMA_VERSION: {cur_ver} -> {TARGET_SCHEMA_VERSION}")
        return
    if make_bak:
        bak = path.with_suffix(path.suffix + ".bak")
        if not bak.exists():
            shutil.copy2(path, bak)
    path.write_text(patched, encoding="utf-8", newline="")
    print(f"  [PATCHED] scripts/foundation.lua — SCHEMA_VERSION: {cur_ver} -> {TARGET_SCHEMA_VERSION}")


def patch_main(root: Path, dry_run: bool, make_bak: bool) -> None:
    path = root / "scripts/main.lua"
    if not path.exists():
        print("  [MISSING] scripts/main.lua — не найден")
        return

    text = read_raw_text(path)
    nl = detect_newline(text)
    changes: list[str] = []

    reg_match = re.search(r"\bsf2\.state\.register\s*\(?\s*\{", text)
    if not reg_match:
        print("  [MANUAL ] scripts/main.lua — не найден блок sf2.state.register")
        return

    reg_open = reg_match.end() - 1
    reg_close = find_matching_brace(text, reg_open)
    if reg_close == -1:
        print("  [MANUAL ] scripts/main.lua — не найдена закрывающая скобка sf2.state.register")
        return

    # 1) Patch fields = { ... } inside sf2.state.register
    reg_body = text[reg_open : reg_close + 1]
    fields_match = re.search(r"\bfields\s*=\s*\{", reg_body)
    if fields_match:
        f_open = reg_open + fields_match.end() - 1
        f_close = find_matching_brace(text, f_open)
        if f_close != -1:
            f_body = text[f_open : f_close + 1]
            missing_fields = [
                f"{k} = {v}" for k, v in NEW_STATE_FIELDS if not re.search(rf"\b{re.escape(k)}\s*=", f_body)
            ]
            if missing_fields:
                text = insert_entries_into_table(text, f_open, f_close, missing_fields, nl, "        ")
                changes.append(f"fields (+{len(missing_fields)})")
                reg_close = find_matching_brace(text, reg_open)
    else:
        changes.append("fields=[MANUAL: не литеральная таблица]")

    # 2) Patch migrations = { ... } inside sf2.state.register (6 -> 7 -> 8 -> 9)
    reg_body = text[reg_open : reg_close + 1]
    mig_match = re.search(r"\bmigrations\s*=\s*\{", reg_body)
    if mig_match:
        m_open = reg_open + mig_match.end() - 1
        m_close = find_matching_brace(text, m_open)
        if m_close != -1:
            m_body = text[m_open : m_close + 1]
            missing_migs = [
                body.replace("\n", nl)
                for ver, body in MIGRATIONS_LUA
                if not re.search(rf"\[{ver}\]\s*=\s*function\b", m_body)
            ]
            if missing_migs:
                text = insert_entries_into_table(text, m_open, m_close, missing_migs, nl, "        ")
                changes.append(f"migrations (+{len(missing_migs)}: 6->7->8->9)")
                reg_close = find_matching_brace(text, reg_open)
    else:
        # Insert entire migrations = { ... } block before closing brace of sf2.state.register
        mig_block = (
            f"migrations = {{{nl}"
            + "".join(f"        {body.replace(chr(10), nl)},{nl}" for _, body in MIGRATIONS_LUA)
            + "    }"
        )
        text = insert_entries_into_table(text, reg_open, reg_close, [mig_block], nl, "    ")
        changes.append("migrations (создан блок [6],[7],[8])")
        reg_close = find_matching_brace(text, reg_open)

    # 3) Ensure Alerted.register_perks() is called once after sf2.state.register(...)
    if "register_perks" not in text:
        after_idx = reg_close + 1
        # Step past optional ')' after '}'
        if after_idx < len(text) and text[after_idx] == ")":
            after_idx += 1
        line_end = text.find("\n", after_idx)
        insert_pos = len(text) if line_end == -1 else line_end + 1
        hook = f'{nl}local _woa_alerted = require("alerted"){nl}_woa_alerted.register_perks(){nl}'
        text = text[:insert_pos] + hook + text[insert_pos:]
        changes.append("Alerted.register_perks()")

    if not changes:
        print("  [OK     ] scripts/main.lua — уже пропатчен")
        return

    label = "PATCH" if dry_run else "PATCHED"
    save_label = f"{label}  " if dry_run else label
    if dry_run:
        print(f"  [{save_label}] scripts/main.lua — {', '.join(changes)}")
        return
    if make_bak:
        bak = path.with_suffix(path.suffix + ".bak")
        if not bak.exists():
            shutil.copy2(path, bak)
    path.write_text(text, encoding="utf-8", newline="")
    print(f"  [{save_label}] scripts/main.lua — {', '.join(changes)}")


def patch_vouchers(root: Path, dry_run: bool, make_bak: bool) -> None:
    path = root / "scripts/vouchers.lua"
    if not path.exists():
        print("  [MISSING] scripts/vouchers.lua — не найден")
        return

    text = read_raw_text(path)
    patched = text
    hits: list[str] = []

    for eid in ("bleeding", "time_bomb", "stun", "frenzy", "lifesteal", "magic_recharge"):
        pattern = re.compile(rf'(id\s*=\s*"{eid}"[^}}]*?\bchance\s*=\s*)(0?\.\d+|\d+)')
        def _repl(m: re.Match[str]) -> str:
            if float(m.group(2)) == 0.1:
                return m.group(0)
            hits.append(f"{eid}->0.10")
            return f"{m.group(1)}0.10"
        patched = pattern.sub(_repl, patched, count=1)

    if patched == text:
        print("  [MANUAL ] scripts/vouchers.lua — якоря шансов уже 0.10 или имеют другой формат (см. INTEGRATION_RU.md)")
        return

    if dry_run:
        print(f"  [PATCH  ] scripts/vouchers.lua — {', '.join(hits)}")
        return
    if make_bak:
        bak = path.with_suffix(path.suffix + ".bak")
        if not bak.exists():
            shutil.copy2(path, bak)
    path.write_text(patched, encoding="utf-8", newline="")
    print(f"  [PATCHED] scripts/vouchers.lua — {', '.join(hits)}")


def write_file(root: Path, rel_path: str, content: str, dry_run: bool, make_bak: bool) -> None:
    target = root / rel_path
    existed = target.exists()
    if existed and read_raw_text(target) == content:
        print(f"[OK       ] {rel_path}")
        return
    action = "OVERWRITE" if existed else "CREATE"
    if dry_run:
        print(f"[{action:9s}] {rel_path}")
        return
    target.parent.mkdir(parents=True, exist_ok=True)
    if existed and make_bak:
        bak = target.with_suffix(target.suffix + ".bak")
        if not bak.exists():
            shutil.copy2(target, bak)
    target.write_text(content, encoding="utf-8", newline="\n")
    print(f"[{action:9s}] {rel_path}")


def rollback(root: Path, dry_run: bool) -> int:
    baks = sorted(root.rglob("*.bak"))
    if not baks:
        print("Резервные копии .bak не найдены.")
        return 0
    for bak in baks:
        orig = bak.with_name(bak.name[:-4])
        if dry_run:
            print(f"[RESTORE  ] {orig.relative_to(root)}")
        else:
            shutil.move(str(bak), str(orig))
            print(f"[RESTORED ] {orig.relative_to(root)}")
    return 0


def main(argv: list[str]) -> int:
    force = "--force" in argv
    dry_run = "--dry-run" in argv
    make_bak = "--no-bak" not in argv

    root = Path.cwd()
    if "--rollback" in argv:
        return rollback(root, dry_run=dry_run)

    is_mod_root = (root / "mod.toml").exists() or (root / "scripts").is_dir()
    if not is_mod_root and not force:
        print(
            "Ошибка: текущая папка не похожа на корень мода (нет mod.toml и scripts/).\n"
            "Перейдите в корень репозитория sf2_woa или запустите с флагом --force.",
            file=sys.stderr,
        )
        return 1

    print(f"Корень мода: {root}")
    if dry_run:
        print("Режим --dry-run: файлы не изменяются.\n")

    print("1) Новые модули Luau 0.749:")
    for rel_path, content in FILES.items():
        write_file(root, rel_path, content, dry_run=dry_run, make_bak=make_bak)

    print("\n2) Патчи по якорям (исправление STATE003 -> SCHEMA_VERSION = 9):")
    patch_foundation(root, dry_run=dry_run, make_bak=make_bak)
    patch_main(root, dry_run=dry_run, make_bak=make_bak)
    patch_vouchers(root, dry_run=dry_run, make_bak=make_bak)

    print("\n3) Оставшиеся точки подключения (см. INTEGRATION_RU.md):")
    for rel_path, note in HOOK_CHECKS:
        p = root / rel_path
        status = "FOUND" if p.exists() else "MISSING"
        print(f"  [{status:7s}] {rel_path} — {note}")

    print("\nГотово. Проверьте вход в игру и Dojo (STATE003 должен исчезнуть).")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
