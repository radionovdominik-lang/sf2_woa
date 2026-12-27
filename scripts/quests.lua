-- Guilded Quests (prestige objectives, pick 1 of 3) and ordinary money tasks.
-- Both are judged from the numbers the fight tracker in battles.lua collects.
-- Design doc: Guilded Quests pay voucher fragments; money tasks are about 30% easier
-- and pay money; results are shown in the report after the contract.

local tr = require("lang").t
local Quests = {}

-- Categories of Guilded Quests with their chance to appear (sum = 100).
Quests.CATEGORIES = {
    { id = "combat",  label = "БОЙ",       weight = 45 },
    { id = "finesse", label = "МАСТЕРСТВО", weight = 35 },
    { id = "timed",   label = "НА ВРЕМЯ",   weight = 20 },
}

-- Time tasks count the average time per target, and per round against a leader, so a longer
-- contract is not harder to finish in time.
local function parts_of(s)
    return math.max(1, tonumber(s.targets) or 1) * math.max(1, tonumber(s.rounds) or 1)
end

local function seconds_of(s)
    return (s.frames or 0) / 60 / parts_of(s)
end

Quests.PRESTIGE = {
    { id = "g_head", category = "combat", title = "ОХОТНИК ЗА ГОЛОВАМИ", fragments = 1,
      lines = { "Нанеси 6 ударов в голову.", "Заблокированные удары не считаются." },
      tag = "head", track = { kind = "min", key = "head_hits", need = 6 },
      check = function(s) return (s.head_hits or 0) >= 6 end },
    { id = "g_crit", category = "combat", title = "КРИТИЧЕСКИЙ ИСХОД", fragments = 1,
      lines = { "Нанеси 4 критических удара." },
      tag = "crit", track = { kind = "min", key = "crits", need = 4 },
      check = function(s) return (s.crits or 0) >= 4 end },
    { id = "g_combo", category = "combat", title = "НЕПРЕРЫВНАЯ СЕРИЯ", fragments = 1,
      lines = { "Собери серию из 7 ударов.", "Серия обрывается, если тянуть время." },
      tag = "combo", track = { kind = "min", key = "max_combo", need = 7 },
      check = function(s) return (s.max_combo or 0) >= 7 end },
    { id = "g_guard", category = "combat", title = "ЖЕЛЕЗНАЯ СТОЙКА", fragments = 1,
      lines = { "Заблокируй 7 ударов противника." },
      tag = "guard", track = { kind = "min", key = "blocks", need = 7 },
      check = function(s) return (s.blocks or 0) >= 7 end },
    { id = "g_fists", category = "combat", title = "ТОЛЬКО КУЛАКИ", fragments = 2,
      lines = { "Победи, не нанеся ни одного удара оружием.", "Оружие в Loadout всё равно рискует." },
      tag = "first", track = { kind = "fists" },
      check = function(s) return (s.weapon_hits or 0) == 0 and (s.hits_dealt or 0) > 0 end },
    { id = "g_flawless", category = "finesse", title = "БЕЗУПРЕЧНО", fragments = 2,
      lines = { "Пропусти не больше 2 ударов.", "Заблокированные удары не считаются." },
      tag = "clean", track = { kind = "max", key = "hits_taken", need = 2 },
      check = function(s) return (s.hits_taken or 0) <= 2 end },
    { id = "g_health", category = "finesse", title = "НЕТРОНУТЫЙ", fragments = 1,
      lines = { "Закончи бой со здоровьем 70% или выше.", "Считается здоровье на конец боя." },
      tag = "clean", track = { kind = "hp", need = 70 },
      check = function(s) return (s.hp_pct or 0) >= 70 end },
    { id = "g_dodge", category = "finesse", title = "ТЕНЬ", fragments = 1,
      lines = { "Уклонись от 5 атак.", "Атака должна пройти рядом и не задеть." },
      tag = "dodge", track = { kind = "min", key = "dodges", need = 5 },
      check = function(s) return (s.dodges or 0) >= 5 end },
    { id = "g_time45", category = "timed", title = "НА ВРЕМЯ: 45 СЕКУНД", fragments = 2,
      lines = { "Победи быстрее, чем за 45 секунд боя.", "Несколько целей: в среднем на цель." },
      tag = "speed", track = { kind = "time", need = 45 },
      check = function(s) return (s.frames or 0) > 0 and seconds_of(s) <= 45 end },
    { id = "g_time30", category = "timed", title = "МОЛНИЯ: 30 СЕКУНД", fragments = 3,
      lines = { "Победи быстрее, чем за 30 секунд боя.", "Несколько целей: в среднем на цель." },
      tag = "speed", track = { kind = "time", need = 30 },
      check = function(s) return (s.frames or 0) > 0 and seconds_of(s) <= 30 end },
    { id = "g_first", category = "timed", title = "ПЕРВАЯ КРОВЬ", fragments = 1,
      lines = { "Ударь первым.", "И победи быстрее 60 секунд на цель." },
      tag = "first", track = { kind = "first", time = 60 },
      check = function(s) return s.first_blood == true and (s.frames or 0) > 0 and seconds_of(s) <= 60 end },
}

