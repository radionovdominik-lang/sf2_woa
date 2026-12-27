-- Shadow Fight 2: World of Assassination, for Project Eclipse 1.2.5.

local sf2 = require("sf2")
local Foundation = require("foundation")
local InventoryPoC = require("inventory_poc")
local ContractFlow = require("contract_flow")
local ContractPacks = require("contract_packs")
local Territories = require("territories")
local Quests = require("quests")
local WeaponCatalog = require("weapon_catalog")
local Battles = require("battles")
local Vouchers = require("vouchers")
local Enemies = require("enemies")
local BlackMarket = require("black_market")
local Theme = require("theme")
local UIHub = require("ui_hub")
local FightHud = require("fight_hud")
local HealthBars = require("health_bars")
local Music = require("music")
local Lang = require("lang")

-- The mod's own pictures (assets/sprites/fl_*.asset) are loaded once, while the mod loads.
Theme.preload(sf2)
Music.preload(sf2)
Lang.register(sf2)

local MAX_HISTORY_SAVED = 8

-- The Arsenal is saved as "v4:" and three characters per piece: its catalog code in base 36 and
-- the position of its enchantment in the list ("-" for none). A saved text holds 2048 characters
-- at most, and all the gear of the game takes less than half of that.
local DIGITS = "0123456789abcdefghijklmnopqrstuvwxyz"

local function digit(n)
    return DIGITS:sub(n + 1, n + 1)
end

local enchant_marks = {}
for e = 1, #Vouchers.ENCHANT_LIST do
    enchant_marks[Vouchers.ENCHANT_LIST[e].id] = digit(e)
end

