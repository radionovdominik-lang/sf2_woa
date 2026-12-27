-- Who the player fights. Every opponent has a portrait and its own loadout:
-- a weapon and, by chance, armour, a helm, a ranged weapon and magic.
-- Leaders (bosses) always wear everything and carry two enchantments:
-- one on the weapon and one on the armour or the helm.
--
-- A fight can only use fighters that were registered while the mod loads, so the mod
-- builds a pool here (40 agents in 4 strength tiers, 5 leaders x 4 variants) and every
-- contract draws its targets from the pool.

local WeaponCatalog = require("weapon_catalog")
local Vouchers = require("vouchers")
local Rng = require("rng")

local Lang = require("lang")
local tr = Lang.t

local Enemies = {}

Enemies.AGENTS = {}
Enemies.BOSSES = {}
Enemies.AGENTS_PER_TIER = 10
Enemies.BOSS_VARIANTS = 4
Enemies.MAX_TARGETS = 4

local TEMPLATE = "core:warrior-templates/default"
local BODY_ID = "core:items/armor/body"
local HEAD_ID = "core:items/helm/head"

local AGENT_NAMES = {
    "Шрам", "Клык", "Щербатый", "Кривой", "Бродяга", "Пёс", "Сыч", "Хромой", "Крыса", "Молчун",
    "Ворон", "Пепел", "Кобра", "Тесак", "Лис", "Гром", "Змей", "Жнец", "Копоть", "Шип",
    "Палач", "Призрак", "Клинок", "Стервятник", "Волк", "Тень", "Гадюка", "Коготь", "Буран", "Мрак",
    "Ассасин", "Душегуб", "Кровопийца", "Потрошитель", "Демон", "Фантом", "Каратель", "Костолом", "Вестник", "Могильщик",
}

-- Core portrait names (Core IDs -> Art, ui/users).
local AGENT_PORTRAITS = {
    "man_katana", "man_axe", "man_batons", "man_big_hammer", "man_knives", "man_staff", "man_machete", "man_fists", "man_nunchaku", "man_tatoo",
    "man_katana_2", "man_batons_2", "man_big_swords", "man_claws", "man_dadao", "man_glaive", "man_spear", "man_tonfa", "man_trident", "man_maces",
    "man_chinese_sabre", "man_clutches", "man_crescent", "man_daggers", "man_keris", "man_naginata", "man_sai_2", "man_sickle", "man_sword", "man_yari",
    "man_night", "man_scythe", "man_shuang_gou", "man_swords", "man_heavy_staff", "man_batons_3", "man_kunai", "man_katar", "man_long_katana", "man_wakidzashi",
}

local function G(prefix, name, label)
    return { id = prefix .. name, label = label }
end

local ARMOR = {
    G("core:items/armor/armor_", "leather", "броня"), G("core:items/armor/armor_", "old_leather", "броня"),
    G("core:items/armor/armor_", "quilted", "броня"), G("core:items/armor/armor_", "chain", "броня"),
    G("core:items/armor/armor_", "bronze", "броня"), G("core:items/armor/armor_", "robe", "броня"),
    G("core:items/armor/armor_", "guard", "броня"), G("core:items/armor/armor_", "ronin", "броня"),
    G("core:items/armor/armor_", "kendo", "броня"), G("core:items/armor/armor_", "spike", "броня"),
    G("core:items/armor/armor_", "assassin", "броня"), G("core:items/armor/armor_", "legioner", "броня"),
    G("core:items/armor/armor_", "barbarian", "броня"), G("core:items/armor/armor_", "dark", "броня"),
    G("core:items/armor/armor_", "raven", "броня"), G("core:items/armor/armor_", "shogun", "броня"),
}

local HELM = {
    G("core:items/helm/helm_", "iron", "шлем"), G("core:items/helm/helm_", "bronze", "шлем"),
    G("core:items/helm/helm_", "steel", "шлем"), G("core:items/helm/helm_", "kabuto", "шлем"),
    G("core:items/helm/helm_", "conical_hat", "шлем"), G("core:items/helm/helm_", "kendo_mask", "шлем"),
    G("core:items/helm/helm_", "horned", "шлем"), G("core:items/helm/helm_", "legioner", "шлем"),
    G("core:items/helm/helm_", "spike", "шлем"), G("core:items/helm/helm_", "assassin", "шлем"),
    G("core:items/helm/helm_", "samurais", "шлем"), G("core:items/helm/helm_", "closed", "шлем"),
    G("core:items/helm/helm_", "dark", "шлем"), G("core:items/helm/helm_", "demon", "шлем"),
    G("core:items/helm/helm_", "general", "шлем"), G("core:items/helm/helm_", "silver", "шлем"),
}

