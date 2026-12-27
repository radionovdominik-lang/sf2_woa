-- The contract fights, isolated from the story.
--   * one syndicate fight and one leader fight per world-map territory, each with its own music;
--   * the targets of a contract (1 to 4 agents, or one leader) are put into the fight just before
--     it starts; agents are fought one after another, a leader in several rounds;
--   * the player's weapon, ranged weapon and magic come from the Loadout, the enchantment from
--     the voucher used on the weapon;
--   * a fight tracker counts what the tasks need, makes weapon rarity real and carries the
--     player's health from one fight into the next.

local WeaponCatalog = require("weapon_catalog")
local Territories = require("territories")
local Vouchers = require("vouchers")
local Enemies = require("enemies")

local Battles = {}

-- What Shadow wears in every contract fight. "" leaves him as the game dresses him.
Battles.DEFAULT_ARMOR_ID = "core:items/armor/armor_bp_s4_scriptwriter"   -- Fourth Wall

local HIDDEN_PAGE = "core:zones/zone_1"
local MIN_START_HP_PCT = 10
local TEMPLATE = "core:warrior-templates/default"
local BOSS_ROUNDS = 3
local ROUND_TIME = 180
-- The share of the player's damage that gets through.
local PASS = { agent = 0.5, boss = 0.4 }

local registry = {
    fights_by_territory = {},
    boss_fights_by_territory = {},
    equip_rule_handles = {},
    player_fighters = {},
    tracker_rule_handle = nil,
    armor_rule_handle = nil,
}

local context_provider = nil
-- Told how the fight goes: fn(kind, stats, value). The kinds:
--   "begin"  the fight is ready         "round"  a round begins      "live"   its first frame runs
--   "health" somebody's health changed  "tick"   three times a second
--   "music"  value 0 to 1: how far the music of the fight has come in
--   "round_end", "end"
-- The stats table is the tracker's own: read it, do not change it.
local fight_listener = nil

-- What the running fight needs to know about the Loadout, set in on_prepare.
-- mult: how much harder every kind of attack hits, from the rarity of what is carried.
local fight_ctx = { weapon_id = WeaponCatalog.UNARMED_ID, mult = {}, hp_pct = 100, enchant_id = "", targets = 1, is_boss = false }

-- Numbers collected during the fight; read by main.lua when the fight ends.
local stats = { valid = false }

local function new_stats()
    return {
        valid = false,
        frames = 0,
        hits_dealt = 0,
        hits_taken = 0,
        head_hits = 0,
        crits = 0,
        blocks = 0,
        weapon_hits = 0,
        unarmed_hits = 0,
        max_combo = 0,
        dodges = 0,
        hp_pct = 100,
        hp = 1,          -- the health of the player and of the opponent, 0 to 1
        op_hp = 1,
        rounds = 0,      -- rounds of a leader fight begun so far
        targets = 1,
        first_blood = false,
        any_hit = false,
        result = "",
    }
end

function Battles.set_context_provider(fn)
    context_provider = fn
end

function Battles.set_fight_listener(fn)
    fight_listener = fn
end

local function tell(kind, value)
    if type(fight_listener) == "function" then
        fight_listener(kind, stats, value)
    end
end

-- A copy of the numbers of the last fight (valid = false if the tracker never ran).
function Battles.get_stats()
    local out = {}
    for k, v in pairs(stats) do
        out[k] = v
    end
    return out
end

function Battles.reset_stats()
    stats = new_stats()
end

-- Full health of both sides, in the game's units.
local full = { me = 1, op = 1 }

local function percent(share)
    if share <= 0 then
        return 0
    end
    return math.max(1, math.min(100, math.floor(share * 100 + 0.5)))
end

local function note_health(me, op)
    local changed = false
    if me ~= nil and me ~= stats.hp then
        stats.hp, stats.hp_pct, changed = me, percent(me), true
    end
    if op ~= nil and op ~= stats.op_hp then
        stats.op_hp, changed = op, true
    end
    if changed then
        tell("health")
    end