local function encode_items_compact(list)
    local parts = {}
    if type(list) == "table" then
        for i = 1, #list do
            local it = list[i]
            local tpl = type(it) == "table" and WeaponCatalog.find_exact(it.base_item_id) or nil
            if tpl then
                local mark = enchant_marks[it.enchantment_data or ""] or "-"
                parts[#parts + 1] = digit(math.floor(tpl.code / 36)) .. digit(tpl.code % 36) .. mark
            end
        end
    end
    return "v4:" .. table.concat(parts)
end

local function decode_items_compact(str)
    if type(str) ~= "string" or str == "" then
        return {}
    end
    local items = {}
    if str:sub(1, 3) == "v4:" then
        for a, b, mark in str:sub(4):gmatch("([%w])([%w])([%w%-])") do
            local tpl = WeaponCatalog.by_code(tonumber(a, 36) * 36 + tonumber(b, 36))
            if tpl then
                local ench = mark ~= "-" and Vouchers.ENCHANT_LIST[tonumber(mark, 36)] or nil
                table.insert(items, InventoryPoC.make_item(tpl, ench and ench.id or nil))
            end
        end
        return items
    end
    if str:sub(1, 3) == "v3:" then
        for token in str:sub(4):gmatch("[^;]+") do
            local key, ench = token:match("^([%w_]+)|([%w_]*)$")
            local tpl = key and WeaponCatalog.get(key) or nil
            if tpl then
                table.insert(items, InventoryPoC.make_item(tpl, Vouchers.enchant(ench) and ench or nil))
            end
        end
        return items
    end
    if str:sub(1, 3) == "v2:" then
        -- v0.9.0: "seq|catalog position|rarity|damage|level". Only the kind of weapon is kept:
        -- rarity and power now belong to the kind, and there is one weapon per kind.
        for token in str:sub(4):gmatch("[^;]+") do
            local c_s = token:match("^[^|]+|(%d+)|%d+|%-?%d+|%-?%d+$")
            local key = c_s and WeaponCatalog.LEGACY_V2_KEYS[tonumber(c_s)] or nil
            local tpl = key and WeaponCatalog.get(key) or nil
            if tpl then
                table.insert(items, InventoryPoC.make_item(tpl, nil))
            end
        end
        return items
    end
    if str:sub(1, 1) == "[" then
        local old = Foundation.decode_json(str) or {}
        for i = 1, #old do
            if type(old[i]) == "table" and WeaponCatalog.LEGACY_ALIASES[old[i].base_item_id or ""] then
                old[i].base_item_id = WeaponCatalog.LEGACY_ALIASES[old[i].base_item_id]
            end
        end
        return old
    end
    return {}
end

local function trim_history(history)
    if type(history) ~= "table" then
        return {}
    end
    local total = #history
    if total <= MAX_HISTORY_SAVED then
        return history
    end
    local out = {}
    for i = total - MAX_HISTORY_SAVED + 1, total do
        table.insert(out, history[i])
    end
    return out
end

sf2.state.register {
    version = Foundation.SCHEMA_VERSION,
    -- Every step only adds fields (v3: vouchers, the Black Market, the random seed;
    -- v4: fragments by tier, one market per book, where the menu music stopped; v5: the settings; v6: the health bars);
    -- every old value keeps its meaning, so the old data is carried over as it is.
    -- The Arsenal text itself is reshaped when it is first read (decode_items_compact).
    migrations = {
        [1] = function(old)
            return old
        end,
        [2] = function(old)
            return old
        end,
        [3] = function(old)
            return old
        end,
        [4] = function(old)
            return old
        end,
        [5] = function(old)
            old.set_test_buttons = nil
            return old
        end,
    },
    tombstones = { "set_test_buttons" },
    fields = {
        schema_version = Foundation.SCHEMA_VERSION,
        campaign_status = "active",
        stage_index = 1,
        syndicate_index = 1,
        syndicates_in_stage = 3,
        money = 0,
        blood_crystals = 0,
        voucher_fragments = 0,      -- fragments without a tier from before v4, turned into Common ones
        fragments_common = 0,
        fragments_uncommon = 0,
        fragments_rare = 0,
        fragments_epic = 0,
        vouchers_common = 0,        -- whole vouchers by tier
        vouchers_uncommon = 0,
        vouchers_rare = 0,
        vouchers_epic = 0,
        rng_seed = 0,               -- the seed of drops and the Black Market roll
        market_key = "",            -- the region of the book the Black Market is in
        market_pending = false,     -- the market must be shown before the next fight
        market_used = false,        -- the market of this book has already been visited
        market_stock = "",          -- what the smuggler sells this visit
        market_phrase = 1,          -- what he says this visit
        pending_rolls = 0,
        selected_pack_id = "",      -- the territory picked in the contract book
        campaign_pack_id = "",      -- the starting contract pack of this stage
        visited_csv = "",           -- territories already used in this stage
        prestige_selected = "",     -- the Guilded Quest taken for the next contract
        fights_won = 0,
        fights_lost = 0,
        last_result = "",
        next_instance_seq = 0,
        player_hp_pct = 100,
        awaiting_fight = false,
        boss_pending = false,
        final_boss_index = 0,
        active_contract_title = "",
        active_contract_kind = "",
        pending_report_json = "",
        set_lang = "",              -- "ru", "en", or "" to follow the language of the game
        set_music = 85,             -- the volume of the menu music, 0 to 100
        set_animate = true,
        set_fight_hud = true,
        set_hp_bars = true,
        music_pos = 0,              -- the second the menu music stopped at
        stash_json = "v4:",
        loadout_json = "v4:",
        reward_history_json = "[]",
    },
}

-- What the player chose on the Settings screen.
local function load_settings()
    return {
        lang = sf2.state.get("set_lang"),
        music = sf2.state.get("set_music"),
        animate = sf2.state.get("set_animate") == true,
        fight_hud = sf2.state.get("set_fight_hud") == true,
        hp_bars = sf2.state.get("set_hp_bars") == true,
    }
end

local music_applied = nil

local function apply_settings()
    local set = load_settings()
    Lang.set((set.lang == "ru" or set.lang == "en") and set.lang or Lang.of_game(sf2))
    Theme.ANIMATE = set.animate
    FightHud.ENABLED = set.fight_hud
    HealthBars.ENABLED = set.hp_bars
    if music_applied ~= set.music then
        music_applied = set.music
        if set.music <= 0 then
            local second = Music.leave(sf2)
            if second then
                sf2.state.set { music_pos = second }
            end
        end
        Music.set_volume(sf2, set.music)
    end
end

local function save_settings(set)
    sf2.state.set {
        set_lang = set.lang,
        set_music = set.music,
        set_animate = set.animate,
        set_fight_hud = set.fight_hud,
        set_hp_bars = set.hp_bars,
    }
    apply_settings()
end

local function load_campaign_state()
    apply_settings()
    local stash_raw = sf2.state.get("stash_json")
    local loadout_raw = sf2.state.get("loadout_json")
    local stash = decode_items_compact(stash_raw)
    local loadout = decode_items_compact(loadout_raw)
    local history = Foundation.decode_json(sf2.state.get("reward_history_json"))
    local report_raw = sf2.state.get("pending_report_json")
    local pending_report = (type(report_raw) == "string" and report_raw ~= "") and Foundation.decode_json(report_raw) or nil

    local state = {
        schema_version = sf2.state.get("schema_version") or Foundation.SCHEMA_VERSION,
        status = sf2.state.get("campaign_status") or "active",
        stage_index = sf2.state.get("stage_index") or 1,
        syndicate_index = sf2.state.get("syndicate_index") or 1,
        syndicates_in_stage = sf2.state.get("syndicates_in_stage") or 3,
        money = sf2.state.get("money") or 0,
        blood_crystals = sf2.state.get("blood_crystals") or 0,
        voucher_fragments = sf2.state.get("voucher_fragments") or 0,
        vouchers = {
            common = sf2.state.get("vouchers_common") or 0,
            uncommon = sf2.state.get("vouchers_uncommon") or 0,
            rare = sf2.state.get("vouchers_rare") or 0,
            epic = sf2.state.get("vouchers_epic") or 0,
        },
        fragments = {
            common = sf2.state.get("fragments_common") or 0,
            uncommon = sf2.state.get("fragments_uncommon") or 0,
            rare = sf2.state.get("fragments_rare") or 0,
            epic = sf2.state.get("fragments_epic") or 0,
        },
        rng_seed = sf2.state.get("rng_seed") or 0,
        market_key = sf2.state.get("market_key") or "",
        market_pending = sf2.state.get("market_pending") == true,
        market_used = sf2.state.get("market_used") == true,
        market_stock = sf2.state.get("market_stock") or "",
        market_phrase = sf2.state.get("market_phrase") or 1,
        pending_rolls = sf2.state.get("pending_rolls") or 0,
        selected_pack_id = sf2.state.get("selected_pack_id") or "",
        campaign_pack_id = sf2.state.get("campaign_pack_id") or "",
        visited_csv = sf2.state.get("visited_csv") or "",
        prestige_selected = sf2.state.get("prestige_selected") or "",
        fights_won = sf2.state.get("fights_won") or 0,
        fights_lost = sf2.state.get("fights_lost") or 0,
        last_result = sf2.state.get("last_result") or "",
        next_instance_seq = sf2.state.get("next_instance_seq") or 0,
        player_hp_pct = sf2.state.get("player_hp_pct") or 100,
        awaiting_fight = sf2.state.get("awaiting_fight") == true,
        boss_pending = sf2.state.get("boss_pending") == true,
        final_boss_index = sf2.state.get("final_boss_index") or 0,
        active_contract_title = sf2.state.get("active_contract_title") or "",
        active_contract_kind = sf2.state.get("active_contract_kind") or "",
        pending_report = pending_report,
        stash = stash or {},
        loadout = loadout or {},
        reward_history = trim_history(history or {}),
    }

    local migrated_state, changed = Foundation.migrate_state(state)
    if (type(stash_raw) == "string" and stash_raw ~= "" and stash_raw:sub(1, 3) ~= "v4:")
        or (type(loadout_raw) == "string" and loadout_raw ~= "" and loadout_raw:sub(1, 3) ~= "v4:") then
        changed = true
    end
    local _, reshaped = InventoryPoC.ensure_fields(migrated_state)
    if reshaped then
        changed = true
    end
    ContractFlow.ensure_fields(migrated_state)
    if (migrated_state.pending_rolls or 0) > 0 then
        -- Unspent v0.8.0 roulette spins become weapon drops.
        InventoryPoC.convert_pending_rolls(migrated_state)
        changed = true
    end
    return migrated_state, changed
end

local function save_campaign_state(state)
    InventoryPoC.ensure_fields(state)
    ContractFlow.ensure_fields(state)
    state.reward_history = trim_history(state.reward_history)
    sf2.state.set {
        schema_version = state.schema_version,
        campaign_status = state.status,
        stage_index = state.stage_index,
        syndicate_index = state.syndicate_index,
        syndicates_in_stage = state.syndicates_in_stage,
        money = state.money,
        blood_crystals = state.blood_crystals,
        voucher_fragments = state.voucher_fragments,
        fragments_common = state.fragments.common,
        fragments_uncommon = state.fragments.uncommon,
        fragments_rare = state.fragments.rare,
        fragments_epic = state.fragments.epic,
        vouchers_common = state.vouchers.common,
        vouchers_uncommon = state.vouchers.uncommon,
        vouchers_rare = state.vouchers.rare,
        vouchers_epic = state.vouchers.epic,
        rng_seed = state.rng_seed,
        market_key = state.market_key,
        market_pending = state.market_pending,
        market_used = state.market_used,
        market_stock = state.market_stock,
        market_phrase = state.market_phrase,
        pending_rolls = state.pending_rolls,
        selected_pack_id = state.selected_pack_id or "",
        campaign_pack_id = state.campaign_pack_id or "",
        visited_csv = state.visited_csv or "",
        prestige_selected = state.prestige_selected or "",
        fights_won = state.fights_won,
        fights_lost = state.fights_lost,
        last_result = state.last_result,
        next_instance_seq = state.next_instance_seq,
        player_hp_pct = state.player_hp_pct,
        awaiting_fight = state.awaiting_fight,
        boss_pending = state.boss_pending,
        final_boss_index = state.final_boss_index,
        active_contract_title = state.active_contract_title or "",
        active_contract_kind = state.active_contract_kind or "",
        pending_report_json = type(state.pending_report) == "table" and Foundation.encode_json(state.pending_report) or "",
        stash_json = encode_items_compact(state.stash),
        loadout_json = encode_items_compact(state.loadout),
        reward_history_json = Foundation.encode_json(state.reward_history),
    }
end

-- Tell battles.lua what the fight is made of: the gear of the Loadout (or fists), how much harder
-- its rarity hits, its enchantment, the health carried over, and the targets of the contract.
-- Everything the fight needs is worked out here, while the game is still loading it.
local fight_plan = { objectives = nil, is_boss = false, hp_pct = 100 }

Battles.set_context_provider(function()
    local state = load_campaign_state()
    fight_plan = {
        objectives = ContractFlow.objectives(state),
        is_boss = state.boss_pending or state.final_boss_index > 0,
        hp_pct = state.player_hp_pct or 100,
    }
    local ctx = {
        weapon_id = WeaponCatalog.UNARMED_ID,
        mult = {},
        enchant_id = "",
        hp_pct = state.player_hp_pct or 100,
        opponents = {},
    }
    for i = 1, #WeaponCatalog.CATEGORIES do
        local category = WeaponCatalog.CATEGORIES[i].id
        local item = InventoryPoC.equipped(state, category)
        if item then
            ctx[category .. "_id"] = item.base_item_id
            ctx.mult[category] = InventoryPoC.damage_multiplier(item)
        end
    end
    local ench = Vouchers.item_enchant(InventoryPoC.equipped(state, "weapon"))
    if ench then
        ctx.enchant_id = ench.id
    end
    local roster = ContractFlow.roster(state)
    for i = 1, #roster.targets do
        local entry = roster.targets[i]
        local fighter = Enemies.handle(entry)
        if fighter ~= nil then
            ctx.opponents[#ctx.opponents + 1] = fighter
        end
    end
    return ctx
end)

-- The health bars and the list of tasks follow the fight; the music of the fight comes in smoothly
-- once the game has stopped loading.
Battles.set_fight_listener(function(kind, stats, value)
    if kind == "health" then
        HealthBars.set(sf2, "me", stats.hp)
        HealthBars.set(sf2, "op", stats.op_hp)
    elseif kind == "tick" then
        FightHud.update(sf2, stats)
    elseif kind == "music" then
        Music.come_in(sf2, value)
    elseif kind == "begin" then
        HealthBars.open(sf2, fight_plan.is_boss, stats.hp_pct)
        HealthBars.set(sf2, "me", stats.hp)
        FightHud.open(sf2, fight_plan.objectives or ContractFlow.objectives(load_campaign_state()))
        FightHud.update(sf2, stats)
    elseif kind == "live" then
        HealthBars.show(sf2, true)
    elseif kind == "round_end" then
        HealthBars.show(sf2, false)
    elseif kind == "end" then
        HealthBars.close(sf2)
        FightHud.update(sf2, stats)
    end
end)

-- Register the hidden vault rules, the opponents and the isolated battles of every territory.
Battles.register_all(sf2)

local current_scene = "dojo"
local pending_launch = false
local in_fight = false          -- from the start of a contract fight until its result is known

local function request_launch_contract(state)
    Music.hush(sf2)
    if current_scene == "map" then
        UIHub.close_all(sf2)
        in_fight = Battles.launch_contract(sf2, state)
        return in_fight
    end

    pending_launch = true
    if not sf2.world.open_scene("map") then
        pending_launch = false
        return false
    end
    return true
end

local dojo_button = sf2.ui.dojo_button {
    id = "freelancer_menu",
    image = sf2.assets.sprite("core:ui/items/armor12.img_armor_mantle_of_night"),
}

local ui_deps = {
    load_state = load_campaign_state,
    save_state = save_campaign_state,
    load_settings = load_settings,
    save_settings = save_settings,
    foundation = Foundation,
    inventory = InventoryPoC,
    contracts = ContractFlow,
    packs = ContractPacks,
    territories = Territories,
    quests = Quests,
    catalog = WeaponCatalog,
    vouchers = Vouchers,
    enemies = Enemies,
    market = BlackMarket,
    battles = {
        launch_contract = function(_, st)
            return request_launch_contract(st)
        end,
    },
    music = Music,
    load_music = function()
        return sf2.state.get("music_pos") or 0
    end,
    save_music = function(second)
        sf2.state.set { music_pos = second }
    end,
}

local function present_pending_report_from_map()
    Music.hush(sf2)
    if not sf2.world.open_scene("dojo") then
        UIHub.open_report(sf2, ui_deps)
    end
end

sf2.story.on("dojo_button", function(event)
    Music.settle(sf2)
    local clicked = event and event.button or ""
    if clicked == dojo_button or clicked == "freelancer_menu" or clicked == "freelancer_foundation.freelancer_menu" then
        UIHub.open_hub(sf2, ui_deps)
    elseif type(dojo_button) == "table" and clicked == dojo_button.id then
        UIHub.open_hub(sf2, ui_deps)
    end
end)

sf2.story.on("session", function()
    pending_launch = false
    in_fight = false
end)

local session_booted = false

sf2.story.on("scene_enter", function(event)
    local scene = event and event.scene or ""
    current_scene = scene
    if scene ~= "map" and scene ~= "fight" then
        in_fight = false
    end
    if in_fight or pending_launch then
        Music.hush(sf2)
    else
        Music.settle(sf2)
    end

    if not session_booted then
        session_booted = true
        local state, migrated = load_campaign_state()
        if migrated then
            save_campaign_state(state)
        end
    end

    if scene == "map" and pending_launch then
        pending_launch = false
        local state = load_campaign_state()
        in_fight = Battles.launch_contract(sf2, state)
        if not in_fight then
            state.awaiting_fight = false
            save_campaign_state(state)
            UIHub.open_hub(sf2, ui_deps)
        end
        return
    end

    if scene == "dojo" then
        local state = load_campaign_state()
        if type(state.pending_report) == "table" then
            UIHub.open_report(sf2, ui_deps)
        end
    elseif scene == "map" then
        local state = load_campaign_state()
        if type(state.pending_report) == "table" then
            present_pending_report_from_map()
        end
    end
end)

sf2.story.on("fight_end", function(event)
    in_fight = false
    Music.settle(sf2)
    local state = load_campaign_state()
    if not state.awaiting_fight then
        return
    end

    local result = event and event.result or ""
    local fight_id = event and event.fight or ""
    FightHud.close(sf2)
    HealthBars.close(sf2)

    if result == "loss" or result == "surrender" then
        ContractFlow.resolve_defeat(state, fight_id, result)
        save_campaign_state(state)
    elseif result == "win" then
        ContractFlow.resolve_victory(state, fight_id, Battles.get_stats())
        save_campaign_state(state)
    else
        return
    end

    if current_scene == "map" then
        present_pending_report_from_map()
    elseif current_scene == "dojo" then
        UIHub.open_report(sf2, ui_deps)
    end
end)
