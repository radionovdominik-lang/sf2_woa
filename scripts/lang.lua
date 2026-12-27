-- The two languages of the mod. The scripts are written in Russian; lang_en.lua holds the English.
--   Lang.t(text)    the text in the language of the menu, for lines built while the game runs
--   Lang.bind(list) remembers every line inside a table of the mod, so that names and descriptions
--                   kept in tables change in place when the language does
-- The choice is made on the Settings screen. Until then the mod follows the language of the game.

local English = require("lang_en")

local Lang = {}

Lang.current = "ru"

local bound = {}
local seen = {}

function Lang.t(text)
    if Lang.current == "en" then
        return English[text] or text
    end
    return text
end

function Lang.english(text)
    return English[text] or text
end

function Lang.bind(list)
    if type(list) ~= "table" or seen[list] then
        return
    end
    seen[list] = true
    for key, value in pairs(list) do
        if type(value) == "string" then
            if English[value] ~= nil then
                bound[#bound + 1] = { list = list, key = key, ru = value, en = English[value] }
            end
        elseif type(value) == "table" then
            Lang.bind(value)
        end
    end
end

-- code: "ru" or "en". Returns true when the language has changed.
function Lang.set(code)
    if code ~= "en" then
        code = "ru"
    end
    if code == Lang.current then
        return false
    end
    Lang.current = code
    for i = 1, #bound do
        local b = bound[i]
        b.list[b.key] = b[code]
    end
    return true
end

-- A line of text that reads "ru" in the Russian game and "en" in every other one.
local probe = nil

function Lang.register(sf2)
    probe = sf2.text.register { id = "freelancer.language", language = "eng", value = "en" }
    sf2.text.register { id = "freelancer.language", language = "rus", value = "ru" }
end

function Lang.of_game(sf2)
    if probe ~= nil and type(sf2.text.read) == "function" and sf2.text.read(probe) == "en" then
        return "en"
    end
    return "ru"
end

return Lang
