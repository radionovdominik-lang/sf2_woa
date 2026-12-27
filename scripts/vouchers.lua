-- Vouchers enchant the weapons of the Arsenal.
--   Common voucher   -> Precision, Weakness, Overheat
--   Uncommon voucher -> Poisoning, Bloodrage, Enfeeble (the curse)
--   Rare voucher     -> Bleeding, Time Bomb, Stun
--   Epic voucher     -> Frenzy, Lifesteal, Magic Recharge on hit
-- Vouchers are made only from fragments: five fragments of a tier make a voucher of that tier.
-- Syndicates drop Common, Uncommon and Rare fragments; Epic ones are sold on the Black Market.
-- A weapon holds one enchantment; a new one replaces the old one.
-- The enchantments are the game's own weapon enchantment perks (Core IDs -> Perks).

local Rng = require("rng")

local Vouchers = {}

Vouchers.FRAGMENTS_PER_VOUCHER = 5

-- Strength of the enchantment perks on a fighter. Fighters of this mode are level 1,
-- so the value is small. Raise it if the effects feel too weak in the game.
Vouchers.PERK_ASPECT = 60

local function E(id, name, perk, icon, chance, desc)
    return {
        id = id,
        name = name,
        perk = "core:perks/perk_item_special_" .. perk,
        icon = "core:ui/skills/enchantment" .. icon,
        chance = chance,
        desc = desc,
    }
end

-- Ids are saved with the weapon, so never rename them.
Vouchers.ENCHANT_LIST = {
    E("precision",      "Меткость",             "precision_weapon",             "criticalchance", 0.20, "Шанс, что удар оружием станет критическим."),
    E("weakness",       "Ослабление",           "weakness_weapon",              "weakness",       0.20, "Шанс ослабить противника: его удары бьют слабее."),
    E("overheat",       "Перегрев",             "overheat_weapon",              "overheat",       0.20, "Шанс разогреть оружие: следующие удары сильнее."),
    E("poison",         "Отравление",           "intoxication_weapon",          "intoxication",   0.20, "Шанс отравить: противник теряет здоровье со временем."),
    E("bloodrage",      "Жажда крови",          "bloodrage_weapon",             "bloodrage",      0.20, "Шанс ударить намного сильнее ценой своего здоровья."),
    E("enfeeble",       "Проклятие",            "enfeeble_weapon",              "enfeeble",       0.20, "Шанс проклясть противника: он на время слабеет."),
    E("bleeding",       "Кровотечение",         "bleeding_weapon",              "bleeding",       0.20, "Шанс вызвать кровотечение: урон со временем."),
    E("time_bomb",      "Бомба",                "time_bomb_weapon",             "timebomb",       0.15, "Шанс повесить бомбу: она взрывается чуть позже."),
    E("stun",           "Оглушение",            "stun_weapon",                  "stun",           0.12, "Шанс оглушить противника на несколько секунд."),
    E("frenzy",         "Неистовство",          "frenzy_weapon",                "frenzy",         0.20, "Шанс впасть в неистовство: удары сильнее."),
    E("lifesteal",      "Похищение здоровья",   "lifesteal_weapon",             "lifedrain",      0.20, "Шанс вернуть себе здоровье от удара."),
    E("magic_recharge", "Восстановление магии", "magic_damage_recharge_weapon", "magicrecharge",  0.25, "Удары оружием быстрее заряжают магию."),
}

-- What a syndicate's fragment can be (sum = 100). Epic fragments never drop.
Vouchers.FRAGMENT_DROP = { { id = "common", weight = 50 }, { id = "uncommon", weight = 30 }, { id = "rare", weight = 20 } }

-- weight: chance of the tier of a leader's random voucher (sum = 100).
-- price: Blood Crystals for one fragment on the Black Market.
Vouchers.TIERS = {
    { id = "common",   label = "Обычный ваучер",   short = "Обычн.",   color = "#9AA4B2", weight = 50, price = 2,
      enchants = { "precision", "weakness", "overheat" } },
    { id = "uncommon", label = "Необычный ваучер", short = "Необыч.", color = "#5AC46F", weight = 30, price = 4,
      enchants = { "poison", "bloodrage", "enfeeble" } },
    { id = "rare",     label = "Редкий ваучер",    short = "Редкий",    color = "#4DA3F5", weight = 15, price = 6,
      enchants = { "bleeding", "time_bomb", "stun" } },
    { id = "epic",     label = "Эпический ваучер", short = "Эпич.", color = "#B26EF2", weight = 5,  price = 10,
      enchants = { "frenzy", "lifesteal", "magic_recharge" } },
}

local enchant_by_id = {}
for i = 1, #Vouchers.ENCHANT_LIST do
    enchant_by_id[Vouchers.ENCHANT_LIST[i].id] = Vouchers.ENCHANT_LIST[i]
end

function Vouchers.enchant(enchant_id)
    if type(enchant_id) ~= "string" then
        return nil
    end
    return enchant_by_id[enchant_id]
end

function Vouchers.tier(tier_id)
    for i = 1, #Vouchers.TIERS do
        if Vouchers.TIERS[i].id == tier_id then
            return Vouchers.TIERS[i], i
        end
    end
    return nil, 0
end

function Vouchers.tier_of_enchant(enchant_id)
    for i = 1, #Vouchers.TIERS do
        local list = Vouchers.TIERS[i].enchants
        for k = 1, #list do
            if list[k] == enchant_id then
                return Vouchers.TIERS[i]
            end
        end
    end
    return nil
