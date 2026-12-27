-- Contract books (syndicate types), chosen at the start of every stage.
-- A book decides which optional money tasks show up most often, adds its own bonus to
-- every contract of the stage and names the regions its contracts are in.

local ContractPacks = {}

-- How many books lie on the desk at the start of a stage (1 to 8).
ContractPacks.OFFER_COUNT = 8

-- A book covers this many regions more than the stage has syndicates, so the last
-- contracts of a stage still leave a choice. The world has 8 regions.
ContractPacks.SPARE_REGIONS = 2

-- regions: where the syndicate works, the home regions first. A stage uses as many
-- of them from the start of the list as it needs (see ContractPacks.territories_for).
-- emblem: the line drawing on the cover (assets/sprites/fl_emb_*.asset).
ContractPacks.LIST = {
    {
        id = "syn_night", pack_name = "Ночной Синдикат", motto = "Контрабанда и засады",
        about = "Перевозит запретный груз по ночам и не оставляет свидетелей. Бьёт первым и уходит раньше, чем поднимут тревогу.",
        lines = { "Задания чаще на скорость.", "Каждый контракт: +100 денег." },
        task_tags = { "speed", "first" }, bonus_money = 100, bonus_crystals = 0,
        bonus_label = "+100 денег за контракт",
        icon = "core:ui/items/weapon9.img_weapon_super_sai", emblem = "fl_emb_night",
        regions = { "night_bridge", "dock", "village", "shades_ruins", "sakura", "fuji", "bamboo_grove", "volcano" },
    },
    {
        id = "syn_bamboo", pack_name = "Бамбуковый Клан", motto = "Стража и оборона",
        about = "Держит лесные тропы и берёт плату за проход. Его бойцы терпеливы: ждут ошибки и наказывают за неё.",
        lines = { "Задания чаще на блоки и уклонения.", "Каждый контракт: +2 Blood Crystals." },
        task_tags = { "guard", "dodge" }, bonus_money = 0, bonus_crystals = 2,
        bonus_label = "+2 Blood Crystals за контракт",
        icon = "core:ui/items/weapon25.img_weapon_naginata", emblem = "fl_emb_bamboo",
        regions = { "bamboo_grove", "sakura", "fuji", "village", "night_bridge", "dock", "volcano", "shades_ruins" },
    },
    {
        id = "syn_fire", pack_name = "Огненная Деревня", motto = "Грубая сила",
        about = "Жжёт непокорные селения и забирает всё, что уцелело. Тонкой работы не знает: давит числом и напором.",
        lines = { "Задания чаще на серии и удары оружием.", "Каждый контракт: +150 денег, +1 кристалл." },
        task_tags = { "combo", "weapon" }, bonus_money = 150, bonus_crystals = 1,
        bonus_label = "+150 денег, +1 кристалл",
        icon = "core:ui/items/weapon15.img_weapon_fire_batons", emblem = "fl_emb_fire",
        regions = { "village", "volcano", "fuji", "dock", "bamboo_grove", "shades_ruins", "night_bridge", "sakura" },
    },
    {
        id = "syn_shades", pack_name = "Теневые Руины", motto = "Тихая работа",
        about = "Прячется в развалинах старых крепостей и торгует чужими тайнами. Ценит чистую работу без лишних следов.",
        lines = { "Задания чаще на чистую победу.", "Каждый контракт: +50 денег, +3 кристалла." },
        task_tags = { "clean", "dodge" }, bonus_money = 50, bonus_crystals = 3,
        bonus_label = "+50 денег, +3 кристалла",
        icon = "core:ui/items/weapon14.img_weapon_shocker_claws", emblem = "fl_emb_shades",
        regions = { "shades_ruins", "night_bridge", "volcano", "sakura", "village", "dock", "fuji", "bamboo_grove" },
    },
    {
        id = "syn_blade", pack_name = "Орден Тихого Клинка", motto = "Точность и хладнокровие",
        about = "Школа наёмных мастеров клинка. Один выверенный удар здесь ставят выше десятка суетливых.",
        lines = { "Задания чаще на удары в голову и криты.", "Каждый контракт: +200 денег." },
        task_tags = { "head", "crit" }, bonus_money = 200, bonus_crystals = 0,
        bonus_label = "+200 денег за контракт",
        icon = "core:ui/items/weapon6.img_weapon_golden_katana", emblem = "fl_emb_blade",
        regions = { "fuji", "sakura", "village", "night_bridge", "shades_ruins", "bamboo_grove", "dock", "volcano" },
    },
    {
        id = "syn_pagoda", pack_name = "Чёрная Пагода", motto = "Выносливость",
        about = "Закрытый монастырь, где бойцов годами учат терпеть боль. Берёт измором: кто устал первым, тот проиграл.",
        lines = { "Задания чаще на запас здоровья.", "Каждый контракт: +4 Blood Crystals." },
        task_tags = { "clean", "guard" }, bonus_money = 0, bonus_crystals = 4,
        bonus_label = "+4 Blood Crystals за контракт",
        icon = "core:ui/items/weapon1.img_weapon_super_kusarigama", emblem = "fl_emb_pagoda",
        regions = { "volcano", "shades_ruins", "bamboo_grove", "dock", "fuji", "night_bridge", "sakura", "village" },
    },
    {
        id = "syn_north", pack_name = "Северный Орден", motto = "Холодный расчёт",
        about = "Наёмники с ледяных перевалов. Каждый бой у них расписан заранее: быстрый вход, точный удар, быстрый уход.",
        lines = { "Задания чаще на скорость и криты.", "Каждый контракт: +100 денег, +2 кристалла." },
        task_tags = { "speed", "crit" }, bonus_money = 100, bonus_crystals = 2,
        bonus_label = "+100 денег, +2 кристалла",
        icon = "core:ui/items/weapon10.img_weapon_northern_hammer", emblem = "fl_emb_north",
        regions = { "village", "night_bridge", "shades_ruins", "fuji", "dock", "volcano", "sakura", "bamboo_grove" },
    },
    {
        id = "syn_lotus", pack_name = "Железный Лотос", motto = "Натиск и сталь",
        about = "Портовая гильдия оружейников и вышибал. Не отступает ни на шаг и первой идёт в размен ударами.",
        lines = { "Задания чаще на первый удар и удары оружием.", "Каждый контракт: +250 денег." },
        task_tags = { "first", "weapon" }, bonus_money = 250, bonus_crystals = 0,
        bonus_label = "+250 денег за контракт",
        icon = "core:ui/items/weapon9.img_weapon_battle_hammers", emblem = "fl_emb_lotus",
        regions = { "dock", "bamboo_grove", "sakura", "volcano", "night_bridge", "village", "fuji", "shades_ruins" },
    },
}

