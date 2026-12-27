-- The fixed gear list of the Arsenal: weapons, ranged weapons and magic.
-- Every kind exists once and has its own place on a stand and its own rarity:
--   slow, clumsy gear is Common and Uncommon, quick and strong gear is Rare, Epic and Legendary;
--   any knuckles and the Butcher's Knives are Legendary, anything axe-like and any kusarigama is Epic.
-- Every id and picture below is a real core entry (Core IDs catalog of the docs).

local WeaponCatalog = {}

WeaponCatalog.UNARMED_ID = "core:items/weapon/fists"

-- Only for saves from before v0.9.0, where these two ids stood for other weapons.
WeaponCatalog.LEGACY_ALIASES = {
    ["core:items/weapon/weapon_katana"] = "core:items/weapon/weapon_golden_katana",
    ["core:items/weapon/weapon_knives"] = "core:items/weapon/weapon_butcher_knives",
}

function WeaponCatalog.normalize_id(base_item_id)
    if type(base_item_id) ~= "string" then
        return WeaponCatalog.UNARMED_ID
    end
    return base_item_id
end

-- power: how much harder a weapon of this rarity hits than a Common one.
WeaponCatalog.RARITIES = {
    { id = "common",    label = "Обычное",     short = "Обычн.",   color = "#9AA4B2", bg = "#252B34", power = 1.00 },
    { id = "uncommon",  label = "Необычное",   short = "Необычн.", color = "#5AC46F", bg = "#1E3026", power = 1.10 },
    { id = "rare",      label = "Редкое",      short = "Редкое",   color = "#4DA3F5", bg = "#1B2A3C", power = 1.22 },
    { id = "epic",      label = "Эпическое",   short = "Эпич.",    color = "#B26EF2", bg = "#2B203A", power = 1.36 },
    { id = "legendary", label = "Легендарное", short = "Легенд.",  color = "#F2A533", bg = "#352817", power = 1.50 },
}

-- The kinds of gear, one group of stands each. rarer: how many times rarer than a weapon it drops.
WeaponCatalog.CATEGORIES = {
    { id = "weapon", label = "ОРУЖИЕ",      one = "Оружие",      rarer = 1, none = "БЕЗ ОРУЖИЯ (КУЛАКИ)" },
    { id = "ranged", label = "МЕТАТЕЛЬНОЕ", one = "Метательное", rarer = 2, none = "МЕТАТЕЛЬНОГО НЕТ" },
    { id = "magic",  label = "МАГИЯ",       one = "Магия",       rarer = 3, none = "МАГИИ НЕТ" },
}

-- code: what a save stores, so never change or reuse one. key: also used by the save and the rules.
local function I(code, category, key, item, name, sprite, subtype, rarity, note)
    return {
        code = code, category = category, key = key, name = name,
        base_item_id = "core:items/" .. category .. "/" .. item,
        sprite = "core:ui/items/" .. sprite,
        subtype = subtype, rarity = rarity, note = note,
    }
end