end

local function share_of(fighter_view, side)
    if type(fighter_view) ~= "table" or type(fighter_view.health) ~= "number"
        or type(fighter_view.max_health) ~= "number" or fighter_view.max_health <= 0 then
        return nil
    end
    full[side] = fighter_view.max_health
    return math.max(0, math.min(1, fighter_view.health / fighter_view.max_health))
end

-- The game fills the health up when a round begins, and may do it after our callbacks. So the
-- health the player really has is put back during the first frames of every round.
local HOLD_FRAMES = 45
local hold, cap = 0, 1
local round_live = false
local music_in = 1

local function read_health(fighter)
    local view = fighter:snapshot()
    if type(view) ~= "table" then
        return
    end
    local me = share_of(view.self, "me")
    if me ~= nil and hold > 0 and me > cap + 0.004 then
        fighter:change_health((cap - me) * full.me)
        me = cap
    end
    note_health(me, share_of(view.opponent, "op"))
    if type(view.self) == "table" and type(view.self.near_misses) == "number" then
        stats.dodges = view.self.near_misses
    end
end

-- The tracker runs on the player (rule target = "player"), so `fighter` is the player.
local tracker = {
    on_fight_begin = function(_, _, _)
        stats = new_stats()
        stats.valid = true
        stats.targets = fight_ctx.targets or 1
        local hp = tonumber(fight_ctx.hp_pct) or 100
        hp = math.max(MIN_START_HP_PCT, math.min(100, hp))
        stats.hp_pct, stats.hp = hp, hp / 100
        cap, hold = stats.hp, HOLD_FRAMES
        full.me, full.op = 1, 1
        round_live, music_in = false, 0
        tell("begin")
    end,

    on_round_begin = function(_, _, _)
        if fight_ctx.is_boss then
            -- every round against a leader starts with the health the player came with
            stats.rounds = stats.rounds + 1
            cap = math.max(MIN_START_HP_PCT, tonumber(fight_ctx.hp_pct) or 100) / 100
        else
            cap = math.max(MIN_START_HP_PCT / 100, stats.hp)
        end
        hold = HOLD_FRAMES
        round_live = false
        tell("round")
    end,

    on_round_end = function(_, _, _)
        tell("round_end")
    end,

    on_tick = function(_, fighter, event)
        local delta = (type(event) == "table" and type(event.delta_frames) == "number") and event.delta_frames or 1
        local before = stats.frames
        stats.frames = before + delta
        if music_in < 1 then
            music_in = math.min(1, music_in + delta / 45)
            tell("music", music_in)
        end
        if hold > 0 then
            if not round_live or hold % 5 < delta then
                read_health(fighter)
            end
            hold = hold - delta
        elseif math.floor(before / 10) ~= math.floor(stats.frames / 10) then
            read_health(fighter)
        end
        if not round_live then
            round_live = true
            tell("live")
        end
        if math.floor(before / 20) ~= math.floor(stats.frames / 20) then
            tell("tick")
        end
    end,

    -- The bars follow every hit at once; the frames in between only catch the slow changes.
    on_damage_received = function(_, _, event)
        if type(event) == "table" and type(event.health_after) == "number" then
            note_health(math.max(0, math.min(1, event.health_after / full.me)), nil)
        end
    end,

    on_damage_dealt = function(_, _, event)
        if type(event) == "table" and type(event.health_after) == "number" then
            note_health(nil, math.max(0, math.min(1, event.health_after / full.op)))
        end
    end,

    on_damage_dealing = function(_, fighter, _)
        fighter:scale_outgoing_damage(fight_ctx.is_boss and PASS.boss or PASS.agent)
    end,

    on_hit_post_crit = function(_, _, event)
        if type(event) ~= "table" then
            return
        end
        if event.target == "opponent" then
            if not event.blocked then
                stats.hits_dealt = stats.hits_dealt + 1
                if not stats.any_hit then
                    stats.any_hit = true
                    stats.first_blood = true
                end
                if event.head then stats.head_hits = stats.head_hits + 1 end
                if event.critical then stats.crits = stats.crits + 1 end
                if event.weapon then stats.weapon_hits = stats.weapon_hits + 1 end
                if event.unarmed then stats.unarmed_hits = stats.unarmed_hits + 1 end
            end
        elseif event.target == "self" then
            if event.blocked then
                stats.blocks = stats.blocks + 1
            else
                stats.hits_taken = stats.hits_taken + 1
                stats.any_hit = true
            end
        end
    end,

    -- Rarity: rarer gear really hits harder.
    on_post_hit = function(_, fighter, event)
        if type(event) ~= "table" or event.target ~= "opponent" then
            return
        end
        local mult = (event.weapon and fight_ctx.mult.weapon)
            or (event.ranged and fight_ctx.mult.ranged)
            or (event.magic and fight_ctx.mult.magic)
        if type(mult) == "number" and mult > 0 and mult ~= 1 then
            fighter:scale_outgoing_damage(mult)
        end
    end,

    on_combo_changed = function(_, _, event)
        if type(event) ~= "table" then
            return
        end
        local best = math.max(tonumber(event.combo) or 0, tonumber(event.last_combo) or 0)
        if best > stats.max_combo then
            stats.max_combo = best
        end
    end,

    on_fight_end = function(_, _, event)
        if type(event) == "table" and type(event.player_result) == "string" then
            stats.result = event.player_result
        end
        tell("end")
    end,
}