local ALL_REGIONS = { "night_bridge", "bamboo_grove", "village", "shades_ruins", "dock", "fuji", "volcano", "sakura" }

local NO_PACK = {
    id = "", pack_name = "Пакет не выбран", motto = "", lines = {}, task_tags = {},
    bonus_money = 0, bonus_crystals = 0, bonus_label = "нет бонуса",
    icon = "core:ui/items/weapon6.img_weapon_golden_katana", emblem = "fl_emb_blade",
    about = "", regions = ALL_REGIONS,
}

function ContractPacks.get_by_id(pack_id)
    for i = 1, #ContractPacks.LIST do
        if ContractPacks.LIST[i].id == pack_id then
            return ContractPacks.LIST[i], i
        end
    end
    return NO_PACK, 0
end

function ContractPacks.resolve(state)
    return ContractPacks.get_by_id(type(state) == "table" and state.campaign_pack_id or "")
end

function ContractPacks.has_pack(state)
    local _, idx = ContractPacks.resolve(state)
    return idx > 0
end

local function step(seed)
    return (seed * 1103515245 + 12345) % 2147483648
end



-- How many regions a book covers in a stage with the given number of syndicates.
function ContractPacks.region_count(syndicates_in_stage)
    local n = math.floor(tonumber(syndicates_in_stage) or 3) + ContractPacks.SPARE_REGIONS
    if n < 2 then n = 2 end
    if n > #ALL_REGIONS then n = #ALL_REGIONS end
    return n
end

-- The ids of the regions the book's contracts are in during the current stage.
function ContractPacks.territories_for(pack, state)
    local regions = (type(pack) == "table" and type(pack.regions) == "table") and pack.regions or ALL_REGIONS
    local n = ContractPacks.region_count(type(state) == "table" and state.syndicates_in_stage or 3)
    local out = {}
    for i = 1, math.min(n, #regions) do
        out[i] = regions[i]
    end
    return out
end

function ContractPacks.has_territory(pack, state, territory_id)
    local ids = ContractPacks.territories_for(pack, state)
    for i = 1, #ids do
        if ids[i] == territory_id then
            return true
        end
    end
    return false
end

-- The books on the desk at the start of a stage. With fewer books than syndicates
-- the same stage always offers the same ones, so reopening the screen cannot reroll.
function ContractPacks.offer(state)
    local count = math.floor(tonumber(ContractPacks.OFFER_COUNT) or 8)
    if count < 1 then count = 1 end
    if count >= #ContractPacks.LIST then
        local all = {}
        for i = 1, #ContractPacks.LIST do
            all[i] = ContractPacks.LIST[i]
        end
        return all
    end
    local seed = ((state and state.stage_index) or 1) * 7919 + 104729
    local pool = {}
    for i = 1, #ContractPacks.LIST do
        pool[i] = ContractPacks.LIST[i]
    end
    local out = {}
    for _ = 1, count do
        seed = step(seed)
        local idx = (math.floor(seed / 65536) % #pool) + 1
        table.insert(out, table.remove(pool, idx))
    end
    return out
end

require("lang").bind({ ContractPacks.LIST, NO_PACK })

return ContractPacks