local RANGED = {
    G("core:items/ranged/ranged_", "shurikens", "сюрикены"), G("core:items/ranged/ranged_", "kunai", "кунаи"),
    G("core:items/ranged/ranged_", "chakram", "чакрам"), G("core:items/ranged/ranged_", "needle", "иглы"),
    G("core:items/ranged/ranged_", "throwing_daggers", "метательные ножи"),
    G("core:items/ranged/ranged_", "silver_shurikens", "сюрикены"),
    G("core:items/ranged/ranged_", "throwing_axe", "метательные топоры"),
    G("core:items/ranged/ranged_", "heavy_shurikens", "сюрикены"),
    G("core:items/ranged/ranged_", "throwing_spikes", "шипы"), G("core:items/ranged/ranged_", "weighed_kunai", "кунаи"),
}

local MAGIC = {
    G("core:items/magic/magic_", "fire_ball", "магия огня"), G("core:items/magic/magic_", "energy_ball", "магия энергии"),
    G("core:items/magic/magic_", "lightning_arrow", "магия молнии"), G("core:items/magic/magic_", "ice_ball", "магия льда"),
    G("core:items/magic/magic_", "water_ball", "магия воды"), G("core:items/magic/magic_", "fire_pillar", "магия огня"),
    G("core:items/magic/magic_", "wave", "силовая волна"), G("core:items/magic/magic_", "bomb", "тёмный взрыв"),
    G("core:items/magic/magic_", "asteroid", "астероид"), G("core:items/magic/magic_", "death_ray", "силовой луч"),
}

local function D(perk, name, slot)
    return { perk = "core:perks/perk_item_special_" .. perk, name = name, slot = slot }
end

-- Enchantments a leader can have on the armour or on the helm.
local DEFENSE_ENCHANTS = {
    D("damage_absorption_body_armor", "Поглощение урона", "броня"), D("damage_absorption_head_helm", "Поглощение урона", "шлем"),
    D("damage_return_armor", "Возврат урона", "броня"),            D("damage_return_helm", "Возврат урона", "шлем"),
    D("regeneration_armor", "Регенерация", "броня"),               D("regeneration_helm", "Регенерация", "шлем"),
    D("rejuvenation_armor", "Омоложение", "броня"),                D("rejuvenation_helm", "Омоложение", "шлем"),
    D("shielding_armor", "Щит", "броня"),                          D("shielding_helm", "Щит", "шлем"),
    D("frenzy_defense_armor", "Неистовство", "броня"),             D("frenzy_defense_helm", "Неистовство", "шлем"),
    D("magic_pain_recharge_armor", "Восполнение магии", "броня"),  D("magic_pain_recharge_helm", "Восполнение магии", "шлем"),
    D("critical_protection_helm", "Защита от критов", "шлем"),
}

-- Who leads what: three stage leaders in turn, then the two final leaders.
Enemies.BOSS_SLOTS = {
    { name = "Архонт Теней",             portrait = "character_shroud",      rarities = { "rare", "epic" } },
    { name = "Мастер Печатей",           portrait = "character_fanatic",     rarities = { "rare", "epic" } },
    { name = "Наместник Безвременья",    portrait = "character_emperor",     rarities = { "rare", "epic" } },
    { name = "Первый Финальный Главарь", portrait = "character_sadist",      rarities = { "epic", "legendary" } },
    { name = "Второй Финальный Главарь", portrait = "character_prince_evil", rarities = { "epic", "legendary" } },
}

-- What the agents of a tier may carry. Chances are in percent.
local TIERS = {
    { rarities = { "common" },             armor = 35, helm = 30, ranged = 25, magic = 10, tactics = { "Standard" } },
    { rarities = { "common", "uncommon" }, armor = 55, helm = 50, ranged = 45, magic = 25, tactics = { "Standard", "Careful" } },
    { rarities = { "uncommon", "rare" },   armor = 75, helm = 70, ranged = 60, magic = 40, tactics = { "Standard", "Aggressive", "Careful" } },
    { rarities = { "rare", "epic" },       armor = 90, helm = 90, ranged = 75, magic = 60, tactics = { "Aggressive", "Standard", "Careful" } },
}

