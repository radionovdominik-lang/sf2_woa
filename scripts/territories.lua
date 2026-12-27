-- World-map territories. Each territory is one arena with its own music.
-- map_x / map_y are pixel positions on the 1280x720 world map art (fl_world, fl_map, fl_map_ink).
-- music / boss_music are built-in track file names (Core IDs -> Audio in the docs).

local Territories = {}

Territories.LIST = {
    { id = "night_bridge", name = "Ночной мост",      region = "Северный берег",    location = "core:locations/night_bridge", map_x = 236, map_y = 182,
      music = "fight5_ninja_in_the_night",  boss_music = "fight8_final_boss" },
    { id = "bamboo_grove", name = "Бамбуковая роща",  region = "Западные джунгли",  location = "core:locations/bamboo_grove", map_x = 318, map_y = 398,
      music = "fight4_forest_of_death",     boss_music = "fight7_fat_boss" },
    { id = "village",      name = "Деревня",          region = "Северный остров",   location = "core:locations/village",      map_x = 620, map_y = 104,
      music = "fight2_blade_dance",         boss_music = "fight15_shadow_lady" },
    { id = "shades_ruins", name = "Руины теней",      region = "Восточный предел",  location = "core:locations/shades_ruins", map_x = 808, map_y = 232,
      music = "fight24_ruins_village",      boss_music = "fight30_gates_of_shadows" },
    { id = "dock",         name = "Доки",             region = "Срединные острова", location = "core:locations/dock",         map_x = 566, map_y = 432,
      music = "fight14_ship_battle",        boss_music = "fight12_deadly_smoke" },
    { id = "fuji",         name = "Склоны Фудзи",     region = "Восточные горы",    location = "core:locations/fuji",         map_x = 902, map_y = 404,
      music = "fight18_fuji",               boss_music = "fight9_master_skills" },
    { id = "volcano",      name = "Вулкан",           region = "Южный архипелаг",   location = "core:locations/volcano",      map_x = 852, map_y = 598,
      music = "fight19_volcano",            boss_music = "fight37_titan_epic_fight" },
    { id = "sakura",       name = "Сад сакуры",       region = "Юго-западный мыс",  location = "core:locations/sakura",       map_x = 196, map_y = 588,
      music = "fight38_sakura_forest",      boss_music = "fight38_dark_ritual" },
}

function Territories.get(id)
    for i = 1, #Territories.LIST do
        if Territories.LIST[i].id == id then
            return Territories.LIST[i], i
        end
    end
    return nil, 0
end

-- visited_csv is "id,id,id" of territories already used in the current stage.
function Territories.parse_visited(csv)
    local set = {}
    if type(csv) == "string" then
        for token in csv:gmatch("[^,]+") do
            set[token] = true
        end
    end
    return set
end

function Territories.add_visited(csv, id)
    local set = Territories.parse_visited(csv)
    if set[id] then
        return csv or ""
    end
    if type(csv) ~= "string" or csv == "" then
        return id
    end
    return csv .. "," .. id
end

function Territories.count_visited(csv)
    local n = 0
    for _ in pairs(Territories.parse_visited(csv)) do
        n = n + 1
    end
    return n
end

require("lang").bind(Territories.LIST)

return Territories