function Battles.register_all(sf2)
    local title_txt = sf2.text.register { id = "freelancer.battle.title", language = "eng", value = "Freelancer Contract" }
    local alias_txt = sf2.text.register { id = "freelancer.battle.alias", language = "eng", value = "FREELANCER CONTRACT" }
    local desc_txt  = sf2.text.register { id = "freelancer.battle.desc",  language = "eng", value = "Isolated Syndicate Contract" }
    local boss_title_txt = sf2.text.register { id = "freelancer.battle.boss.title", language = "eng", value = "Freelancer Showdown" }
    local boss_alias_txt = sf2.text.register { id = "freelancer.battle.boss.alias", language = "eng", value = "FREELANCER SHOWDOWN" }
    local boss_desc_txt  = sf2.text.register { id = "freelancer.battle.boss.desc",  language = "eng", value = "Isolated Syndicate Leader" }

    -- Dedicated isolated player fighter templates, so the equip_item rules override cleanly
    -- without touching the vanilla shop profile. One plain template and one per weapon
    -- enchantment: the enchantment is the game's own perk on that template.
    local player_fighter = sf2.fighters.register {
        id = "freelancer_player_shadow",
        fighter = TEMPLATE,
        level = 1,
        tactic = "Standard",
        skeleton = "Skeleton",
    }
    registry.player_fighters[""] = player_fighter
    for i = 1, #Vouchers.ENCHANT_LIST do
        local ench = Vouchers.ENCHANT_LIST[i]
        registry.player_fighters[ench.id] = sf2.fighters.register {
            id = "freelancer_player_" .. ench.id,
            fighter = TEMPLATE,
            level = 1,
            tactic = "Standard",
            skeleton = "Skeleton",
            perks = {
                { perk = sf2.perks.get(ench.perk), chance = ench.chance, aspect = Vouchers.PERK_ASPECT },
            },
        }
    end

    -- Fallback opponent, used only if a contract has no targets for some reason.
    local opp_fighter = sf2.fighters.register {
        id = "freelancer_syndicate_agent",
        fighter = TEMPLATE,
        level = 1,
        tactic = "Standard",
        skeleton = "Skeleton",
    }

    -- The pool of agents and leaders with their portraits and loadouts.
    Enemies.register(sf2)

    -- 1. Hidden vault battles carrying the tracker rule, the armour and one equip_item rule per
    --    piece of the Arsenal. The game takes at most 64 rules in a fight (its wiki says 100, the
    --    1.2.5 build refuses more than 64), so the rules are spread over several vault battles.
    local RULES_PER_FIGHT = 40
    local vault_defs = {}         -- every rule, in order
    local on_ready = {}           -- what to do with the handle of the rule of the same position
    local function add_rule(def, keep)
        vault_defs[#vault_defs + 1] = def
        on_ready[#on_ready + 1] = keep
    end
    add_rule({ id = "fl_tracker", kind = "behavior", behavior = tracker, target = "player" }, function(rh)
        registry.tracker_rule_handle = rh
    end)
    if type(Battles.DEFAULT_ARMOR_ID) == "string" and Battles.DEFAULT_ARMOR_ID ~= "" then
        add_rule({ id = "fl_eq_armor", kind = "equip_item", item = sf2.items.get(Battles.DEFAULT_ARMOR_ID), target = "player" }, function(rh)
            registry.armor_rule_handle = rh
        end)
    end
        local function add_equip(rule_id, base_id)
        add_rule({ id = rule_id, kind = "equip_item", item = sf2.items.get(base_id), target = "player" }, function(rh)
            registry.equip_rule_handles[base_id] = rh
        end)
    end
    add_equip("fl_eq_fists", WeaponCatalog.UNARMED_ID)
    for i = 1, #WeaponCatalog.ITEMS do
        local entry = WeaponCatalog.ITEMS[i]
        if WeaponCatalog.is_available(sf2, entry) then
            add_equip("fl_eq_" .. entry.key, entry.base_item_id)
        end
    end

    local vault_count = 0
    for first = 1, #vault_defs, RULES_PER_FIGHT do
        local rules = {}
        for i = first, math.min(first + RULES_PER_FIGHT - 1, #vault_defs) do
            rules[#rules + 1] = vault_defs[i]
        end
        vault_count = vault_count + 1
        local vault_battle = sf2.battles.register {
            id = "freelancer_equip_vault" .. ((vault_count == 1) and "" or ("_" .. tostring(vault_count))),
            page = HIDDEN_PAGE,
            type = "hidden",
            x = -900,
            y = -900,
            title = title_txt,
            location = Territories.LIST[1].location,
            fights = {
                {
                    name = "vault",
                    rounds = 1,
                    opponents = { { fighter = opp_fighter, level = 1 } },
                    rules = rules,
                },
            },
        }
        local fight = vault_battle and vault_battle.fights and vault_battle.fights[1]
        local ready = fight and fight.rules or {}
        for i = 1, #rules do
            if ready[i] then
                on_ready[first + i - 1](ready[i])
            end
        end
    end
    -- 2. Prepare hook attached strictly to Freelancer isolated modes.
    local function prepare(is_boss)
        local ctx = nil
        if type(context_provider) == "function" then
            ctx = context_provider()
        end
        local requested_id = WeaponCatalog.UNARMED_ID
        fight_ctx = { weapon_id = requested_id, mult = {}, hp_pct = 100, enchant_id = "", targets = 1, is_boss = is_boss }
        local extra_ids = {}
        local opponents = {}
        if type(ctx) == "table" then
            if type(ctx.weapon_id) == "string" and ctx.weapon_id ~= "" then
                requested_id = WeaponCatalog.normalize_id(ctx.weapon_id)
            end
            fight_ctx.weapon_id = requested_id
            if type(ctx.mult) == "table" then
                fight_ctx.mult = ctx.mult
            end
            extra_ids = { ctx.ranged_id, ctx.magic_id }
            if ctx.ranged_id == nil then
                extra_ids = { ctx.magic_id }
            end
            if type(ctx.hp_pct) == "number" then
                fight_ctx.hp_pct = ctx.hp_pct
            end
            if type(ctx.enchant_id) == "string" and registry.player_fighters[ctx.enchant_id] then
                fight_ctx.enchant_id = ctx.enchant_id
            end
            if type(ctx.opponents) == "table" then
                for i = 1, #ctx.opponents do
                    if ctx.opponents[i] ~= nil then
                        opponents[#opponents + 1] = ctx.opponents[i]
                    end
                end
            end
        end
        if #opponents == 0 then
            opponents[1] = opp_fighter
        end
        fight_ctx.targets = #opponents
        stats = new_stats()

        local rule_handle = registry.equip_rule_handles[requested_id]
        if not rule_handle then
            rule_handle = registry.equip_rule_handles[WeaponCatalog.UNARMED_ID]
            fight_ctx.mult.weapon = 1
            fight_ctx.enchant_id = ""
        end

        -- Several agents with one round each are fought one after another.
        local plan = {
            player = registry.player_fighters[fight_ctx.enchant_id] or player_fighter,
            opponents = opponents,
            level = 1,
            rounds = is_boss and BOSS_ROUNDS or 1,
            round_time = ROUND_TIME,
        }
        local rules = {}
        if rule_handle then
            rules[#rules + 1] = rule_handle
        end
        for i = 1, #extra_ids do
            local rh = registry.equip_rule_handles[extra_ids[i]]
            if rh then
                rules[#rules + 1] = rh
            end
        end
        if registry.armor_rule_handle then
            rules[#rules + 1] = registry.armor_rule_handle
        end
        if registry.tracker_rule_handle then
            rules[#rules + 1] = registry.tracker_rule_handle
        end
        if #rules > 0 then
            plan.rules = rules
        end

        return plan
    end

    -- 3. Per territory: one syndicate fight and one leader fight. The fight supplies the
    --    arena and the music, so each territory sounds different and leaders get their own themes.
    local function register_fight(id, terr, title, alias, desc, music, is_boss)
        local b = sf2.battles.register {
            id = id,
            page = HIDDEN_PAGE,
            type = is_boss and "bosses" or "survival",
            x = -900,
            y = -900,
            title = title,
            alias = alias,
            description = desc,
            location = terr.location,
            music = music,
            fights = {
                {
                    name = "contract",
                    rounds = is_boss and BOSS_ROUNDS or 1,
                    round_time = ROUND_TIME,
                    opponents = { { fighter = opp_fighter, level = 1 } },
                },
            },
        }
        return b.fights[1]
    end

    local function prepare_agents() return prepare(false) end
    local function prepare_boss() return prepare(true) end

    for i = 1, #Territories.LIST do
        local terr = Territories.LIST[i]
        -- Ids of v0.9.0 are kept, so saved progress of these fights stays valid.
        local fight = register_fight("freelancer_" .. terr.id, terr, title_txt, alias_txt, desc_txt, terr.music)
        registry.fights_by_territory[terr.id] = fight
        sf2.modes.register {
            id = "freelancer_mode_" .. terr.id,
            fights = { fight },
            repeatable = true,
            reset_on_loss = true,
            on_prepare = prepare_agents,
        }

        local boss_fight = register_fight("freelancer_boss_" .. terr.id, terr, boss_title_txt, boss_alias_txt, boss_desc_txt, terr.boss_music, true)
        registry.boss_fights_by_territory[terr.id] = boss_fight
        sf2.modes.register {
            id = "freelancer_boss_mode_" .. terr.id,
            fights = { boss_fight },
            repeatable = true,
            reset_on_loss = true,
            on_prepare = prepare_boss,
        }
    end

    return registry
end

function Battles.launch_contract(sf2, state)
    local terr = Territories.get(type(state) == "table" and state.selected_pack_id or "")
    if not terr then
        return false, "no territory selected"
    end
    local is_boss = state.boss_pending == true or (tonumber(state.final_boss_index) or 0) > 0
    local fight_handle = is_boss and registry.boss_fights_by_territory[terr.id] or registry.fights_by_territory[terr.id]
    if not fight_handle then
        return false, "no fight registered"
    end
    local started = sf2.story.start_fight(fight_handle)
    return started == true, terr.name
end

return Battles