end

-- The three enchantments a voucher of this tier lets the player choose from.
function Vouchers.options(tier_id)
    local tier = Vouchers.tier(tier_id)
    local out = {}
    if tier then
        for i = 1, #tier.enchants do
            out[#out + 1] = enchant_by_id[tier.enchants[i]]
        end
    end
    return out
end

function Vouchers.ensure_fields(state)
    if type(state.vouchers) ~= "table" then
        state.vouchers = {}
    end
    for i = 1, #Vouchers.TIERS do
        local id = Vouchers.TIERS[i].id
        local n = tonumber(state.vouchers[id]) or 0
        if n < 0 then n = 0 end
        state.vouchers[id] = math.floor(n)
    end
    if type(state.fragments) ~= "table" then
        state.fragments = {}
    end
    for i = 1, #Vouchers.TIERS do
        local id = Vouchers.TIERS[i].id
        local n = tonumber(state.fragments[id]) or 0
        if n < 0 then n = 0 end
        state.fragments[id] = math.floor(n)
    end
    -- Before v0.12.0 fragments had no tier: they are kept as Common ones.
    local old = tonumber(state.voucher_fragments) or 0
    if old > 0 then
        state.fragments.common = state.fragments.common + math.floor(old)
    end
    state.voucher_fragments = 0
    return state
end

function Vouchers.count(state, tier_id)
    Vouchers.ensure_fields(state)
    return state.vouchers[tier_id] or 0
end

function Vouchers.total(state)
    Vouchers.ensure_fields(state)
    local n = 0
    for i = 1, #Vouchers.TIERS do
        n = n + state.vouchers[Vouchers.TIERS[i].id]
    end
    return n
end

function Vouchers.add(state, tier_id, amount)
    Vouchers.ensure_fields(state)
    if not Vouchers.tier(tier_id) then
        return false
    end
    state.vouchers[tier_id] = state.vouchers[tier_id] + (amount or 1)
    return true
end

-- Rolls the tier of a new voucher by the tier weights.
function Vouchers.roll_tier(state)
    local total = 0
    for i = 1, #Vouchers.TIERS do
        total = total + Vouchers.TIERS[i].weight
    end
    local r = Rng.state_roll(state, total)
    local acc = 0
    for i = 1, #Vouchers.TIERS do
        acc = acc + Vouchers.TIERS[i].weight
        if r <= acc then
            return Vouchers.TIERS[i]
        end
    end
    return Vouchers.TIERS[1]
end

function Vouchers.fragments(state, tier_id)
    Vouchers.ensure_fields(state)
    return state.fragments[tier_id] or 0
end

function Vouchers.fragments_total(state)
    Vouchers.ensure_fields(state)
    local n = 0
    for i = 1, #Vouchers.TIERS do
        n = n + state.fragments[Vouchers.TIERS[i].id]
    end
    return n
end

function Vouchers.add_fragments(state, tier_id, amount)
    Vouchers.ensure_fields(state)
    if not Vouchers.tier(tier_id) then
        return false
    end
    state.fragments[tier_id] = state.fragments[tier_id] + (amount or 1)
    return true
end

-- The tier of fragments that are found, not bought: never Epic.
function Vouchers.roll_fragment_tier(state)
    local r = Rng.state_roll(state, 100)
    local acc = 0
    for i = 1, #Vouchers.FRAGMENT_DROP do
        acc = acc + Vouchers.FRAGMENT_DROP[i].weight
        if r <= acc then
            return Vouchers.tier(Vouchers.FRAGMENT_DROP[i].id)
        end
    end
    return Vouchers.TIERS[1]
end

function Vouchers.can_assemble(state, tier_id)
    return Vouchers.fragments(state, tier_id) >= Vouchers.FRAGMENTS_PER_VOUCHER
end

-- Five fragments of a tier become one voucher of that tier.
function Vouchers.assemble(state, tier_id)
    local tier = Vouchers.tier(tier_id)
    if not tier or not Vouchers.can_assemble(state, tier_id) then
        return false, "not enough fragments"
    end
    state.fragments[tier_id] = state.fragments[tier_id] - Vouchers.FRAGMENTS_PER_VOUCHER
    Vouchers.add(state, tier_id, 1)
    return true, tier
end

-- Spends one voucher of the tier and puts the chosen enchantment on the weapon.
function Vouchers.apply(state, item, tier_id, enchant_id)
    Vouchers.ensure_fields(state)
    if type(item) ~= "table" then
        return false, "no weapon"
    end
    if item.category ~= "weapon" then
        return false, "vouchers enchant weapons only"
    end
    local tier = Vouchers.tier(tier_id)
    if not tier then
        return false, "unknown voucher"
    end
    if state.vouchers[tier_id] < 1 then
        return false, "no voucher of this tier"
    end
    local allowed = false
    for i = 1, #tier.enchants do
        if tier.enchants[i] == enchant_id then
            allowed = true
        end
    end
    if not allowed then
        return false, "this voucher does not give that enchantment"
    end
    state.vouchers[tier_id] = state.vouchers[tier_id] - 1
    item.enchantment_data = enchant_id
    return true, nil
end

function Vouchers.item_enchant(item)
    if type(item) ~= "table" then
        return nil
    end
    return Vouchers.enchant(item.enchantment_data)
end

require("lang").bind({ Vouchers.ENCHANT_LIST, Vouchers.TIERS })

return Vouchers