local function maybe(seed, percent, list)
    local hit, r
    hit, seed = Rng.chance(seed, percent)
    if not hit then
        return nil, seed
    end
    r, seed = Rng.roll(seed, #list)
    return list[r], seed
end

local function build_pool()
    local seed = 902107
    local n = 0
    for tier = 1, #TIERS do
        local def = TIERS[tier]
        local weapons = WeaponCatalog.of_rarities(def.rarities)
        for _ = 1, Enemies.AGENTS_PER_TIER do
            n = n + 1
            local a = { index = n, tier = tier, name = AGENT_NAMES[n], portrait = AGENT_PORTRAITS[n], is_boss = false }
            local r
            r, seed = Rng.roll(seed, #weapons)
            a.weapon = weapons[r]
            a.armor, seed = maybe(seed, def.armor, ARMOR)
            a.helm, seed = maybe(seed, def.helm, HELM)
            a.ranged, seed = maybe(seed, def.ranged, RANGED)
            a.magic, seed = maybe(seed, def.magic, MAGIC)
            r, seed = Rng.roll(seed, #def.tactics)
            a.tactic = def.tactics[r]
            Enemies.AGENTS[n] = a
        end
    end

    n = 0
    for slot = 1, #Enemies.BOSS_SLOTS do
        local def = Enemies.BOSS_SLOTS[slot]
        local weapons = WeaponCatalog.of_rarities(def.rarities)
        for variant = 1, Enemies.BOSS_VARIANTS do
            n = n + 1
            local b = { index = n, slot = slot, variant = variant, name = def.name, portrait = def.portrait, is_boss = true, tactic = "Aggressive" }
            local r
            r, seed = Rng.roll(seed, #weapons)
            b.weapon = weapons[r]
            r, seed = Rng.roll(seed, #ARMOR)
            b.armor = ARMOR[r]
            r, seed = Rng.roll(seed, #HELM)
            b.helm = HELM[r]
            r, seed = Rng.roll(seed, #RANGED)
            b.ranged = RANGED[r]
            r, seed = Rng.roll(seed, #MAGIC)
            b.magic = MAGIC[r]
            r, seed = Rng.roll(seed, #Vouchers.ENCHANT_LIST)
            b.weapon_enchant = Vouchers.ENCHANT_LIST[r]
            r, seed = Rng.roll(seed, #DEFENSE_ENCHANTS)
            b.defense_enchant = DEFENSE_ENCHANTS[r]
            Enemies.BOSSES[n] = b
        end
    end
end

build_pool()

-- Every core id the pool uses, for checking against the Core IDs catalog.
function Enemies.core_ids()
    local items, perks, portraits = {}, {}, {}
    local function add_entry(e)
        items[e.weapon.base_item_id] = true
        items[e.armor and e.armor.id or BODY_ID] = true
        items[e.helm and e.helm.id or HEAD_ID] = true
        if e.ranged then items[e.ranged.id] = true end
        if e.magic then items[e.magic.id] = true end
        portraits["core:ui/users/" .. e.portrait] = true
        if e.weapon_enchant then perks[e.weapon_enchant.perk] = true end
        if e.defense_enchant then perks[e.defense_enchant.perk] = true end
    end
    for i = 1, #Enemies.AGENTS do add_entry(Enemies.AGENTS[i]) end
    for i = 1, #Enemies.BOSSES do add_entry(Enemies.BOSSES[i]) end
    return items, perks, portraits
end

-- A fighter's name cannot change after loading, so every fighter is registered once per language.
local LANGUAGES = { "ru", "en" }

Lang.bind({ Enemies.AGENTS, Enemies.BOSSES })

-- Registers the fighters of the pool. Called once while the mod loads.
function Enemies.register(sf2)
    local function items_for(e)
        local list = {}
        local ids = { e.weapon.base_item_id, e.armor and e.armor.id or BODY_ID, e.helm and e.helm.id or HEAD_ID }
        if e.ranged then ids[#ids + 1] = e.ranged.id end
        if e.magic then ids[#ids + 1] = e.magic.id end
        for i = 1, #ids do
            local handle = sf2.items.get(ids[i])
            if handle then
                list[#list + 1] = handle
            end
        end
        return list
    end

    local count = 0
    for i = 1, #Enemies.AGENTS do
        local e = Enemies.AGENTS[i]
        e.fighters = {}
        for _, code in ipairs(LANGUAGES) do
            e.fighters[code] = sf2.fighters.register {
                id = "fl_agent_" .. tostring(i) .. ((code == "ru") and "" or "_en"),
                fighter = TEMPLATE,
                first_name = (code == "ru") and e.name or Lang.english(e.name),
                avatar = e.portrait,
                level = 1,
                tactic = e.tactic,
                skeleton = "Skeleton",
                items = items_for(e),
            }
            count = count + 1
        end
    end
    for i = 1, #Enemies.BOSSES do
        local e = Enemies.BOSSES[i]
        e.fighters = {}
        for _, code in ipairs(LANGUAGES) do
            e.fighters[code] = sf2.fighters.register {
                id = "fl_boss_" .. tostring(e.slot) .. "_" .. tostring(e.variant) .. ((code == "ru") and "" or "_en"),
                fighter = TEMPLATE,
                first_name = (code == "ru") and e.name or Lang.english(e.name),
                avatar = e.portrait,
                level = 1,
                tactic = e.tactic,
                skeleton = "Skeleton",
                items = items_for(e),
                perks = {
                    { perk = sf2.perks.get(e.weapon_enchant.perk), chance = e.weapon_enchant.chance, aspect = Vouchers.PERK_ASPECT },
                    { perk = sf2.perks.get(e.defense_enchant.perk), aspect = Vouchers.PERK_ASPECT },
                },
            }
            count = count + 1
        end
    end
    return count
end

-- The fighter of a pool entry, named in the language of the mod.
function Enemies.handle(entry)
    return entry.fighters and entry.fighters[Lang.current] or nil
end

function Enemies.tier_for_stage(stage_index)
    local tier = math.floor(tonumber(stage_index) or 1)
    if tier < 1 then tier = 1 end
    if tier > #TIERS then tier = #TIERS end
    return tier
end

-- How many targets a syndicate contract has: 1 on stage 1, up to 4 from stage 4 on.
-- Territories of one stage differ by one target, so the map gives a choice.
function Enemies.target_count(stage_index, seed)
    local most = math.floor(tonumber(stage_index) or 1)
    if most < 1 then most = 1 end
    if most > Enemies.MAX_TARGETS then most = Enemies.MAX_TARGETS end
    if most <= 1 then
        return 1
    end
    local r = Rng.roll(Rng.mix(seed, 17), 2)
    return (r == 1) and (most - 1) or most
end

-- `count` different agents of the stage's tier. The same seed always gives the same agents.
function Enemies.pick_agents(stage_index, seed, count)
    local tier = Enemies.tier_for_stage(stage_index)
    local pool = {}
    local first = (tier - 1) * Enemies.AGENTS_PER_TIER
    for i = 1, Enemies.AGENTS_PER_TIER do
        pool[i] = Enemies.AGENTS[first + i]
    end
    local out = {}
    local s = Rng.mix(seed, 29, tier)
    for _ = 1, math.min(count, #pool) do
        local r
        r, s = Rng.roll(s, #pool)
        out[#out + 1] = table.remove(pool, r)
    end
    return out
end

function Enemies.pick_boss(slot, seed)
    if slot < 1 then slot = 1 end
    if slot > #Enemies.BOSS_SLOTS then slot = #Enemies.BOSS_SLOTS end
    local variant = Rng.roll(Rng.mix(seed, 31, slot), Enemies.BOSS_VARIANTS)
    return Enemies.BOSSES[(slot - 1) * Enemies.BOSS_VARIANTS + variant]
end

function Enemies.avatar_sprite(entry)
    return "core:ui/users/" .. tostring(entry.portrait)
end

-- "Katana, броня, шлем, сюрикены, магия огня"
function Enemies.gear_line(entry)
    local parts = { entry.weapon.name }
    if entry.armor then parts[#parts + 1] = entry.armor.label end
    if entry.helm then parts[#parts + 1] = entry.helm.label end
    if entry.ranged then parts[#parts + 1] = entry.ranged.label end
    if entry.magic then parts[#parts + 1] = entry.magic.label end
    return table.concat(parts, ", ")
end

-- "Оружие: Бомба  •  Шлем: Щит"
function Enemies.enchant_line(entry)
    if not entry.is_boss then
        return ""
    end
    local slot = entry.defense_enchant.perk:find("_helm$") and tr("Шлем") or tr("Броня")
    return tr("Оружие: ") .. entry.weapon_enchant.name .. "  •  " .. slot .. ": " .. entry.defense_enchant.name
end

return Enemies
