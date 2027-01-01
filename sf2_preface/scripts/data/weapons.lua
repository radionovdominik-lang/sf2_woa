-- Seven Preface carriers.  Model and icon IDs are real core asset IDs (v3.0 §3).
local weapons = {
    { idx = 1, slug = "blade",   key = "preface_blade",   category = "weapon", subtype = "Knives", base = 20,
      model = "core:gamedata/models/mdl_weapon_knives", icon = "core:ui/items/weapon1.img_weapon_knives" },
    { idx = 2, slug = "katana",  key = "preface_katana",  category = "weapon", subtype = "Katana", base = 24,
      model = "core:gamedata/models/mdl_weapon_katana", icon = "core:ui/items/weapon21.img_weapon_katana" },
    { idx = 3, slug = "staff",   key = "preface_staff",   category = "weapon", subtype = "Staff",  base = 22,
      model = "core:gamedata/models/mdl_weapon_staff",  icon = "core:ui/items/weapon2.img_weapon_staff" },
    { idx = 4, slug = "sabers",  key = "preface_sabers",  category = "weapon", subtype = "Swords", base = 26,
      model = "core:gamedata/models/mdl_weapon_swords", icon = "core:ui/items/weapon3.img_weapon_swords" },
    { idx = 5, slug = "claws",   key = "preface_claws",   category = "weapon", subtype = "Claws",  base = 25,
      model = "core:gamedata/models/mdl_weapon_claws",  icon = "core:ui/items/weapon18.img_weapon_claws" },
}

local ranged = {
    key = "preface_shuriken", category = "ranged", subtype = "Shuriken", base = 18,
    model = "core:gamedata/models/mdl_ranged_shurikens",
    icon = "core:ui/items/ranged1.img_ranged_shurikens",
}
local magic = {
    key = "preface_ink_bolt", category = "magic", subtype = "FireBall", base = 45,
    model = "core:gamedata/models/mdl_magic_fireball",
    icon = "core:ui/items/magic1.img_magic_fire_ball",
}

local by_idx = {}
for _, w in ipairs(weapons) do by_idx[w.idx] = w end

return {
    weapons = weapons, ranged = ranged, magic = magic, by_idx = by_idx,
    armor = "core:items/armor/armor_leather",
    helm = "core:items/helm/helm_light",
    skeleton = "Skeleton",
    carrier_health = "core:items/consumable/health",
}