-- Ordinary money tasks: about 30% easier than the Guilded Quest of the same kind.
-- tag: which books favour the task, and its small picture (fl_ico_<tag>).
-- track: how the task is followed while the fight runs (see Quests.live).
Quests.PAYOUT = {
    { id = "p_fast",   tag = "speed",  title = "Победи быстрее 65 секунд на цель",     money = 400,
      track = { kind = "time", need = 65 },
      check = function(s) return (s.frames or 0) > 0 and seconds_of(s) <= 65 end },
    { id = "p_first",  tag = "first",  title = "Ударь первым",                  money = 150,
      track = { kind = "first" },
      check = function(s) return s.first_blood == true end },
    { id = "p_head",   tag = "head",   title = "4 удара в голову",              money = 300,
      track = { kind = "min", key = "head_hits", need = 4 },
      check = function(s) return (s.head_hits or 0) >= 4 end },
    { id = "p_crit",   tag = "crit",   title = "3 критических удара",           money = 300,
      track = { kind = "min", key = "crits", need = 3 },
      check = function(s) return (s.crits or 0) >= 3 end },
    { id = "p_guard",  tag = "guard",  title = "Заблокируй 5 ударов",           money = 250,
      track = { kind = "min", key = "blocks", need = 5 },
      check = function(s) return (s.blocks or 0) >= 5 end },
    { id = "p_combo",  tag = "combo",  title = "Серия из 5 ударов",             money = 350,
      track = { kind = "min", key = "max_combo", need = 5 },
      check = function(s) return (s.max_combo or 0) >= 5 end },
    { id = "p_weapon", tag = "weapon", title = "8 ударов оружием",              money = 250,
      track = { kind = "min", key = "weapon_hits", need = 8 },
      check = function(s) return (s.weapon_hits or 0) >= 8 end },
    { id = "p_clean",  tag = "clean",  title = "Пропусти не больше 4 ударов",   money = 500,
      track = { kind = "max", key = "hits_taken", need = 4 },
      check = function(s) return (s.hits_taken or 0) <= 4 end },
    { id = "p_health", tag = "clean",  title = "Закончи со здоровьем от 50%",   money = 400,
      track = { kind = "hp", need = 50 },
      check = function(s) return (s.hp_pct or 0) >= 50 end },
    { id = "p_dodge",  tag = "dodge",  title = "Уклонись от 3 атак",            money = 300,
      track = { kind = "min", key = "dodges", need = 3 },
      check = function(s) return (s.dodges or 0) >= 3 end },
}

local function step(seed)
    return (seed * 1103515245 + 12345) % 2147483648
end

local function roll(seed, max_val)
    local s = step(seed)
    if max_val <= 1 then
        return 1, s
    end
    return (math.floor(s / 65536) % max_val) + 1, s
end

function Quests.get_prestige(id)
    for i = 1, #Quests.PRESTIGE do
        if Quests.PRESTIGE[i].id == id then
            return Quests.PRESTIGE[i]
        end
    end
    return nil
end

function Quests.get_payout(id)
    for i = 1, #Quests.PAYOUT do
        if Quests.PAYOUT[i].id == id then
            return Quests.PAYOUT[i]
        end
    end
    return nil
end

function Quests.category_meta(cat_id)
    for i = 1, #Quests.CATEGORIES do
        if Quests.CATEGORIES[i].id == cat_id then
            return Quests.CATEGORIES[i]
        end
    end
    return Quests.CATEGORIES[1]
end

local function contract_seed(state, territory_index)
    return (state.stage_index or 1) * 7717
        + (state.syndicate_index or 1) * 331
        + (state.boss_pending and 97 or 0)
        + (state.final_boss_index or 0) * 61
        + (territory_index or 0) * 1009
        + 5381
end

