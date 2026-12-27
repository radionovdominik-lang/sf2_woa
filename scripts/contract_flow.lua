-- Campaign Core: contract books, a world map of contracts, stages and leaders.
--   1. At the start of every stage the player picks a contract book (1 of 3 syndicates).
--   2. Every contract is picked on the world map, among the regions of the book;
--      a territory is used once per stage.
--   3. A syndicate contract has 1 to 4 targets, fought one after another;
--      how many depends on the stage of the campaign.
--   4. Before travelling the player may take one Guilded Quest (1 of 3 offers).
--   5. Three ordinary money tasks come with every territory.
--   6. A won syndicate contract rolls a weapon (40% Common, 30% Uncommon, 20% Rare), a ranged
--      weapon (2 times rarer), magic (3 times rarer) and a voucher fragment (20%).
--      A leader rolls 50% Epic, 25% Legendary; without a weapon he leaves a random voucher.
--   7. One region of every book has the Black Market, open once before the fight there.
-- Rules kept from Project_Eclipse_Mod_Review_v0_1.docx:
--   - Stage 1: 3 syndicates + 1 boss. Later stages: +1 syndicate (max 6).
--   - Final stage (6 syndicates): 2 final bosses back-to-back with NO healing
--     between them; +30 pp total after the second one.
--   - Syndicate victory: +20 pp HP. Normal boss victory: +30 pp HP.
--   - Defeat: the Loadout (and the enchantment on it) is lost, the wall is safe.

local Foundation = require("foundation")
local ContractPacks = require("contract_packs")
local Territories = require("territories")
local Quests = require("quests")
local InventoryPoC = require("inventory_poc")
local WeaponCatalog = require("weapon_catalog")
local Enemies = require("enemies")
local Vouchers = require("vouchers")
local BlackMarket = require("black_market")
local Rng = require("rng")

local tr = require("lang").t
local ContractFlow = {}

ContractFlow.FRAGMENT_CHANCE = 20             -- percent, from every syndicate contract
ContractFlow.EXTRA_TARGET_MONEY = 0.35        -- share of the base reward per extra target
ContractFlow.ALL_OWNED_MONEY = 400            -- paid instead of a piece when nothing of its rarity is left to find

local SYNDICATE_NAMES = {
    "Железный Лотос",
    "Красные Тени",
    "Синдикат Пепла",
    "Тихий Клинок",
    "Северный Орден",
    "Чёрная Пагода",
}

function ContractFlow.ensure_fields(state)
    if type(state.player_hp_pct) ~= "number" then state.player_hp_pct = 100 end
    if type(state.awaiting_fight) ~= "boolean" then state.awaiting_fight = false end
    if type(state.boss_pending) ~= "boolean" then state.boss_pending = false end
    if type(state.final_boss_index) ~= "number" then state.final_boss_index = 0 end
    if type(state.stage_index) ~= "number" then state.stage_index = 1 end
    if type(state.syndicate_index) ~= "number" then state.syndicate_index = 1 end
    if type(state.syndicates_in_stage) ~= "number" then state.syndicates_in_stage = 3 end
    if type(state.money) ~= "number" then state.money = 0 end
    if type(state.blood_crystals) ~= "number" then state.blood_crystals = 0 end
    if type(state.voucher_fragments) ~= "number" then state.voucher_fragments = 0 end
    if type(state.pending_rolls) ~= "number" then state.pending_rolls = 0 end
    if type(state.campaign_pack_id) ~= "string" then state.campaign_pack_id = "" end
    if type(state.visited_csv) ~= "string" then state.visited_csv = "" end
    if type(state.prestige_selected) ~= "string" then state.prestige_selected = "" end
    if type(state.selected_pack_id) ~= "string" then state.selected_pack_id = "" end
    if type(state.rng_seed) ~= "number" then state.rng_seed = 0 end
    Vouchers.ensure_fields(state)
    BlackMarket.ensure_fields(state)
    if ContractPacks.has_pack(state) then
        BlackMarket.repair(state, ContractPacks.territories_for(ContractPacks.resolve(state), state),
            Territories.parse_visited(state.visited_csv))
    end

    -- The selected territory must exist and still be open in this stage.
    if state.selected_pack_id ~= "" and not state.awaiting_fight then
        local terr = Territories.get(state.selected_pack_id)
        if not terr or not ContractPacks.has_pack(state) then
            state.selected_pack_id = ""
        elseif not ContractPacks.has_territory(ContractPacks.resolve(state), state, terr.id) then
            state.selected_pack_id = ""
        elseif state.final_boss_index ~= 2 and Territories.parse_visited(state.visited_csv)[terr.id] then
            state.selected_pack_id = ""
        end
    end
    return state