-- The order is the order on the stands: 40 cabinets a stand, commons first.
WeaponCatalog.ITEMS = {
    I(  2, "weapon", "knives", "weapon_knives", "Knives", "weapon1.img_weapon_knives", "Knives", "common", "Малый радиус, быстрые серии."),
    I(  3, "weapon", "steel_batons", "weapon_steel_batons", "Steel Batons", "weapon1.img_weapon_steel_batons", "Batons", "common", "Простые тяжёлые дубинки."),
    I(  4, "weapon", "staff", "weapon_staff", "Staff", "weapon2.img_weapon_staff", "Staff", "common", "Длинный шест."),
    I(  5, "weapon", "two_handed_cudgel", "weapon_two_handed_cudgel", "Two-handed Cudgel", "weapon6.img_weapon_two_handed_cudgel", "Cudgel", "common", "Очень медленная."),
    I(  6, "weapon", "northern_hammer", "weapon_northern_hammer", "Northern Hammer", "weapon10.img_weapon_northern_hammer", "TwoHandedBlunt", "common", "Тяжёлое и медленное."),
    I(  7, "weapon", "crusher", "weapon_crusher", "Crusher", "weapon20.img_weapon_crusher", "TwoHanded", "common", "Долгие мощные замахи."),
    I(  8, "weapon", "machete", "weapon_machete", "Machetes", "weapon1.img_weapon_machete", "Machete", "common", "Грубые удары."),
    I(  9, "weapon", "nunchaku", "weapon_nunchaku", "Nunchaku", "weapon25.img_weapon_nunchaku", "Nunchaku", "common", "Быстрые капризные серии."),
    I( 10, "weapon", "battle_hammers", "weapon_battle_hammers", "Battle Hammers", "weapon9.img_weapon_battle_hammers", "BattleHammers", "common", "Тяжёлые молоты."),
    I( 41, "weapon", "daggers", "weapon_daggers", "Daggers", "weapon1.img_weapon_daggers", "Knives", "common", "Малый радиус, быстрые серии."),
    I( 42, "weapon", "maces", "weapon_maces", "Maces", "weapon6.img_weapon_maces", "Batons", "common", "Простые тяжёлые дубинки."),
    I( 43, "weapon", "two_handed_mace", "weapon_two_handed_mace", "Two-handed Mace", "weapon8.img_weapon_two_handed_mace", "TwoHandedBlunt", "common", "Тяжёлое и медленное."),
    I( 44, "weapon", "dadao", "weapon_dadao", "Dadao", "weapon9.img_weapon_dadao", "TwoHanded", "common", "Долгие мощные замахи."),
    I( 45, "weapon", "heavy_hammer", "weapon_heavy_hammer", "Heavy Hammer", "weapon_super_cudgel", "TwoHanded", "common", "Долгие мощные замахи."),
    I( 46, "weapon", "heavy_staff", "weapon_heavy_staff", "Heavy Staff", "weapon4.img_weapon_heavy_staff", "Staff", "common", "Длинный шест."),
    I( 47, "weapon", "yari", "weapon_yari", "Yari", "weapon5.img_weapon_yari", "Spear", "common", "Колющие дальние выпады."),
    I( 48, "weapon", "hw14_broom", "weapon_hw14_broom", "Broomstick", "weapon20.img_weapon_hw14_broom", "Staff", "common", "Длинный шест."),
    I( 49, "weapon", "kunai", "weapon_kunai", "Kunais", "weapon_kunai", "Knives", "common", "Малый радиус, быстрые серии."),
    I( 50, "weapon", "tonfa", "weapon_tonfa", "Tonfas", "weapon2.img_weapon_tonfa", "Tonfa", "common", "Плотный ближний бой."),
    I( 51, "weapon", "triangle_knives", "weapon_triangle_knives", "Triangular Knives", "weapon1.img_weapon_daggers", "Knives", "common", "Малый радиус, быстрые серии."),
    I( 12, "weapon", "big_swords", "weapon_big_swords", "Big Swords", "weapon4.img_weapon_big_swords", "BigSwords", "uncommon", "Широкие взмахи."),
    I( 13, "weapon", "sharp_tonfa", "weapon_sharp_tonfa", "Blade Tonfas", "weapon10.img_weapon_sharp_tonfa", "Tonfa", "uncommon", "Плотный ближний бой."),
    I( 14, "weapon", "swords", "weapon_swords", "Swords", "weapon3.img_weapon_swords", "Swords", "uncommon", "Парные мечи."),
    I( 15, "weapon", "glaive", "weapon_glaive", "Glaive", "weapon6.img_weapon_glaive", "Glaive", "uncommon", "Длинное древко."),
    I( 16, "weapon", "trident", "weapon_trident", "Trident", "weapon10.img_weapon_trident", "Trident", "uncommon", "Колющие выпады."),
    I( 17, "weapon", "magari_yari", "weapon_magari_yari", "Magari Yari", "weapon8.img_weapon_magari_yari", "MagariYari", "uncommon", "Тяжёлое копьё."),
    I( 18, "weapon", "shuang_gou", "weapon_shuang_gou", "Shuang Gou", "weapon3.img_weapon_shuang_gou", "ShuangGou", "uncommon", "Крюки, цепкие серии."),
    I( 19, "weapon", "ae21_spear", "weapon_ae21_spear", "Hand of Prairie", "independenceday.weapon_ae21_spear", "Spear", "uncommon", "Колющие дальние выпады."),
    I( 20, "weapon", "silver_glaive", "weapon_silver_glaive", "Silver Glaive", "weapon8.img_weapon_silver_glaive", "SilverGlaive", "uncommon", "Двойная глефа."),
    I( 52, "weapon", "sai", "weapon_sai", "Sai", "weapon1.img_weapon_sai", "Sai", "uncommon", "Очень быстрые."),
    I( 53, "weapon", "katana", "weapon_katana", "Katana", "weapon21.img_weapon_katana", "Katana", "uncommon", "Быстрая катана."),
    I( 54, "weapon", "kukris", "weapon_kukris", "Kukris", "weapon12.img_weapon_im_swords", "Swords", "uncommon", "Парные мечи."),
    I( 55, "weapon", "morning_stars", "weapon_morning_stars", "Morning Stars", "weapon12.img_weapon_im_morningstars", "Batons", "uncommon", "Простые тяжёлые дубинки."),
    I( 56, "weapon", "butterfly_swords", "weapon_butterfly_swords", "Butterfly Swords", "weapon6.img_weapon_butterfly_swords", "Knives", "uncommon", "Малый радиус, быстрые серии."),
    I( 57, "weapon", "barbed_glaive", "weapon_barbed_glaive", "Barbed Glaive", "weapon12.img_weapon_im_glaive", "Glaive", "uncommon", "Длинное древко."),
    I( 58, "weapon", "elegant_staff", "weapon_elegant_staff", "Elegant Staff", "weapon12.img_weapon_im_staff", "Staff", "uncommon", "Длинный шест."),
    I( 59, "weapon", "steel_nunchaku", "weapon_steel_nunchaku", "Steel Nunchaku", "weapon3.img_weapon_steel_nunchaku", "Nunchaku", "uncommon", "Быстрые капризные серии."),
    I( 60, "weapon", "silver_spear", "weapon_silver_spear", "Silver Spear", "weapon10.img_weapon_silver_spear", "Spear", "uncommon", "Колющие дальние выпады."),
    I( 61, "weapon", "stilettos", "weapon_stilettos", "Stilettos", "weapon4.img_weapon_stilettos", "Sai", "uncommon", "Очень быстрые."),
    I( 62, "weapon", "moon_sabers", "weapon_moon_sabers", "Moon Sabers", "weapon8.img_weapon_moon_sabers", "Swords", "uncommon", "Парные мечи."),
    I( 63, "weapon", "ceremonial_shuang_gou", "weapon_ceremonial_shuang_gou", "Ceremonial Shuang Gou", "weapon9.img_weapon_ceremonial_shuang_gou", "ShuangGou", "uncommon", "Крюки, цепкие серии."),
    I( 64, "weapon", "war_shuang_gou", "weapon_war_shuang_gou", "War Shuang Gou", "weapon3.img_weapon_shuang_gou", "ShuangGou", "uncommon", "Крюки, цепкие серии."),
    I( 65, "weapon", "xmas14_canes", "weapon_xmas14_canes", "Candy Canes", "raiditems4.img_weapon_xmas14_canes.png", "ShuangGou", "uncommon", "Крюки, цепкие серии."),
    I( 66, "weapon", "xmas15_canes", "weapon_xmas15_canes", "Caramel Shuang Gou", "raiditems4.img_weapon_xmas15_canes", "ShuangGou", "uncommon", "Крюки, цепкие серии."),
    I( 67, "weapon", "xmas16_candy", "weapon_xmas16_candy", "Candy Rage", "raiditems4.img_weapon_xmas16_candy", "Machete", "uncommon", "Грубые удары."),
    I( 68, "weapon", "nodachi", "weapon_nodachi", "Nodachi", "weapon_nodachi", "TwoHanded", "uncommon", "Долгие мощные замахи."),
    I( 69, "weapon", "sawblade", "weapon_sawblade", "Sawblade", "weapon_sawblade", "OneHandedSword", "uncommon", "Лёгкий одноручный меч."),
    I( 70, "weapon", "bg_yari", "weapon_bg_yari", "Jumonji Yari", "weapon_bg_yari", "Spear", "uncommon", "Колющие дальние выпады."),
    I( 71, "weapon", "hw15_broom", "weapon_hw15_broom", "Devil's Broom", "weapon21.img_weapon_hw15_broom", "Staff", "uncommon", "Длинный шест."),
    I( 72, "weapon", "z6_nunchaku", "weapon_z6_nunchaku", "Heavy Nunchaku", "weapon10.img_weapon_z6_nunchaku", "Nunchaku", "uncommon", "Быстрые капризные серии."),
    I( 21, "weapon", "golden_katana", "weapon_golden_katana", "Golden Katana", "weapon6.img_weapon_golden_katana", "Katana", "rare", "Быстрая катана."),
    I( 22, "weapon", "naginata", "weapon_naginata", "Naginata", "weapon25.img_weapon_naginata", "Naginata", "rare", "Дальние удары."),
    I( 23, "weapon", "super_sai", "weapon_super_sai", "Harbinger Sai", "weapon9.img_weapon_super_sai", "Sai", "rare", "Очень быстрые."),
    I( 24, "weapon", "sickles", "weapon_sickles", "Sickles", "weapon8.img_weapon_sickles", "Sickles", "rare", "Быстрые серпы."),
    I( 25, "weapon", "keris", "weapon_keris", "Krises", "weapon2.img_weapon_keris", "Keris", "rare", "Колющие серии."),
    I( 26, "weapon", "ninja_sword", "weapon_ninja_sword", "Ninja Sword", "weapon1.img_weapon_ninja_sword", "NinjaSword", "rare", "Лёгкий клинок."),
    I( 27, "weapon", "steel_claws", "weapon_steel_claws", "Steel Claws", "weapon4.img_weapon_steel_claws", "SteelClaws", "rare", "Быстрые когти."),
    I( 28, "weapon", "indian_katar", "weapon_indian_katar", "Katars", "weapon10.img_weapon_indian_katar", "Katars", "rare", "Быстрые катары."),
    I( 29, "weapon", "crescent_knives", "weapon_crescent_knives", "Crescent Knives", "weapon2.img_weapon_crescent_knives", "CrescentKnives", "rare", "Ножи-полумесяцы."),
    I( 30, "weapon", "chinese_sabers", "weapon_chinese_sabers", "Oriental Sabers", "weapon5.img_weapon_chinese_sabers", "ChineseSabers", "rare", "Парные сабли."),
    I( 73, "weapon", "keen_katana", "weapon_keen_katana", "Keen Katana", "weapon13.img_weapon_im_katana", "Katana", "rare", "Быстрая катана."),
    I( 74, "weapon", "quenched_sai", "weapon_quenched_sai", "Quenched Sai", "weapon13.img_weapon_im_sai", "Sai", "rare", "Очень быстрые."),
    I( 75, "weapon", "mercenary_claws", "weapon_mercenary_claws", "Three-pronged Claws", "weapon_mercenary_claws", "Claws", "rare", "Быстрые когти."),
    I( 76, "weapon", "flayer_claws", "weapon_flayer_claws", "Flayer Claws", "weapon13.img_weapon_im_claws", "SteelClaws", "rare", "Быстрые когти."),
    I( 77, "weapon", "hw14_scythe", "weapon_hw14_scythe", "Grim Scythe", "halloween20.img_weapon_hw14_scythe", "Scythe", "rare", "Коса, огромный размах."),
    I( 78, "weapon", "hw15_scythe", "weapon_hw15_scythe", "Blade of Death", "weapon20.img_weapon_hw15_scythe", "Scythe", "rare", "Коса, огромный размах."),
    I( 79, "weapon", "hw17_daggers", "weapon_hw17_daggers", "Death's Jaw", "weapon16.img_weapon_hw17_daggers", "Daggers", "rare", "Быстрые парные клинки."),
    I( 80, "weapon", "hw17_staff", "weapon_hw17_staff", "Voodoo Spine", "weapon16.img_weapon_hw17_staff", "Staff", "rare", "Длинный шест."),
    I( 81, "weapon", "chny18_staff", "weapon_chny18_staff", "Chinese Dragon Staff", "weapon16.img_weapon_chny18_staff", "Staff", "rare", "Длинный шест."),
    I( 82, "weapon", "chny21_fan", "weapon_chny21_fan", "Festive Fans", "cny21_22.chny_fans", "Fans", "rare", "Быстрые веера."),
    I( 83, "weapon", "chny21_jian", "weapon_chny21_jian", "Victorious Jian", "cny21_22.jian_weapon", "HermitSwords", "rare", "Мечи Отшельника."),
    I( 84, "weapon", "tec_knives", "weapon_tec_knives", "Hack Knives", "weapon23.img_weapon_tec_knives", "Daggers", "rare", "Быстрые парные клинки."),
    I( 85, "weapon", "z6_knives", "weapon_z6_knives", "Meteorite Knives", "weapon10.img_weapon_z6_knives", "Knives", "rare", "Малый радиус, быстрые серии."),
    I( 86, "weapon", "wakidzashi", "weapon_wakidzashi", "Dual Wakizashis", "weapon_wakidzashi", "Wakidzashi", "rare", "Два коротких клинка."),
    I( 87, "weapon", "bg_glaive", "weapon_bg_glaive", "General's Glaive", "weapon_bg_glaive", "SilverGlaive", "rare", "Двойная глефа."),
    I( 88, "weapon", "bg_naginata", "weapon_bg_naginata", "Bisento", "weapon_bg_naginata", "Naginata", "rare", "Дальние удары."),
    I( 89, "weapon", "dadao_janissary", "weapon_dadao_janissary", "Ronin's Dadao", "weapon21.img_weapon_dadao_janissary", "TwoHanded", "rare", "Долгие мощные замахи."),
    I( 90, "weapon", "starter_pack_tonfa", "weapon_starter_pack_tonfa", "Rabid Tonfas", "weapon22.img_weapon_starter_pack_tonfa", "Tonfa", "rare", "Плотный ближний бой."),
    I( 91, "weapon", "super_leeches", "weapon_super_leeches", "Leeches", "weapon12.img_weapon_super_tonfa", "Tonfa", "rare", "Плотный ближний бой."),
    I( 92, "weapon", "super_dragon_teeth", "weapon_super_dragon_teeth", "Dragon Teeth", "weapon12.img_weapon_super_machete", "Machete", "rare", "Грубые удары."),
    I( 93, "weapon", "super_hammers", "weapon_super_hammers", "Imhotep Pounders", "weapon2.img_weapon_super_hammers", "BattleHammers", "rare", "Тяжёлые молоты."),
    I( 94, "weapon", "super_khopesh", "weapon_super_khopesh", "Pharaoh's Khopeshes", "weapon6.img_weapon_super_khopesh", "BigSwords", "rare", "Широкие взмахи."),
    I( 95, "weapon", "super_spear", "weapon_super_spear", "The Sting", "weapon3.img_weapon_super_spear", "Spear", "rare", "Колющие дальние выпады."),
    I( 96, "weapon", "super_staff", "weapon_super_staff", "Staff of Night", "weapon8.img_weapon_super_staff", "Staff", "rare", "Длинный шест."),
    I( 97, "weapon", "super_glaive", "weapon_super_glaive", "Sapphire Fang", "weapon5.img_weapon_super_glaive", "SilverGlaive", "rare", "Двойная глефа."),
    I( 98, "weapon", "super_sabers", "weapon_super_sabers", "Ornamental Sabers", "weapon23.img_weapon_super_sabers", "ChineseSabers", "rare", "Парные сабли."),
    I( 99, "weapon", "super_big_sword", "weapon_super_big_sword", "Devastator", "weapon4.img_weapon_super_dadao", "TwoHanded", "rare", "Долгие мощные замахи."),
    I(100, "weapon", "mini_event_knife", "weapon_mini_event_knife", "Insatiable Blades", "minievent22.img_weapon_knife_ritual", "Knives", "rare", "Малый радиус, быстрые серии."),
    I(101, "weapon", "mini_event_pernach", "weapon_mini_event_pernach", "Finger of God", "minievent22.img_weapon_mace_ritual", "Batons", "rare", "Простые тяжёлые дубинки."),
    I(102, "weapon", "mini_event_stuff", "weapon_mini_event_stuff", "Bane Spore", "minievent22.img_weapon_stuff_ritual", "Staff", "rare", "Длинный шест."),
    I(103, "weapon", "ny18_mace", "weapon_ny18_mace", "Caramel Boom", "weapon16.img_weapon_ny18_mace", "TwoHandedBlunt", "rare", "Тяжёлое и медленное."),
    I(104, "weapon", "xmas16_glaive", "weapon_xmas16_glaive", "Ringing Spruce Whirl", "raiditems4.img_weapon_xmas16_glaive", "Glaive", "rare", "Длинное древко."),
    I(105, "weapon", "summer21_sword", "weapon_summer21_sword", "Beach Punisher", "summerevent21.weapon_summer21_sword", "NinjaSword", "rare", "Лёгкий клинок."),
    I(106, "weapon", "summer21_trident", "weapon_summer21_trident", "Conqueror of the Seas", "summerevent21.weapon_trident", "Trident", "rare", "Колющие выпады."),
    I(107, "weapon", "val20_fans", "weapon_val20_fans", "Fans of Passion", "weapon24.img_weapon_val17_fans", "Fans", "rare", "Быстрые веера."),
    I(108, "weapon", "val20_sai", "weapon_val20_sai", "Vermeil Fangs", "weapon24.img_weapon_val17_sai", "Sai", "rare", "Очень быстрые."),
    I(109, "weapon", "val20_trident", "weapon_val20_trident", "Fatemaker", "weapon24.img_weapon_val17_trident", "Trident", "rare", "Колющие выпады."),
    I(110, "weapon", "electro_batons", "weapon_electro_batons", "Electric Batons", "weapon17.img_weapon_batons", "FireBatons", "rare", "Булавы со стихией."),
    I(111, "weapon", "composite_staff", "weapon_composite_staff", "Telescopic Staff", "weapon14.img_weapon_composite_staff", "CompositeStaff", "rare", "Раскладной шест."),
    I(112, "weapon", "composite_spear", "weapon_composite_spear", "Thruster", "weapon14.img_weapon_composite_spear", "CompositeSpear", "rare", "Раскладное копьё."),
    I(113, "weapon", "raidstarter_super_sabers", "weapon_raidstarter_super_sabers", "Lord of the Flame's Swords", "raidclanpack.img_weapon_starter_pack_raid_swords", "ChineseSabers", "rare", "Парные сабли."),
    I(114, "weapon", "sectional_scythe", "weapon_sectional_scythe", "Mowers", "weapon25.img_weapon_sectional_scythe", "DoubleScythe", "rare", "Парные косы."),
    I( 11, "weapon", "axes", "weapon_axes", "Axes", "weapon4.img_weapon_axes", "Axes", "epic", "Топоры, рубящие удары."),
    I( 32, "weapon", "glaivebow", "weapon_glaivebow", "Cobra's Tooth", "weapon15.img_weapon_glaivebow", "Glaivebow", "epic", "Глефа-лук."),
    I( 33, "weapon", "shocker_claws", "weapon_shocker_claws", "Shocker Claws", "weapon14.img_weapon_shocker_claws", "ShockerClaws", "epic", "Когти-шокеры."),
    I( 34, "weapon", "super_kusarigama", "weapon_super_kusarigama", "Blood Reaper", "weapon1.img_weapon_super_kusarigama", "Kusarigama", "epic", "Серп на цепи."),
    I( 35, "weapon", "fire_batons", "weapon_fire_batons", "Flame Clubs", "weapon15.img_weapon_fire_batons", "FireBatons", "epic", "Булавы со стихией."),
    I( 36, "weapon", "hermit_swords", "weapon_hermit_swords", "Hermit's Swords", "weapon24.img_weapon_hermit_swords", "HermitSwords", "epic", "Мечи Отшельника."),
    I( 37, "weapon", "composite_scythe", "weapon_composite_scythe", "Reaver", "weapon9.img_weapon_composite_scythe", "CompositeScythe", "epic", "Составная коса."),
    I(115, "weapon", "labrys_axes", "weapon_labrys_axes", "Labryses", "weapon6.img_weapon_labrys_axes", "Axes", "epic", "Топоры, рубящие удары."),
    I(116, "weapon", "mercenary_axes", "weapon_mercenary_axes", "Spiked Axes", "weapon_mercenary_axes", "Axes", "epic", "Топоры, рубящие удары."),
    I(117, "weapon", "super_axes", "weapon_super_axes", "Harrier Hooks", "weapon2.img_weapon_super_axes", "Axes", "epic", "Топоры, рубящие удары."),
    I(118, "weapon", "ny18_axes", "weapon_ny18_axes", "Surprise Waffles", "weapon16.img_weapon_ny18_axes", "Axes", "epic", "Топоры, рубящие удары."),
    I(119, "weapon", "kusarigama", "weapon_kusarigama", "Kusarigama", "weapon6.img_weapon_kusarigama", "Kusarigama", "epic", "Серп на цепи."),
    I(120, "weapon", "heavy_kusarigama", "weapon_heavy_kusarigama", "Heavy Kusarigama", "weapon21.img_weapon_heavy_kusarigama", "Kusarigama", "epic", "Серп на цепи."),
    I(121, "weapon", "sentinel_kusarigama", "weapon_sentinel_kusarigama", "Sentinel Kusarigama", "weapon_sentinel_kusarigama", "Kusarigama", "epic", "Серп на цепи."),
    I(122, "weapon", "cyber_dragon_kusarigama", "weapon_cyber_dragon_kusarigama", "Matter Splitter", "raidclanpack.weapon_cyber_dragon_kusarigama", "Kusarigama", "epic", "Серп на цепи."),
    I(123, "weapon", "kusarigama_claw_of_wisdom_26", "weapon_kusarigama_claw_of_wisdom_26", "Claw of Wisdom", "weeklyoffer42.clawofwisdom_weapon", "Kusarigama", "epic", "Серп на цепи."),
    I(124, "weapon", "kusarigama_silent_moon_25", "weapon_kusarigama_silent_moon_25", "Silent Moon", "weeklyoffer30.kusarigamasilentmoon25_weapon", "Kusarigama", "epic", "Серп на цепи."),
    I(125, "weapon", "kusarigama_striking_falkon_25", "weapon_kusarigama_striking_falkon_25", "Striking Falcon", "weeklyoffer12.swiftkusarigama", "Kusarigama", "epic", "Серп на цепи."),
    I(126, "weapon", "super_fans", "weapon_super_fans", "Emerald Cutters", "weapon13.img_weapon_super_fans", "Fans", "epic", "Быстрые веера."),
    I(127, "weapon", "widow_fans", "weapon_widow_fans", "Widow's Fans", "weapon17.img_weapon_boss_fans", "Fans", "epic", "Быстрые веера."),
    I(128, "weapon", "8march_24", "weapon_8march_24", "Weeper's Sorrow", "8march24.fans_march_8", "Fans", "epic", "Быстрые веера."),
    I(129, "weapon", "lynx_claws", "weapon_lynx_claws", "Lynx's Claws", "weapon18.img_weapon_boss_claws", "Claws", "epic", "Быстрые когти."),
    I(130, "weapon", "wasp_naginata", "weapon_wasp_naginata", "Wasp's Naginata", "weapon24.img_weapon_boss_naginata", "Naginata", "epic", "Дальние удары."),
    I(131, "weapon", "1_hw16_set", "weapon_1_hw16_set", "Dissector of Hopes", "weapon21.img_weapon_hw16_scythe", "Scythe", "epic", "Коса, огромный размах."),
    I(132, "weapon", "2_hw16_set", "weapon_2_hw16_set", "Pain and Panic", "weapon21.img_weapon_hw16_sickles", "Sickles", "epic", "Быстрые серпы."),
    I(133, "weapon", "1_hw19_set", "weapon_1_hw19_set", "Winged Darkness' Claws", "halloween19.img_weapon_hw19_scythe", "Scythe", "epic", "Коса, огромный размах."),
    I(134, "weapon", "2_hw19_set", "weapon_2_hw19_set", "Blades of Eternal Pain", "halloween19.img_weapon_hw19_sickles", "Sickles", "epic", "Быстрые серпы."),
    I(135, "weapon", "india_24", "weapon_india_24", "Soul's Lot", "indianitems24.weapon_india24_scythe", "Scythe", "epic", "Коса, огромный размах."),
    I(136, "weapon", "ind21_glaivebow", "weapon_ind21_glaivebow", "Demon Slayer", "indianitems21.img_weapon_glaivebow", "Glaivebow", "epic", "Глефа-лук."),
    I(137, "weapon", "ind21_keris", "weapon_ind21_keris", "Krises of an Intercessor", "indianitems21.img_weapon_keris", "Keris", "epic", "Колющие серии."),
    I(138, "weapon", "scythe_fall_24", "weapon_scythe_fall_24", "Hope Eater", "fallevent24.img_weapon_scythe_fall24_event", "Scythe", "epic", "Коса, огромный размах."),
    I(139, "weapon", "sickle_fall_24", "weapon_sickle_fall_24", "False Gods", "fallevent24.img_weapon_sickles_fall24_event", "Sickles", "epic", "Быстрые серпы."),
    I(140, "weapon", "daggers_hw_24", "weapon_daggers_hw_24", "Loa Twins", "hw24.img_weapon_daggers_hw24", "Daggers", "epic", "Быстрые парные клинки."),
    I(141, "weapon", "aztec_24", "weapon_aztec_24", "Judge's Cleaver", "aztec24.img_weapon_aztec_24", "TwoHanded", "epic", "Долгие мощные замахи."),
    I(142, "weapon", "forest_demon_25", "weapon_forest_demon_25", "Witch's Cantata", "forestdemon25.img_weapon_forest_demon25", "Staff", "epic", "Длинный шест."),
    I(143, "weapon", "cny2024", "weapon_cny2024", "Sunstroke", "cny24.weapon_cny24_staff", "Staff", "epic", "Длинный шест."),
    I(144, "weapon", "chny22_spear", "weapon_chny22_spear", "Tiger's Roar", "cny21_22.img_weapon_guandao", "Spear", "epic", "Колющие дальние выпады."),
    I(145, "weapon", "director_hunger", "weapon_director_hunger", "Architect's Sickles", "weapon8.img_weapon_sickles", "Sickles", "epic", "Быстрые серпы."),
    I(146, "weapon", "tec_glaive", "weapon_tec_glaive", "Fretsaw", "weapon23.img_weapon_tec_glaive", "SilverGlaive", "epic", "Двойная глефа."),
    I(147, "weapon", "knobsticks", "weapon_knobsticks", "Orbs of Pain", "weapon15.img_weapon_knobsticks", "Knobsticks", "epic", "Шары боли."),
    I(148, "weapon", "electro_hammers", "weapon_electro_hammers", "Thunder Hammers", "weapon15.img_weapon_electro_hammers", "ElectroHammers", "epic", "Молоты с разрядом."),
    I(149, "weapon", "wanderer_staff", "weapon_wanderer_staff", "Wanderer's Staff", "weapon24.img_weapon_wanderer_staff", "WandererStaff", "epic", "Посох с особыми ударами."),
    I(150, "weapon", "c4_z1_warlock_staff", "weapon_c4_z1_warlock_staff", "Shepherd's Staff", "hw21.img_weapon_warlock_staff", "WandererStaff", "epic", "Посох с особыми ударами."),
    I(151, "weapon", "c2_z2_monk_katar", "weapon_c2_z2_monk_katar", "Monk's Katars", "weapon19.img_weapon_c2_z2_monk_katar", "MonkKatars", "epic", "Катары монаха."),
    I(152, "weapon", "c2_z3_sentinel_spear", "weapon_c2_z3_sentinel_spear", "Sentinel's Hand", "weapon19.img_weapon_c2_z3_sentinel_spear", "Spear", "epic", "Колющие дальние выпады."),
    I(153, "weapon", "anniversary_10th", "weapon_anniversary_10th", "Vulture's Feather", "weapon19.img_weapon_anniversary_10th", "TwoHanded", "epic", "Долгие мощные замахи."),
    I(154, "weapon", "raid_fungus_set", "weapon_raid_fungus_set", "Guardian's Wrath", "fungusset.img_weapon_fungus24", "Batons", "epic", "Простые тяжёлые дубинки."),
    I(155, "weapon", "bp_s2_skanda", "weapon_bp_s2_skanda", "Rage of Indra", "indiaitems22.img_weapon_dull_mace", "TwoHandedBlunt", "epic", "Тяжёлое и медленное."),
    I(156, "weapon", "bp_s3_wind_maker", "weapon_bp_s3_wind_maker", "Wolf's Grin", "independenceday22.img_weapon_s3_wind_maker", "ChineseSabers", "epic", "Парные сабли."),
    I(157, "weapon", "bp_s4_scriptwriter", "weapon_bp_s4_scriptwriter", "Don't Cross the Director!", "halloween22.weapom_mouthpiece", "TwoHandedBlunt", "epic", "Тяжёлое и медленное."),
    I(158, "weapon", "bp_s5_time_shifter", "weapon_bp_s5_time_shifter", "Snowpiercer", "newyear2023.img_weapons_ny23_knives", "Keris", "epic", "Колющие серии."),
    I(159, "weapon", "sword_ny23_paid_offer", "weapon_sword_ny23_paid_offer", "Devotion", "raidclanpack.img_weapon_ny23_paid_offer", "OneHandedSword", "epic", "Лёгкий одноручный меч."),
    I(160, "weapon", "hunger", "weapon_hunger", "Hunger Sickles", "weapon25.img_weapon_sectional_scythe", "DoubleScythe", "epic", "Парные косы."),
    I(161, "weapon", "seers_staff_25", "weapon_seers_staff_25", "Seer's Staff", "weeklyoffer35.seersstaff25_weapon", "Staff", "epic", "Длинный шест."),
    I(162, "weapon", "nunchaku_danceofstatic_25", "weapon_nunchaku_danceofstatic_25", "Dance of Static", "weeklyoffer27.nunchakudanceofstatic25_weapon", "Nunchaku", "epic", "Быстрые капризные серии."),
    I(163, "weapon", "naginata_gift_25", "weapon_naginata_gift_25", "Curse of Teramori", "birthdaygift12.teramoricurse", "Naginata", "epic", "Дальние удары."),
    I( 31, "weapon", "butcher_knives", "weapon_butcher_knives", "Butcher's Knives", "weapon17.img_weapon_boss_hatchets", "ButcherKnives", "legendary", "Топорики Мясника."),
    I(  1, "weapon", "knuckles", "weapon_knuckles", "Knuckles", "weapon1.img_weapon_knuckles", "Knuckles", "legendary", "Кастеты, быстрейшие серии."),
    I( 40, "weapon", "power_fists", "weapon_power_fists", "Pneumo Fists", "weapon14.img_weapon_power_fists", "PowerFists", "legendary", "Пневмокулаки."),
    I( 38, "weapon", "super_composite_sword", "weapon_super_composite_sword", "Composite Sword", "weapon14.img_weapon_super_composite_sword", "CompositeSword", "legendary", "Раскладной меч."),
    I( 39, "weapon", "tonfa_guns", "weapon_tonfa_guns", "Blaster Tonfas", "weapon24.img_weapon_tonfa_guns", "TonfaGuns", "legendary", "Тонфы-бластеры."),
    I(164, "weapon", "stranger_knuckles", "weapon_stranger_knuckles", "Spiny Knuckles", "weapon21.img_weapon_im_knuckles", "Knuckles", "legendary", "Кастеты, быстрейшие серии."),
    I(165, "weapon", "super_knuckles", "weapon_super_knuckles", "Coral Prickles", "weapon6.img_weapon_super_knuckles", "Knuckles", "legendary", "Кастеты, быстрейшие серии."),
    I(166, "weapon", "knuckles_raid_summer_fest_25", "weapon_knuckles_raid_summer_fest_25", "Urban Predator", "summerfestequipment.img_weapon_urban_predator", "Knuckles", "legendary", "Кастеты, быстрейшие серии."),
    I(167, "weapon", "knuckles_sparks_of_prometheus_25", "weapon_knuckles_sparks_of_prometheus_25", "Sparks of Prometheus", "weeklyoffer38.sparksofprometheus25_weapon", "PowerFistsPrometheus", "legendary", "Кастеты с искрами."),
    I(168, "weapon", "iceknuckles", "ny21_weapon_iceknuckles", "Fruit Icicle", "newyear2021.weapon_icefruit_knuckles", "Knuckles", "legendary", "Кастеты, быстрейшие серии."),
    I(169, "weapon", "val18_panda", "weapon_val18_panda", "Panda Knuckles", "weapon16.img_weapon_val18_panda", "Katars", "legendary", "Быстрые катары."),
    I(170, "weapon", "ravana", "weapon_ravana", "Ravana's Fists", "weapon10.img_weapon_indian_katar", "Katars", "legendary", "Быстрые катары."),
    I(171, "weapon", "shogun_katana", "weapon_shogun_katana", "Shogun's Daishō", "weapon17.img_weapon_boss_daisho", "ShogunKatana", "legendary", "Катана и вакидзаси."),
    I(172, "weapon", "super_daisho", "weapon_super_daisho", "Daishō", "weapon23.img_weapon_super_katana_set", "ShogunKatana", "legendary", "Катана и вакидзаси."),
    I(173, "weapon", "shadow_daisho", "weapon_shadow_daisho", "Hero's Will", "weapon17.img_weapon_boss_daisho", "ShogunKatana", "legendary", "Катана и вакидзаси."),
    I(174, "weapon", "titan_giant_sword", "weapon_titan_giant_sword", "Titan's Desolator", "weapon17.img_weapon_boss_giant_sword", "TitanGiantSword", "legendary", "Меч Титана."),
    I(175, "weapon", "rifle", "weapon_rifle", "Plasma Rifle", "weapon15.img_weapon_rifle", "Rifle", "legendary", "Винтовка со штыком."),
    I(176, "weapon", "ny2024_musket", "weapon_ny2024_musket", "Fury of Austerlitz", "newyear2024.weapon_musket", "Musket", "legendary", "Мушкет со штыком."),
    I(177, "weapon", "c1_z4_neo_wanderer", "weapon_c1_z4_neo_wanderer", "Neutron Howl", "weapon19.img_weapon_c1_z4_sword", "OneHandedSword", "legendary", "Лёгкий одноручный меч."),
    I(178, "weapon", "raid_volcano_set", "weapon_raid_volcano_set", "Phoenix Song", "volcanoset.img_weapon_volcano24", "Katana", "legendary", "Быстрая катана."),
    I(179, "weapon", "raid_karcer_set", "weapon_raid_karcer_set", "Claws of Perversity", "karcerset.img_weapon_claws_karcer25", "Claws", "legendary", "Быстрые когти."),
    I(180, "weapon", "bp_s1_guardian", "weapon_bp_s1_guardian", "Beast's Fury", "newyear2022.img_weapon_claws_new_year_2021", "Claws", "legendary", "Быстрые когти."),
    I(181, "weapon", "futurist_25", "weapon_futurist_25", "Hadronic Decay", "weeklyoffer17.futurist25_weapon", "OneHandedSword", "legendary", "Лёгкий одноручный меч."),
    I(182, "weapon", "glaive_25", "weapon_glaive_25", "God Eater", "weeklyoffer22.glaive25_weapon", "Glaive", "legendary", "Длинное древко."),
    I(183, "weapon", "katana_flavor_of_demise_25", "weapon_katana_flavor_of_demise_25", "Flavour of Demise", "weeklyoffer41.flavorofdemise25_weapon", "Katana", "legendary", "Быстрая катана."),
    I(184, "weapon", "ritual_25", "weapon_ritual_25", "Ashes of Generations", "weeklyoffer25.ritualkatana25_weapon", "Katana", "legendary", "Быстрая катана."),
    I(185, "weapon", "new_year_25", "weapon_new_year_25", "Lost Desire", "newyear25.img_weapon_new_year_25", "OneHandedSword", "legendary", "Лёгкий одноручный меч."),
    I(186, "weapon", "sword_old_king_25", "weapon_sword_old_king_25", "Old King", "weeklyoffer40.oldking25_weapon", "OneHandedSword", "legendary", "Лёгкий одноручный меч."),
    I(187, "weapon", "sword_shadow_lord_25", "weapon_sword_shadow_lord_25", "Shadow Lord", "weeklyoffer39.shadowlord25_weapon", "CompositeSword", "legendary", "Раскладной меч."),
    I(188, "weapon", "sword_summer_fest_25", "weapon_sword_summer_fest_25", "Moon Oath", "summerfestequipment.img_weapon_moon_oath", "OneHandedSword", "legendary", "Лёгкий одноручный меч."),
    I(189, "weapon", "orders_oath_25", "weapon_orders_oath_25", "Order's Oath", "weeklyoffer32.ordersoath25_weapon", "Claws", "legendary", "Быстрые когти."),
    I(190, "ranged", "r_shurikens", "ranged_shurikens", "Shurikens", "ranged1.img_ranged_shurikens", "Shuriken", "common", "Быстрый бросок."),
    I(191, "ranged", "r_kunai", "ranged_kunai", "Kunai", "ranged1.img_ranged_kunai", "Kunai", "common", "Прямой бросок."),
    I(192, "ranged", "r_throwing_daggers", "ranged_throwing_daggers", "Throwing Daggers", "ranged1.img_ranged_throwing_daggers", "Kunai", "common", "Прямой бросок."),
    I(193, "ranged", "r_needle", "ranged_needle", "Needles", "ranged3.img_ranged_needle", "Needles", "common", "Веер игл."),
    I(194, "ranged", "r_throwing_spikes", "ranged_throwing_spikes", "Throwing Spikes", "ranged3.img_ranged_throwing_spikes", "Kunai", "common", "Прямой бросок."),
    I(195, "ranged", "r_hunting_kunai", "ranged_hunting_kunai", "Steel Darts", "ranged2.img_ranged_hunting_kunai", "Kunai", "common", "Прямой бросок."),
    I(196, "ranged", "r_heavy_shurikens", "ranged_heavy_shurikens", "Weighted Shurikens", "ranged3.img_ranged_heavy_shurikens", "Shuriken", "common", "Быстрый бросок."),
    I(197, "ranged", "r_xmas14_snowballs", "ranged_xmas14_snowballs", "Snowballs", "ranged11.img_ranged_xmas14_snowballs", "Shuriken", "common", "Быстрый бросок."),
    I(198, "ranged", "r_xmas15_snowballs", "ranged_xmas15_snowballs", "Snow Charges", "ranged12.img_ranged_xmas15_snowballs", "Shuriken", "common", "Быстрый бросок."),
    I(199, "ranged", "r_silver_shurikens", "ranged_silver_shurikens", "Silver Shurikens", "ranged2.img_ranged_silver_shurikens", "Shuriken", "uncommon", "Быстрый бросок."),
    I(200, "ranged", "r_weighed_kunai", "ranged_weighed_kunai", "Weighed Kunai", "ranged6.img_ranged_im_kunai", "Kunai", "uncommon", "Прямой бросок."),
    I(201, "ranged", "r_chakram", "ranged_chakram", "Chakram", "ranged3.img_ranged_chakram", "Chakram", "uncommon", "Летит далеко, рубит."),
    I(202, "ranged", "r_hunters_knives", "ranged_hunters_knives", "Hunter's Knives", "ranged2.img_ranged_hunters_knives", "Shuriken", "uncommon", "Быстрый бросок."),
    I(203, "ranged", "r_assassins_dagger", "ranged_assassins_dagger", "Assassin's Daggers", "ranged4.img_ranged_assassins_dagger", "Kunai", "uncommon", "Прямой бросок."),
    I(204, "ranged", "r_throwing_sickles", "ranged_throwing_sickles", "Throwing Sickles", "ranged6.img_ranged_im_hooks", "Chakram", "uncommon", "Летит далеко, рубит."),
    I(205, "ranged", "r_fish", "ranged_fish", "Piranhas", "ranged1.img_ranged_kunai", "Kunai", "uncommon", "Прямой бросок."),
    I(206, "ranged", "r_chny20_traditional", "ranged_chny20_traditional", "Burning Battle Citrus", "ny20_3.weapon_cny20_citrus", "Shuriken", "uncommon", "Быстрый бросок."),
    I(207, "ranged", "r_ny18_donut", "ranged_ny18_donut", "Juicy Donut", "ranged9.img_ranged_ny18_donut", "Chakram", "uncommon", "Летит далеко, рубит."),
    I(208, "ranged", "r_xmas16_cookie", "ranged_xmas16_cookie", "Gingerbread Surprises", "ranged12.img_ranged_xmas16_cookie", "Chakram", "uncommon", "Летит далеко, рубит."),
    I(209, "ranged", "r_snowrikens", "ny21_ranged_snowrikens", "Fluffy Snowflakes", "newyear2021.ranged_snowfall_shurikens", "Shuriken", "uncommon", "Быстрый бросок."),
    I(210, "ranged", "r_assassin_kunai", "ranged_assassin_kunai", "Assassin's Kunai", "ranged2.img_ranged_assassin_kunai", "Kunai", "rare", "Прямой бросок."),
    I(211, "ranged", "r_ghost_kunai", "ranged_ghost_kunai", "Ghostly Kunai", "ranged4.img_ranged_ghost_kunai", "Kunai", "rare", "Прямой бросок."),
    I(212, "ranged", "r_kunai_of_wind", "ranged_kunai_of_wind", "Kunai of the Wind", "ranged5.img_ranged_kunai_of_wind", "KunaiOfWind", "rare", "Кунаи ветра."),
    I(213, "ranged", "r_super_kunai", "ranged_super_kunai", "Lunar Knives", "ranged4.img_ranged_super_kunai", "Shuriken", "rare", "Быстрый бросок."),
    I(214, "ranged", "r_super_daggers", "ranged_super_daggers", "Crystalline Spikes", "ranged5.img_ranged_super_daggers", "Kunai", "rare", "Прямой бросок."),
    I(215, "ranged", "r_shuriken_of_darkness", "ranged_shuriken_of_darkness", "Shurikens of Night", "ranged4.img_ranged_shuriken_of_darkness", "Shuriken", "rare", "Быстрый бросок."),
    I(216, "ranged", "r_ancient_chakram", "ranged_ancient_chakram", "Ancient Chakram", "ranged4.img_ranged_ancient_chakram", "Chakram", "rare", "Летит далеко, рубит."),
    I(217, "ranged", "r_chakram_of_master", "ranged_chakram_of_master", "Keen Chakram", "ranged5.img_ranged_chakram_of_master", "Chakram", "rare", "Летит далеко, рубит."),
    I(218, "ranged", "r_dragon_wings", "ranged_dragon_wings", "Dragon Wings", "ranged5.img_ranged_dragons_wings", "Chakram", "rare", "Летит далеко, рубит."),
    I(219, "ranged", "r_hw15_skull", "ranged_hw15_skull", "Flame Skull", "ranged12.img_ranged_hw15_skull", "Skull", "rare", "Летящий череп."),
    I(220, "ranged", "r_hw17_needles", "ranged_hw17_needles", "Cursed Pins", "ranged9.img_ranged_hw17_needles", "Needles", "rare", "Веер игл."),
    I(221, "ranged", "r_thorns", "ranged_thorns", "Mortal Thorns", "ranged8.img_ranged_needles_w128", "Needles", "rare", "Веер игл."),
    I(222, "ranged", "r_lotos", "ranged_lotos", "Lotos of Pain", "ranged8.img_ranged_shuriken_w145", "Shuriken", "rare", "Быстрый бросок."),
    I(223, "ranged", "r_c2_z2_monk_shuriken", "ranged_c2_z2_monk_shuriken", "Monk's Shurikens", "ranged10.img_ranged_c2_z2_monk_shuriken", "Shuriken", "rare", "Быстрый бросок."),
    I(224, "ranged", "r_c2_z3_sentinel_shuriken", "ranged_c2_z3_sentinel_shuriken", "Sentinel's Blades", "ranged10.img_ranged_c2_z3_sentinel_shuriken", "Shuriken", "rare", "Быстрый бросок."),
    I(225, "ranged", "r_chny22_weighed_kunai", "ranged_chny22_weighed_kunai", "Steel Fang", "cny21_22.mdl_ranged_weighed_kunai", "Kunai", "rare", "Прямой бросок."),
    I(226, "ranged", "r_ind21_kunai", "ranged_ind21_kunai", "Blades of the Dawn", "indianitems21.img_ranged_kunai", "Shuriken", "rare", "Быстрый бросок."),
    I(227, "ranged", "r_summer21_ancient_chakram", "ranged_summer21_ancient_chakram", "Breakwaters", "summerevent21.ranged_ancient_chakram", "Chakram", "rare", "Летит далеко, рубит."),
    I(228, "ranged", "r_throwing_axe", "ranged_throwing_axe", "Throwing Axes", "ranged6.img_ranged_im_axes", "Kunai", "epic", "Прямой бросок."),
    I(229, "ranged", "r_war_axes", "ranged_war_axes", "War Axes", "ranged6.img_ranged_im_axes", "Needles", "epic", "Веер игл."),
    I(230, "ranged", "r_beast_axes", "ranged_beast_axes", "Beast Axes", "ranged5.img_ranged_beast_axes", "Shuriken", "epic", "Быстрый бросок."),
    I(231, "ranged", "r_super_axes", "ranged_super_axes", "Bat Wings", "ranged3.img_ranged_super_axes", "Chakram", "epic", "Летит далеко, рубит."),
    I(232, "ranged", "r_ae21_tomahawk", "ranged_ae21_tomahawk", "Chieftain's Tomahawk", "independenceday.ranged_ae21_tomahawk", "Chakram", "epic", "Летит далеко, рубит."),
    I(233, "ranged", "r_ny2024_axe", "ranged_ny2024_axe", "Hel's Kiss", "newyear2024.ranged_berserk_axes", "Chakram", "epic", "Летит далеко, рубит."),
    I(234, "ranged", "r_val20_axe", "ranged_val20_axe", "Broken Hearts", "ranged11.img_ranged_val17_axe", "Shuriken", "epic", "Быстрый бросок."),
    I(235, "ranged", "r_circular_saw", "ranged_circular_saw", "Circular Saws", "ranged11.img_ranged_circular_saw", "CircularSaw", "epic", "Летящие пилы."),
    I(236, "ranged", "r_super_shuriken", "ranged_super_shuriken", "Star Blade", "ranged2.img_ranged_super_shuriken", "Chakram", "epic", "Летит далеко, рубит."),
    I(237, "ranged", "r_super_boomerang", "ranged_super_boomerang", "Piercers", "ranged6.img_ranged_super_boomerang", "Chakram", "epic", "Летит далеко, рубит."),
    I(238, "ranged", "r_super_chakram_blades", "ranged_super_chakram_blades", "Harvester of Souls", "ranged1.img_ranged_super_chakram_blades", "Chakram", "epic", "Летит далеко, рубит."),
    I(239, "ranged", "r_super_blade", "ranged_super_blade", "Dissecting Blade", "ranged1.img_ranged_super_chakram_blades", "Chakram", "epic", "Летит далеко, рубит."),
    I(240, "ranged", "r_sun_chakram", "ranged_sun_chakram", "Zenith", "ranged8.img_ranged_chakram_w126", "Chakram", "epic", "Летит далеко, рубит."),
    I(241, "ranged", "r_ind21_chakram", "ranged_ind21_chakram", "Chakram of the Overlord", "ranged12.img_ranged_super_chakram_jewels", "Chakram", "epic", "Летит далеко, рубит."),
    I(242, "ranged", "r_super_mine", "ranged_super_mine", "Landmines", "ranged8.img_ranged_mine", "Mine", "epic", "Мина под ноги."),
    I(243, "ranged", "r_anniversary_10th", "ranged_anniversary_10th", "Harpy's Bite", "ranged10.img_ranged_anniversary_10th", "Shuriken", "epic", "Быстрый бросок."),
    I(244, "ranged", "r_aztec_24", "ranged_aztec_24", "Pain Bound", "aztec24.img_ranged_aztec_24", "Kunai", "epic", "Прямой бросок."),
    I(245, "ranged", "r_boat_festival_super_shuriken", "ranged_boat_festival_super_shuriken", "Whirlpool of Petals", "raidclanpack.img_ranged_water_shuriken", "Chakram", "epic", "Летит далеко, рубит."),
    I(246, "ranged", "r_bp_s1_guardian", "ranged_bp_s1_guardian", "Marten's Bite", "newyear2022.img_ranged_im_hooks_new_year_2021", "Chakram", "epic", "Летит далеко, рубит."),
    I(247, "ranged", "r_bp_s2_skanda", "ranged_bp_s2_skanda", "Sky Shard", "indiaitems22.img_ranged_sun_and_moon", "Chakram", "epic", "Летит далеко, рубит."),
    I(248, "ranged", "r_bp_s3_wind_maker", "ranged_bp_s3_wind_maker", "Tears of the Wind", "independenceday22.img_ranged_s3_wind_maker", "Chakram", "epic", "Летит далеко, рубит."),
    I(249, "ranged", "r_bp_s4_scriptwriter", "ranged_bp_s4_scriptwriter", "Film Damage", "halloween22.ranged_bobine", "Chakram", "epic", "Летит далеко, рубит."),
    I(250, "ranged", "r_bp_s5_time_shifter", "ranged_bp_s5_time_shifter", "Chronos's Razor", "newyear2023.img_ranged_ny23_gears", "Shuriken", "epic", "Быстрый бросок."),
    I(251, "ranged", "r_c1_z4_neo_wanderer", "ranged_c1_z4_neo_wanderer", "Photons", "ranged10.img_ranged_c1_z4_steel_axe", "Chakram", "epic", "Летит далеко, рубит."),
    I(252, "ranged", "r_c4_z1_warlock_shuriken", "ranged_c4_z1_warlock_shuriken", "Morning Star", "hw21.img_ranged_eye_shuriken", "Shuriken", "epic", "Быстрый бросок."),
    I(253, "ranged", "r_hw16_set", "ranged_hw16_set", "Demon's Wing", "ranged11.img_ranged_hw16_bat", "Chakram", "epic", "Летит далеко, рубит."),
    I(254, "ranged", "r_hw19_set", "ranged_hw19_set", "Harbinger of Madness", "halloween19.img_ranged_hw19_spider_raven_fire", "Chakram", "epic", "Летит далеко, рубит."),
    I(255, "ranged", "r_hw20_skull", "ranged_hw20_skull", "Grim Baron's Mark", "halloween20.ranged_hw20_skull", "Skull", "epic", "Летящий череп."),
    I(256, "ranged", "r_raid_fungus_set", "ranged_raid_fungus_set", "Spore Carriers", "fungusset.img_ranged_fungus24", "Chakram", "epic", "Летит далеко, рубит."),
    I(257, "ranged", "r_blaster", "ranged_blaster", "Incinerator", "ranged11.img_ranged_blaster", "Blaster", "legendary", "Выстрел из бластера."),
    I(258, "ranged", "r_blaster_roguesfortune_25", "ranged_blaster_roguesfortune_25", "Rogue's Fortune", "weeklyoffer26.blasterroguesfortune25_ranged", "BlasterRed", "legendary", "Выстрел из бластера."),
    I(259, "ranged", "r_futurist_25", "ranged_futurist_25", "Furious Maria", "weeklyoffer19.futurist25_ranged", "Chakram", "legendary", "Летит далеко, рубит."),
    I(260, "ranged", "r_karcer_hunger_set", "ranged_karcer_hunger_set", "Snake Reaper", "karcerset.img_ranged_chakram_karcer25", "Chakram", "legendary", "Летит далеко, рубит."),
    I(261, "ranged", "r_needles_nemesis_stinger_25", "ranged_needles_nemesis_stinger_25", "Sting of Nemesis", "weeklyoffer29.needlesnemesisstinger25_ranged", "Needles", "legendary", "Веер игл."),
    I(262, "ranged", "r_path_of_heresy_25", "ranged_path_of_heresy_25", "Path of Heresy", "weeklyoffer37.pathofheresy25_ranged", "Shuriken", "legendary", "Быстрый бросок."),
    I(263, "ranged", "r_raid_volcano_set", "ranged_raid_volcano_set", "Dragon's Tear", "volcanoset.img_ranged_volcano24", "Chakram", "legendary", "Летит далеко, рубит."),
    I(264, "ranged", "r_shades_25", "ranged_shades_25", "Sons of the Eclipse", "weeklyoffer21.sonsofeclipse25_ranged", "Chakram", "legendary", "Летит далеко, рубит."),
    I(265, "ranged", "r_winds_harmony_25", "ranged_winds_harmony_25", "Wind's Harmony", "weeklyoffer34.windsharmony25_ranged", "Kunai", "legendary", "Прямой бросок."),
    I(266, "ranged", "r_titans_harpoon", "ranged_titans_harpoon", "Titan's Harpoon", "ranged3.img_ranged_throwing_spikes", "TitansHarpoon", "legendary", "Гарпун Титана."),
    I(267, "magic",  "m_energy_ball", "magic_energy_ball", "Energy Ball", "magic1.img_magic_energy_ball", "EnergyBall", "common", "Копит заряд в бою."),
    I(268, "magic",  "m_fire_ball", "magic_fire_ball", "Fire Ball", "magic1.img_magic_fire_ball", "FireBall", "common", "Копит заряд в бою."),
    I(269, "magic",  "m_water_ball", "magic_water_ball", "Water Ball", "magic4.img_magic_water_ball", "WaterBall", "common", "Копит заряд в бою."),
    I(270, "magic",  "m_wave", "magic_wave", "Force Wave", "magic2.img_magic_wave", "MagicWave", "common", "Копит заряд в бою."),
    I(271, "magic",  "m_xmas16_iceball", "magic_xmas16_iceball", "Ice Ball", "raiditems4.img_magic_xmas16_iceball", "IceBall", "common", "Копит заряд в бою."),
    I(272, "magic",  "m_ny18_snowball", "magic_ny18_snowball", "Sugar Flash", "magic8.img_magic_ny18_snowball", "Snowball", "common", "Копит заряд в бою."),
    I(273, "magic",  "m_bomb", "magic_bomb", "Dark Blast", "magic2.img_magic_bomb", "MagicBomb", "uncommon", "Копит заряд в бою."),
    I(274, "magic",  "m_fire_splash", "magic_fire_splash", "Fire Splash", "magic2.img_magic_fire_splash", "FireSplash", "uncommon", "Копит заряд в бою."),
    I(275, "magic",  "m_fire_pillar", "magic_fire_pillar", "Fire Pillar", "magic3.img_magic_fire_pillar", "FirePillar", "uncommon", "Копит заряд в бою."),
    I(276, "magic",  "m_ice_ball", "magic_ice_ball", "Ice Shards", "magic6.img_magic_ice_ball", "IceBall", "uncommon", "Копит заряд в бою."),
    I(277, "magic",  "m_ice_pins", "magic_ice_pins", "Ice Pillar", "magic6.img_magic_ice_pins", "IcePins", "uncommon", "Копит заряд в бою."),
    I(278, "magic",  "m_lightning_arrow", "magic_lightning_arrow", "Lightning Arrow", "magic3.img_magic_lightning_arrow", "LightningArrow", "rare", "Копит заряд в бою."),
    I(279, "magic",  "m_death_ray", "magic_death_ray", "Force Ray", "magic3.img_magic_death_ray", "MagicDeathRay", "rare", "Копит заряд в бою."),
    I(280, "magic",  "m_mass_bomb", "magic_mass_bomb", "Dark Implosion", "magic2.img_magic_mass_bomb", "MassBomb", "rare", "Копит заряд в бою."),
    I(281, "magic",  "m_sawmill", "magic_sawmill", "Torturer's Rage", "magic7.img_magic_sawmill", "MagicSaw", "rare", "Копит заряд в бою."),
    I(282, "magic",  "m_hw17_voodoo", "magic_hw17_voodoo", "Dark Blood Magic", "magic8.img_magic_hw17_voodoo", "VodooMagic", "rare", "Копит заряд в бою."),
    I(283, "magic",  "m_c2_z2_monk_root_stun", "magic_c2_z2_monk_root_stun", "Monk's Amulet", "magic9.img_magic_c2_z2_monk_root_stun", "RootStun", "rare", "Копит заряд в бою."),
    I(284, "magic",  "m_chny22_waterball", "magic_chny22_waterball", "Tamer of the Elements", "cny21_22.img_magic_waterball", "TigerBall", "rare", "Копит заряд в бою."),
    I(285, "magic",  "m_snow_cloud", "ny21_magic_snow_cloud", "Prisoned Blizzard", "newyear2021.magic_snow_globe", "MagicSnowCloud", "rare", "Копит заряд в бою."),
    I(286, "magic",  "m_asteroid", "magic_asteroid", "Asteroid", "magic4.img_magic_asteroid", "MagicAsteroid", "epic", "Копит заряд в бою."),
    I(287, "magic",  "m_acid_cloud", "magic_acid_cloud", "Toxic Cloud", "magic6.img_magic_acid_cloud", "MagicAcidCloud", "epic", "Копит заряд в бою."),
    I(288, "magic",  "m_fire_aura", "magic_fire_aura", "Wrath of Flame", "magic7.img_magic_fire_aura", "MagicFireAura", "epic", "Копит заряд в бою."),
    I(289, "magic",  "m_8march_24", "magic_8march_24", "Shivering Earth", "8march24.magic_march_8", "FlowerRootStun", "epic", "Копит заряд в бою."),
    I(290, "magic",  "m_ae21_spirit_pillar", "magic_ae21_spirit_pillar", "Spirits' Wrath", "independenceday.magic_ae21_pillar", "SpiritPillar", "epic", "Копит заряд в бою."),
    I(291, "magic",  "m_anniversary_10th", "magic_anniversary_10th", "Inmate's Shackles", "magic9.img_magic_anniversary_10th", "GroundPunch", "epic", "Копит заряд в бою."),
    I(292, "magic",  "m_aztec_24", "magic_aztec_24", "Redemptive Gift", "aztec24.img_magic_aztec_24", "WaterWave", "epic", "Копит заряд в бою."),
    I(293, "magic",  "m_bp_s1_guardian", "magic_bp_s1_guardian", "Death Grip", "newyear2022.img_magic_root_new_year_22", "RootStun", "epic", "Копит заряд в бою."),
    I(294, "magic",  "m_bp_s2_skanda", "magic_bp_s2_skanda", "Kundalini", "indiaitems22.img_magic_gold_experience", "MagicWindWave", "epic", "Копит заряд в бою."),
    I(295, "magic",  "m_bp_s3_wind_maker", "magic_bp_s3_wind_maker", "Eye of the Storm", "independenceday22.img_magic_s3_wind_maker", "Windball", "epic", "Копит заряд в бою."),
    I(296, "magic",  "m_bp_s4_scriptwriter", "magic_bp_s4_scriptwriter", "Smoke and Mirrors", "halloween22.magic_mass_bomb", "FireSplash", "epic", "Копит заряд в бою."),
    I(297, "magic",  "m_bp_s5_time_shifter", "magic_bp_s5_time_shifter", "Continuum", "newyear2023.img_magic_ny23_hourglass", "IceBall", "epic", "Копит заряд в бою."),
    I(298, "magic",  "m_c1_z4_neo_wanderer", "magic_c1_z4_neo_wanderer", "Quantum Leap", "magic9.img_magic_c1_z4_power_kick", "MagicKick", "epic", "Копит заряд в бою."),
    I(299, "magic",  "m_c2_z3_sentinel_dragon", "magic_c2_z3_sentinel_dragon", "Sentinel's Spirit", "magic13.img_magic_dragon_spirit", "MagicDragon", "epic", "Копит заряд в бою."),
    I(300, "magic",  "m_c4_z1_warlock_dark_wave", "magic_c4_z1_warlock_dark_wave", "Sloe Thorn", "hw21.img_magic_dark_wave", "MagicDarkWave", "epic", "Копит заряд в бою."),
    I(301, "magic",  "m_cards_hw_24", "magic_cards_hw_24", "Major Arcana", "hw24.img_magic_cards_hw24", "Cards", "epic", "Копит заряд в бою."),
    I(302, "magic",  "m_cny2024", "magic_cny2024", "Star's Breath", "cny24.magic_fire_ball_cny24", "SunBall", "epic", "Копит заряд в бою."),
    I(303, "magic",  "m_energy_ball_pink_25", "magic_energy_ball_pink_25", "Thorn Dome", "weeklyoffer23.energyballpink25_magic", "PinkBall", "epic", "Копит заряд в бою."),
    I(304, "magic",  "m_forest_demon_25", "magic_forest_demon_25", "Requiem", "forestdemon25.img_magic_forest_demon25", "MagicThorns", "epic", "Копит заряд в бою."),
    I(305, "magic",  "m_india_24", "magic_india_24", "Highest Measure", "magic7.img_magic_sawmill", "MagicScythe", "epic", "Копит заряд в бою."),
    I(306, "magic",  "m_ny2024_amulet", "magic_ny2024_amulet", "Cold Fusion", "newyear2024.magic_cold_aura", "MagicColdAura", "epic", "Копит заряд в бою."),
    I(307, "magic",  "m_raid_fungus_set", "magic_raid_fungus_set", "Spores of Discord", "fungusset.img_magic_fungus24", "Mushroom", "epic", "Копит заряд в бою."),
    I(308, "magic",  "m_mind_throw", "magic_mind_throw", "Titan's Mind Throw", "magic13.img_magic_mind_throw", "MindThrow", "legendary", "Копит заряд в бою."),
    I(309, "magic",  "m_cyber_dragon_ray", "magic_cyber_dragon_ray", "Isotope Reactor", "raidclanpack.magic_cyber_dragon_ray", "MagicCyberDragonRay", "legendary", "Копит заряд в бою."),
    I(310, "magic",  "m_futurist_25", "magic_futurist_25", "Plasma Cutter", "weeklyoffer20.futurist25_magic", "FuturistChestRayMagic", "legendary", "Копит заряд в бою."),
    I(311, "magic",  "m_gazeofthevoid_25", "magic_gazeofthevoid_25", "Gaze of the Void", "weeklyoffer28.gazeofthevoid25_magic", "MagicHeliosRay", "legendary", "Копит заряд в бою."),
    I(312, "magic",  "m_karcer_hunger_set", "magic_karcer_hunger_set", "Mandibula", "karcerset.img_magic_hunger_claws_karcer25", "MagicHungerClaws", "legendary", "Копит заряд в бою."),
    I(313, "magic",  "m_bomb_seed_of_creation_25", "magic_bomb_seed_of_creation_25", "Seed of Creation", "weeklyoffer31.bombseedofcreation25_magic", "MassBombSeedOfCreation", "legendary", "Копит заряд в бою."),
    I(314, "magic",  "m_new_year_25", "magic_new_year_25", "Martyr's Sacrifice", "newyear25.img_magic_new_year_25", "MagicRevenantAura", "legendary", "Копит заряд в бою."),
    I(315, "magic",  "m_raid_volcano_set", "magic_raid_volcano_set", "Roaring Caldera", "volcanoset.img_magic_volcano24", "MagicVolcano", "legendary", "Копит заряд в бою."),
    I(316, "magic",  "m_song_of_the_tide_25", "magic_song_of_the_tide_25", "Song of the Tide", "weeklyoffer36.songofthetide25_magic", "WaterBallTide", "legendary", "Копит заряд в бою."),
}

