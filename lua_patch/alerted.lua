-- Project Eclipse 1.2.5 (Luau 0.749) — Alerted Territory & Combat Nerfs
-- БЕЗ pcall (ограничение песочницы Project Eclipse).
-- Опирается на официальный API: sf2.perks.register, fighter.health, sf2.story.on.

local Alerted = {}

-- Все шансы вражеских/боссовых зачарований режутся минимум вдвое
Alerted.ENEMY_ENCHANT_MULT = 0.5
-- Нерф редких/эпических ваучеров игрока
Alerted.RARE_EPIC_CHANCE = 0.10
Alerted.LIFESTEAL_HEAL_PCT = 0.15

-- Баффы встревоженных локаций
Alerted.SYNDICATE_HEAL_THRESHOLD = 0.50
Alerted.SYNDICATE_HEAL_AMOUNT = 0.20 -- +20% HP разово

Alerted.BOSS_SUPERARMOR_STACKS = 3
Alerted.BOSS_REGEN_THRESHOLD = 0.30
Alerted.BOSS_REGEN_AMOUNT = 0.01 -- +1% HP
Alerted.BOSS_REGEN_INTERVAL_SEC = 3.0

-- Проверить, встревожена ли локация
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

-- Встревожить случайную открытую локацию после поражения от синдикатов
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

-- Снять тревогу при победе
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

-- Полный сброс забега при поражении на встревоженной территории (арсенал, валюты, уровни, токены сохраняются)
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

-- Регистрация перков для движка Project Eclipse (вызывать один раз при инициализации в main.lua)
function Alerted.register_perks()
    if not sf2 or not sf2.perks or not sf2.perks.register then
        return
    end

    -- Синдикат: разовое восстановление 20% HP при падении до 50% HP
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

    -- Босс: 3 стака суперброни на старте раунда + 1% HP каждые 3 сек при HP <= 30%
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