-- Three Guilded Quest offers for the current contract. The category of every
-- offer is rolled by weight, then a quest of that category not offered yet is taken.
-- A lost fight changes the offer (fights_lost is part of the seed).
function Quests.offer_prestige(state)
    local seed = contract_seed(state, 0) + (state.fights_lost or 0) * 13
    local taken = {}
    local out = {}
    local guard = 0
    while #out < 3 and guard < 200 do
        guard = guard + 1
        local w
        w, seed = roll(seed, 100)
        local acc = 0
        local cat = Quests.CATEGORIES[1].id
        for i = 1, #Quests.CATEGORIES do
            acc = acc + Quests.CATEGORIES[i].weight
            if w <= acc then
                cat = Quests.CATEGORIES[i].id
                break
            end
        end
        local pool = {}
        for i = 1, #Quests.PRESTIGE do
            local q = Quests.PRESTIGE[i]
            if q.category == cat and not taken[q.id] then
                table.insert(pool, q)
            end
        end
        if #pool > 0 then
            local idx
            idx, seed = roll(seed, #pool)
            taken[pool[idx].id] = true
            table.insert(out, pool[idx])
        end
    end
    return out
end

-- Three money tasks for a contract on one territory: two that suit the chosen
-- starting pack, one from the rest. Different territories give different tasks.
function Quests.payout_for(state, pack, territory_index)
    local seed = contract_seed(state, territory_index or 0)
    local tags = {}
    if type(pack) == "table" and type(pack.task_tags) == "table" then
        for i = 1, #pack.task_tags do
            tags[pack.task_tags[i]] = true
        end
    end
    local favoured, rest = {}, {}
    for i = 1, #Quests.PAYOUT do
        local q = Quests.PAYOUT[i]
        if tags[q.tag] then
            table.insert(favoured, q)
        else
            table.insert(rest, q)
        end
    end
    local out = {}
    local function take(pool)
        if #pool == 0 then
            return false
        end
        local idx
        idx, seed = roll(seed, #pool)
        table.insert(out, table.remove(pool, idx))
        return true
    end
    for _ = 1, 2 do
        if not take(favoured) then
            take(rest)
        end
    end
    take(rest)
    return out
end

-- The same number for the same contract: used for everything that must not change
-- when a screen is opened again (tasks, targets, the boss variant).
function Quests.contract_seed(state, territory_index)
    return contract_seed(state, territory_index)
end

function Quests.is_done(def, stats)
    if type(def) ~= "table" or type(def.check) ~= "function" then
        return false
    end
    if type(stats) ~= "table" or stats.valid ~= true then
        return false
    end
    return def.check(stats) == true
end

-- How a task stands while the fight still runs, for the list in the corner of the fight.
-- Returns a state and a short progress text:
--   "open"   counting up, not there yet          "done"   reached, cannot be lost any more
--   "hold"   fine so far, must be kept to the end "risk"   not fine now, can still be mended
--   "failed" cannot be done in this fight any more
function Quests.live(def, s)
    local t = type(def) == "table" and def.track or nil
    if type(t) ~= "table" or type(s) ~= "table" or s.valid ~= true then
        return "open", ""
    end
    local parts = parts_of(s)
    local seconds = math.floor((s.frames or 0) / 60)

    if t.kind == "min" then
        local v = tonumber(s[t.key]) or 0
        if v >= t.need then
            return "done", tostring(t.need) .. "/" .. tostring(t.need)
        end
        return "open", tostring(v) .. "/" .. tostring(t.need)
    elseif t.kind == "max" then
        local v = tonumber(s[t.key]) or 0
        if v > t.need then
            return "failed", tostring(v) .. "/" .. tostring(t.need)
        end
        return "hold", tostring(v) .. "/" .. tostring(t.need)
    elseif t.kind == "time" then
        local limit = t.need * parts
        if seconds > limit then
            return "failed", ""
        end
        return "hold", tostring(limit - seconds) .. tr(" с")
    elseif t.kind == "hp" then
        local hp = tonumber(s.hp_pct) or 100
        return (hp >= t.need) and "hold" or "risk", tostring(hp) .. "%"
    elseif t.kind == "first" then
        if s.first_blood ~= true then
            return (s.any_hit == true) and "failed" or "open", ""
        end
        if type(t.time) == "number" then
            local limit = t.time * parts
            if seconds > limit then
                return "failed", ""
            end
            return "hold", tostring(limit - seconds) .. tr(" с")
        end
        return "done", ""
    elseif t.kind == "fists" then
        if (tonumber(s.weapon_hits) or 0) > 0 then
            return "failed", ""
        end
        return "hold", ""
    end
    return "open", ""
end

require("lang").bind({ Quests.CATEGORIES, Quests.PRESTIGE, Quests.PAYOUT })

return Quests