-- The 12 weapons of v0.9.0 in their old order: old saves stored positions in this list.
WeaponCatalog.LEGACY_V2_KEYS = {
    "golden_katana", "butcher_knives", "naginata", "axes", "big_swords", "sharp_tonfa",
    "ae21_spear", "glaivebow", "shocker_claws", "super_sai", "super_kusarigama", "fire_batons",
}

function WeaponCatalog.rarity_meta(rarity_id)
    for i = 1, #WeaponCatalog.RARITIES do
        if WeaponCatalog.RARITIES[i].id == rarity_id then
            return WeaponCatalog.RARITIES[i], i
        end
    end
    return WeaponCatalog.RARITIES[1], 1
end

local by_key, by_base, by_code, by_category = {}, {}, {}, {}
for i = 1, #WeaponCatalog.CATEGORIES do
    by_category[WeaponCatalog.CATEGORIES[i].id] = {}
end
for i = 1, #WeaponCatalog.ITEMS do
    local it = WeaponCatalog.ITEMS[i]
    it.power = WeaponCatalog.rarity_meta(it.rarity).power
    it.base_damage = math.floor(100 * it.power + 0.5)
    by_key[it.key] = it
    by_base[it.base_item_id] = it
    by_code[it.code] = it
    local list = by_category[it.category]
    list[#list + 1] = it
    it.slot = #list
end

-- false when the player's game is too old to have this item. Its picture came with the item,
-- so a missing picture means a missing item (asking for a missing item would stop the mod).
function WeaponCatalog.is_available(sf2, tpl)
    if type(sf2.assets.exists) ~= "function" or not sf2.assets.exists(WeaponCatalog.ITEMS[1].sprite) then
        return true
    end
    return sf2.assets.exists(tpl.sprite) == true
end

function WeaponCatalog.get(key)
    return by_key[key]
end

function WeaponCatalog.by_code(code)
    return by_code[code]
end

-- All gear of one category, in the order of its stands.
function WeaponCatalog.of_category(category)
    return by_category[category] or by_category.weapon
end

function WeaponCatalog.category_meta(category)
    for i = 1, #WeaponCatalog.CATEGORIES do
        if WeaponCatalog.CATEGORIES[i].id == category then
            return WeaponCatalog.CATEGORIES[i], i
        end
    end
    return WeaponCatalog.CATEGORIES[1], 1
end

-- nil when the id is not in the Arsenal.
function WeaponCatalog.find_exact(base_item_id)
    return by_base[WeaponCatalog.normalize_id(base_item_id)]
end

function WeaponCatalog.find_by_base_id(base_item_id)
    return WeaponCatalog.find_exact(base_item_id) or WeaponCatalog.ITEMS[1]
end

-- Weapons only the player gets: the AI has no use for them.
local PLAYER_ONLY = { TitanGiantSword = true, Rifle = true, Musket = true }

-- Weapons of the given rarities, for the opponents.
function WeaponCatalog.of_rarities(rarity_ids)
    local wanted = {}
    for i = 1, #rarity_ids do
        wanted[rarity_ids[i]] = true
    end
    local out = {}
    for i = 1, #WeaponCatalog.ITEMS do
        local it = WeaponCatalog.ITEMS[i]
        if it.category == "weapon" and wanted[it.rarity] and not PLAYER_ONLY[it.subtype] then
            out[#out + 1] = it
        end
    end
    return out
end

require("lang").bind({ WeaponCatalog.ITEMS, WeaponCatalog.RARITIES, WeaponCatalog.CATEGORIES })

return WeaponCatalog