end

local function clamp_hp(hp)
    if hp < 0 then return 0 end
    if hp > 100 then return 100 end
    return math.floor(hp + 0.5)
end

-- "choose_pack" -> "choose_territory" -> "ready"
function ContractFlow.phase(state)
    ContractFlow.ensure_fields(state)
    if not ContractPacks.has_pack(state) then
        return "choose_pack"
    end
    if state.selected_pack_id == "" then
        return "choose_territory"
    end
    return "ready"
end

function ContractFlow.choose_pack(state, pack_id)
    ContractFlow.ensure_fields(state)
    if ContractPacks.has_pack(state) then
        return false, "pack already chosen for this stage"
    end
    local offer = ContractPacks.offer(state)
    for i = 1, #offer do
        if offer[i].id == pack_id then
            state.campaign_pack_id = pack_id
            state.visited_csv = ""
            state.selected_pack_id = ""
            state.prestige_selected = ""
            BlackMarket.assign(state, ContractPacks.territories_for(offer[i], state))
            return true, nil
        end
    end
    return false, "pack is not on offer"
end

-- "open", "done" (used this stage), "locked" (the second final boss stays where the first fell)
-- or "absent" (the region is not in the book taken for this stage).
function ContractFlow.territory_status(state, territory_id)
    ContractFlow.ensure_fields(state)
    if not ContractPacks.has_territory(ContractPacks.resolve(state), state, territory_id) then
        return "absent"
    end
    if Territories.parse_visited(state.visited_csv)[territory_id] then
        return "done"
    end
    if state.final_boss_index == 2 and state.selected_pack_id ~= "" and state.selected_pack_id ~= territory_id then
        return "locked"
    end
    return "open"
end

function ContractFlow.select_territory(state, territory_id)
    ContractFlow.ensure_fields(state)
    if not ContractPacks.has_pack(state) then
        return false, "choose a contract pack first"
    end
    local terr = Territories.get(territory_id)
    if not terr then
        return false, "unknown territory"
    end
    if ContractFlow.territory_status(state, territory_id) ~= "open" then
        return false, "territory is not available"
    end
    if state.selected_pack_id ~= territory_id then
        state.selected_pack_id = territory_id
    end
    return true, nil
end

function ContractFlow.select_prestige(state, quest_id)
    ContractFlow.ensure_fields(state)
    if quest_id == nil or quest_id == "" then
        state.prestige_selected = ""
        return true, nil
    end
    local offer = Quests.offer_prestige(state)
    for i = 1, #offer do
        if offer[i].id == quest_id then
            state.prestige_selected = quest_id
            return true, nil
        end
    end
    return false, "quest is not on offer"
end

-- The optional objectives of the contract on the given (or the selected) territory.
-- pack_override lets the book show the tasks of a book that is not taken yet.
function ContractFlow.objectives(state, territory_id, pack_override)
    ContractFlow.ensure_fields(state)
    local pack = pack_override or ContractPacks.resolve(state)
    local _, terr_index = Territories.get(territory_id or state.selected_pack_id)
    local prestige = nil
    if state.prestige_selected ~= "" then
        prestige = Quests.get_prestige(state.prestige_selected)
    end
    return {
        prestige = prestige,
        payout = Quests.payout_for(state, pack, terr_index),
    }
end

function ContractFlow.is_boss_contract(state)
    return state.boss_pending == true or (state.final_boss_index or 0) > 0
end

local function boss_slot(state)
    if state.final_boss_index == 1 then return 4 end
    if state.final_boss_index == 2 then return 5 end
    return ((state.stage_index - 1) % 3) + 1
end

-- Who waits on the given (or the selected) territory: the targets in fight order.
-- The same contract always gives the same answer, so the book and the fight agree.
function ContractFlow.roster(state, territory_id)
    ContractFlow.ensure_fields(state)
    if ContractFlow.is_boss_contract(state) then
        local boss = Enemies.pick_boss(boss_slot(state), Quests.contract_seed(state, 0))
        return { boss = true, targets = { boss } }
    end
    local _, terr_index = Territories.get(territory_id or state.selected_pack_id)
    local seed = Quests.contract_seed(state, terr_index)
    local count = Enemies.target_count(state.stage_index, seed)
    return { boss = false, targets = Enemies.pick_agents(state.stage_index, seed, count) }
end

-- true when the Black Market opens before the contract in this region.
function ContractFlow.has_market(state, territory_id)
    return not ContractFlow.is_boss_contract(state) and BlackMarket.is_at(state, territory_id)
end

-- pack_override: see ContractFlow.objectives.
function ContractFlow.current_target(state, territory_id, pack_override)
    ContractFlow.ensure_fields(state)
    local pack = pack_override or ContractPacks.resolve(state)
    local territory = Territories.get(territory_id or state.selected_pack_id)
    local roster = ContractFlow.roster(state, territory_id)
    local count = #roster.targets

    local target
    if state.final_boss_index == 1 then
        target = {
            kind = "final_boss_1",
            label = tr("Финал 1/2 (без лечения после)"),
            reward_money = 1500 + pack.bonus_money,
            reward_crystals = 18 + pack.bonus_crystals,
            heal_pp = 0,
            drop_table = InventoryPoC.DROP_BOSS,
        }
    elseif state.final_boss_index == 2 then
        target = {
            kind = "final_boss_2",
            label = tr("Финал 2/2 (+30 п.п. за оба)"),
            reward_money = 2500 + pack.bonus_money,
            reward_crystals = 30 + pack.bonus_crystals,
            heal_pp = 30,
            drop_table = InventoryPoC.DROP_BOSS,
        }
    elseif state.boss_pending then
        target = {
            kind = "boss",
            label = tr("Главарь этапа ") .. tostring(state.stage_index),
            reward_money = 1200 + (state.stage_index - 1) * 400 + pack.bonus_money,
            reward_crystals = 12 + (state.stage_index - 1) * 4 + pack.bonus_crystals,
            heal_pp = 30,
            drop_table = InventoryPoC.DROP_BOSS,
        }
    else
        local idx = ((state.syndicate_index + state.stage_index - 2) % #SYNDICATE_NAMES) + 1
        local base = 500 + (state.stage_index - 1) * 200
        target = {
            kind = "syndicate",
            title = SYNDICATE_NAMES[idx],
            label = tr("Синдикат ") .. tostring(state.syndicate_index) .. "/" .. tostring(state.syndicates_in_stage),
            reward_money = math.floor(base * (1 + ContractFlow.EXTRA_TARGET_MONEY * (count - 1)) + 0.5) + pack.bonus_money,
            reward_crystals = 4 + (state.stage_index - 1) * 2 + (count - 1) * 2 + pack.bonus_crystals,
            heal_pp = 20,
            drop_table = InventoryPoC.DROP_SYNDICATE,
        }
    end

    target.weapon_chance = InventoryPoC.drop_chance(target.drop_table)
    if target.kind == "syndicate" then
        target.is_boss = false
        target.fragment_chance = ContractFlow.FRAGMENT_CHANCE
        target.voucher_chance = 0
    else
        target.is_boss = true
        target.title = roster.targets[1].name
        target.fragment_chance = 0
        target.voucher_chance = 100 - target.weapon_chance
    end
    target.pack = pack
    target.territory = territory
    target.targets = roster.targets
    target.target_count = count
    return target
end

function ContractFlow.arm_contract(state)
    ContractFlow.ensure_fields(state)
    if ContractFlow.phase(state) ~= "ready" then
        return nil, "contract is not ready"
    end
    local target = ContractFlow.current_target(state)
    state.awaiting_fight = true
    state.active_contract_title = target.title
    state.active_contract_kind = target.kind
    return target, nil
end

local function judge_objectives(state, stats)
    local obj = ContractFlow.objectives(state)
    local rows = {}
    local money, fragments = 0, 0
    if obj.prestige then
        local done = Quests.is_done(obj.prestige, stats)
        if done then
            fragments = fragments + obj.prestige.fragments
        end
        table.insert(rows, {
            kind = "prestige",
            title = obj.prestige.title,
            done = done,
            reward = "+" .. tostring(obj.prestige.fragments) .. tr(" фрагм. ваучера"),
        })
    end
    for i = 1, #obj.payout do
        local q = obj.payout[i]
        local done = Quests.is_done(q, stats)
        if done then
            money = money + q.money
        end
        table.insert(rows, {
            kind = "payout",
            title = q.title,
            done = done,
            reward = "+" .. tostring(q.money) .. tr(" денег"),
        })
    end
    return rows, money, fragments
end

local function failed_objectives(state)
    local obj = ContractFlow.objectives(state)
    local rows = {}
    if obj.prestige then
        table.insert(rows, { kind = "prestige", title = obj.prestige.title, done = false,
            reward = "+" .. tostring(obj.prestige.fragments) .. tr(" фрагм. ваучера") })
    end
    for i = 1, #obj.payout do
        table.insert(rows, { kind = "payout", title = obj.payout[i].title, done = false,
            reward = "+" .. tostring(obj.payout[i].money) .. tr(" денег") })
    end
    return rows
end

-- stats: the fight tracker's numbers (battles.lua), or nil when the tracker did not run.
function ContractFlow.resolve_victory(state, fight_id, stats)
    ContractFlow.ensure_fields(state)
    local target = ContractFlow.current_target(state)
    local tracked = type(stats) == "table" and stats.valid == true
    if tracked then
        stats.targets = target.target_count
    end
    local hp_before = clamp_hp(tracked and (tonumber(stats.hp_pct) or state.player_hp_pct) or state.player_hp_pct)
    if hp_before < 1 then hp_before = 1 end
    local hp_after = clamp_hp(hp_before + target.heal_pp)

    local rows, task_money, fragments = judge_objectives(state, stats)

    state.money = state.money + target.reward_money + task_money
    state.blood_crystals = state.blood_crystals + target.reward_crystals
    local task_tier = ""
    if fragments > 0 then
        task_tier = Vouchers.roll_fragment_tier(state).id
        Vouchers.add_fragments(state, task_tier, fragments)
    end
    state.player_hp_pct = hp_after
    state.awaiting_fight = false
    state.active_contract_title = ""
    state.active_contract_kind = ""
    BlackMarket.leave(state)

    -- The drops: one roll per category. The report keeps catalog keys only, to stay short in the save.
    local drops = {}
    local drop_note = ""
    local weapon_result = "none"
    local cats = WeaponCatalog.CATEGORIES
    for i = 1, #cats do
        local ok, item = InventoryPoC.roll_drop(state, target.drop_table, cats[i].id)
        if ok then
            drops[#drops + 1] = item.metadata.key
        elseif item == "all_owned" then
            state.money = state.money + ContractFlow.ALL_OWNED_MONEY
            drop_note = tr("Всё снаряжение выпавшей редкости уже на стенде: +")
                .. tostring(ContractFlow.ALL_OWNED_MONEY) .. tr(" денег взамен.")
        end
        if cats[i].id == "weapon" then
            weapon_result = ok and "item" or item
        end
    end

    -- Syndicates may leave a fragment; a leader without a weapon leaves a whole voucher.
    local fragment_drop, voucher_drop = "", ""
    if target.fragment_chance > 0 and Rng.state_chance(state, target.fragment_chance) then
        fragment_drop = Vouchers.roll_fragment_tier(state).id
        Vouchers.add_fragments(state, fragment_drop, 1)
    end
    if target.is_boss and weapon_result == "none" then
        voucher_drop = Vouchers.roll_tier(state).id
        Vouchers.add(state, voucher_drop, 1)
    end

    local territory_id = state.selected_pack_id
    local territory_name = target.territory and target.territory.name or ""
    local keep_territory = false

    local progress_text
    if target.kind == "final_boss_1" then
        state.final_boss_index = 2
        keep_territory = true
        progress_text = tr("Первый финальный главарь повержен. Впереди Финал 2/2: здоровье не восстановлено.")
    elseif target.kind == "final_boss_2" then
        state.final_boss_index = 0
        state.boss_pending = false
        state.stage_index = state.stage_index + 1
        state.syndicate_index = 1
        state.syndicates_in_stage = 6
        state.campaign_pack_id = ""
        state.visited_csv = ""
        progress_text = tr("Оба финальных главаря повержены. Этап ") .. tostring(state.stage_index) .. tr(": выбери новую книгу контрактов.")
    elseif target.kind == "boss" then
        state.boss_pending = false
        state.stage_index = state.stage_index + 1
        state.syndicate_index = 1
        state.syndicates_in_stage = math.min(6, state.syndicates_in_stage + 1)
        state.campaign_pack_id = ""
        state.visited_csv = ""
        progress_text = tr("Этап пройден. Этап ") .. tostring(state.stage_index)
            .. " (" .. tostring(state.syndicates_in_stage) .. tr(" синдик.): выбери новую книгу контрактов.")
    else
        if state.syndicate_index >= state.syndicates_in_stage then
            if state.syndicates_in_stage >= 6 then
                state.final_boss_index = 1
                progress_text = tr("Все 6 синдикатов повержены. Открыт Финал 1/2.")
            else
                state.boss_pending = true
                progress_text = tr("Все синдикаты повержены. Открыт главарь этапа.")
            end
        else
            state.syndicate_index = state.syndicate_index + 1
            progress_text = tr("Следующий синдикат: ") .. tostring(state.syndicate_index)
                .. "/" .. tostring(state.syndicates_in_stage)
        end
    end

    -- A territory is used once per stage (a finished stage already cleared the list).
    if ContractPacks.has_pack(state) and territory_id ~= "" and not keep_territory then
        state.visited_csv = Territories.add_visited(state.visited_csv, territory_id)
    end
    if not keep_territory then
        state.selected_pack_id = ""
    end
    state.prestige_selected = ""

    Foundation.on_player_victory(state, fight_id or target.title)

    state.pending_report = {
        outcome = "win",
        target_title = target.title,
        target_label = target.label,
        target_count = target.target_count,
        pack_name = target.pack.pack_name,
        location_label = territory_name,
        reward_money = target.reward_money,
        task_money = task_money,
        reward_crystals = target.reward_crystals,
        reward_fragments = fragments,
        fragment_tier = task_tier,
        heal_pp = target.heal_pp,
        hp_before = hp_before,
        hp_after = hp_after,
        tracked = tracked,
        lost_items = 0,
        stash_count = #state.stash,
        objectives = rows,
        from_boss = target.is_boss,
        drops = drops,
        drop_note = drop_note,
        fragment_drop = fragment_drop,
        voucher_drop = voucher_drop,
        progress_text = progress_text,
    }
    return state.pending_report
end

function ContractFlow.resolve_defeat(state, fight_id, result_name)
    ContractFlow.ensure_fields(state)
    local target = ContractFlow.current_target(state)
    local rows = failed_objectives(state)
    local lost_name, lost_enchant = "", ""
    local names = {}
    for i = 1, #state.loadout do
        names[#names + 1] = InventoryPoC.get_display_name(state.loadout[i])
        local ench = Vouchers.item_enchant(state.loadout[i])
        if ench then
            lost_enchant = ench.name
        end
    end
    lost_name = table.concat(names, ", ")
    local ok, lost_count = Foundation.on_player_defeat(state, fight_id or target.title, result_name or "loss")
    if not ok then
        lost_count = 0
    end

    state.awaiting_fight = false
    state.active_contract_title = ""
    state.active_contract_kind = ""
    state.player_hp_pct = 100
    state.prestige_selected = ""
    BlackMarket.leave(state)

    local lost_text = tr("Снаряжение, взятое на контракт, потеряно")
    if lost_count == 0 then
        lost_text = tr("Терять было нечего")
    elseif lost_enchant ~= "" then
        lost_text = tr("Снаряжение потеряно вместе с зачарованием")
    end

    state.pending_report = {
        outcome = result_name or "loss",
        target_title = target.title,
        target_label = target.label,
        target_count = target.target_count,
        pack_name = target.pack.pack_name,
        location_label = target.territory and target.territory.name or "",
        reward_money = 0,
        task_money = 0,
        reward_crystals = 0,
        reward_fragments = 0,
        heal_pp = 0,
        hp_before = 0,
        hp_after = 100,
        tracked = false,
        lost_items = lost_count,
        lost_name = lost_name,
        lost_enchant = lost_enchant,
        stash_count = #state.stash,
        objectives = rows,
        drop_note = "",
        progress_text = lost_text .. tr(". На стендах уцелело: ") .. tostring(#state.stash) .. tr(" ед. Контракт можно повторить."),
    }
    return state.pending_report
end

function ContractFlow.clear_report(state)
    state.pending_report = nil
end

require("lang").bind(SYNDICATE_NAMES)

return ContractFlow
