-- The Arsenal holds one piece of every kind of gear: weapons, ranged weapons and magic.
-- Every piece of weapon_catalog.lua has a fixed cabinet, empty until the piece is found.
-- Rarity belongs to the kind and decides how hard it hits.
-- The Loadout has one slot per category, with auto-swap.

local Foundation = require("foundation")
local WeaponCatalog = require("weapon_catalog")
local Rng = require("rng")

local InventoryPoC = {}

InventoryPoC.MAX_STASH_SIZE = #WeaponCatalog.ITEMS

-- What a won contract can drop, in percent. What is left up to 100 is "nothing".
-- Ranged weapons and magic use the same table, 2 and 3 times rarer (WeaponCatalog.CATEGORIES).
InventoryPoC.DROP_SYNDICATE = { { id = "common", weight = 40 }, { id = "uncommon", weight = 30 }, { id = "rare", weight = 20 } }
InventoryPoC.DROP_BOSS = { { id = "epic", weight = 50 }, { id = "legendary", weight = 25 } }
-- Only for unspent spins of very old saves.
InventoryPoC.DROP_ANY = {
    { id = "common", weight = 40 }, { id = "uncommon", weight = 28 }, { id = "rare", weight = 18 },
    { id = "epic", weight = 10 }, { id = "legendary", weight = 4 },
}

-- The player's copy of a catalog weapon. There is one per kind, so the id comes from the key.
function InventoryPoC.make_item(tpl, enchant_id)
    local item = Foundation.new_item_instance(
        tpl.base_item_id,
        "w_" .. tpl.key,
        tpl.category,
        tpl.rarity,
        { damage = tpl.base_damage, level = 1 },
        enchant_id,
        { name = tpl.name, sprite = tpl.sprite, subtype = tpl.subtype, key = tpl.key, source = "freelancer_drop" }
    )
    return item
end

-- Rebuilds a saved list from the catalog: unknown weapons and second copies are dropped,
-- rarity and power follow the catalog, the enchantment is kept.
local function normalize_list(list, seen)
    local out, changed = {}, false
    if type(list) ~= "table" then
        return out, true
    end
    for i = 1, #list do
        local it = list[i]
        local tpl = nil
        if type(it) == "table" then
            tpl = WeaponCatalog.find_exact(it.base_item_id)
        end
        if tpl and not seen[tpl.key] then
            seen[tpl.key] = true
            local ench = nil
            if type(it.enchantment_data) == "string" and it.enchantment_data ~= "" then
                ench = it.enchantment_data
            end
            if it.instance_id ~= "w_" .. tpl.key or it.rarity ~= tpl.rarity
                or type(it.metadata) ~= "table" or it.metadata.key ~= tpl.key then
                changed = true
            end
            out[#out + 1] = InventoryPoC.make_item(tpl, ench)
        else
            changed = true
        end
    end
    return out, changed
end

-- Returns the state and true when an old save had to be reshaped.
function InventoryPoC.ensure_fields(state)
    if type(state.next_instance_seq) ~= "number" then
        state.next_instance_seq = 0
    end
    local seen = {}
    local loadout, c1 = normalize_list(state.loadout, seen)
    local extras, kept, used = {}, {}, {}
    for i = 1, #loadout do
        local it = loadout[i]
        if used[it.category] then
            extras[#extras + 1] = it
            c1 = true
        else
            used[it.category] = true
            kept[#kept + 1] = it
        end
    end
    loadout = kept
    local stash, c2 = normalize_list(state.stash, seen)
    for i = 1, #extras do
        stash[#stash + 1] = extras[i]
    end
    state.loadout = loadout
    state.stash = stash
    return state, (c1 or c2)
end

-- "stash", "loadout" or nil, and the item.
function InventoryPoC.where(state, key)
    local id = "w_" .. tostring(key)
    if type(state.loadout) == "table" then
        for i = 1, #state.loadout do
            if state.loadout[i].instance_id == id then
                return "loadout", state.loadout[i]
            end
        end
    end
    if type(state.stash) == "table" then
        for i = 1, #state.stash do
            if state.stash[i].instance_id == id then
                return "stash", state.stash[i]
            end
        end
    end
    return nil, nil
end

-- Everything the player has: catalog key -> { where = "stash" or "loadout", item = the piece }.
function InventoryPoC.index(state)
    local out = {}
    for i = 1, #state.stash do
        out[state.stash[i].metadata.key] = { where = "stash", item = state.stash[i] }
    end
    for i = 1, #state.loadout do
        out[state.loadout[i].metadata.key] = { where = "loadout", item = state.loadout[i] }
    end
    return out
end

-- The piece of the Loadout in the slot of a category ("weapon" when left out), or nil.
function InventoryPoC.equipped(state, category)
    category = category or "weapon"
    local list = type(state.loadout) == "table" and state.loadout or {}
    for i = 1, #list do
        if list[i].category == category then
            return list[i]
        end
    end
    return nil
end

local function owned_ids(state)
    local ids = {}
    local lists = { state.stash, state.loadout }
    for l = 1, 2 do
        if type(lists[l]) == "table" then
            for i = 1, #lists[l] do
                ids[lists[l][i].instance_id] = true
            end
        end
    end
    return ids
end

-- Catalog gear the player does not have: of one rarity (any when nil) and one category (weapons when nil).
function InventoryPoC.unowned(state, rarity_id, category)
    local ids = owned_ids(state)
    local out = {}
    local list = WeaponCatalog.of_category(category or "weapon")
    for i = 1, #list do
        local tpl = list[i]
        if (rarity_id == nil or tpl.rarity == rarity_id) and not ids["w_" .. tpl.key] then
            out[#out + 1] = tpl
        end
    end
    return out
end

-- How much gear the player has: of one category, or all of it.
function InventoryPoC.owned_count(state, category)
    local n = 0
    local lists = { state.stash, state.loadout }
    for l = 1, 2 do
        if type(lists[l]) == "table" then
            for i = 1, #lists[l] do
                if category == nil or lists[l][i].category == category then
                    n = n + 1
                end
            end
        end
    end
    return n
end

-- One drop roll. chances: a DROP_* table read as percent, divided by how rare the category is.
-- Returns true and the item, or false and "none" (bad luck) or "all_owned" (nothing left of that rarity).
function InventoryPoC.roll_drop(state, chances, category)
    local rarer = WeaponCatalog.category_meta(category).rarer
    local r = Rng.state_roll(state, 100 * rarer)
    local acc = 0
    for i = 1, #chances do
        acc = acc + chances[i].weight
        if r <= acc then
            local pool = InventoryPoC.unowned(state, chances[i].id, category)
            if #pool == 0 then
                return false, "all_owned"
            end
            return InventoryPoC.grant(state, pool[Rng.state_roll(state, #pool)])
        end
    end
    return false, "none"
end

-- The chance of any drop from a table, in percent.
function InventoryPoC.drop_chance(chances)
    local n = 0
    for i = 1, #chances do
        n = n + chances[i].weight
    end
    return n
end

-- Puts a catalog weapon into its cabinet on the wall.
function InventoryPoC.grant(state, tpl)
    if type(tpl) ~= "table" then
        return false, "unknown weapon"
    end
    if InventoryPoC.where(state, tpl.key) then
        return false, "already_owned"
    end
    local item = InventoryPoC.make_item(tpl, nil)
    local ok, err = Foundation.add_to_stash(state, item)
    if not ok then
        return false, err
    end
    state.next_instance_seq = (state.next_instance_seq or 0) + 1
    return true, item
end

-- Random weapon drop among the weapons the player does not have yet.
-- weights: one of the DROP_* tables. Returns false, "all_owned" when nothing is left to find.
function InventoryPoC.roll_weapon_drop(state, weights)
    weights = weights or InventoryPoC.DROP_ANY
    local open, total = {}, 0
    for i = 1, #weights do
        local pool = InventoryPoC.unowned(state, weights[i].id)
        if #pool > 0 then
            open[#open + 1] = { pool = pool, weight = weights[i].weight }
            total = total + weights[i].weight
        end
    end
    if #open == 0 then
        return false, "all_owned"
    end
    local r = Rng.state_roll(state, total)
    local acc = 0
    local chosen = open[#open]
    for i = 1, #open do
        acc = acc + open[i].weight
        if r <= acc then
            chosen = open[i]
            break
        end
    end
    local tpl = chosen.pool[Rng.state_roll(state, #chosen.pool)]
    return InventoryPoC.grant(state, tpl)
end

-- One-click equip: what was in the slot of that category goes back to its cabinet.
function InventoryPoC.equip_into_loadout(state, instance_id)
    local valid, err = Foundation.validate_state(state)
    if not valid then
        return false, err
    end
    local item = InventoryPoC.find_item(state, instance_id)
    if not item then
        return false, "item not found"
    end
    local old_item = InventoryPoC.equipped(state, item.category)
    if old_item then
        if old_item.instance_id == instance_id then
            return true, nil
        end
        local ok_ret, ret_err = Foundation.move_loadout_to_stash(state, old_item.instance_id)
        if not ok_ret then
            return false, ret_err
        end
    end
    return Foundation.move_stash_to_loadout(state, instance_id)
end

-- v0.8.0 saves may still hold unspent roulette spins: turn each into a drop.
function InventoryPoC.convert_pending_rolls(state)
    local converted = 0
    while (state.pending_rolls or 0) > 0 do
        local ok = InventoryPoC.roll_weapon_drop(state, InventoryPoC.DROP_ANY)
        if not ok then
            break
        end
        state.pending_rolls = state.pending_rolls - 1
        converted = converted + 1
    end
    state.pending_rolls = 0
    return converted
end

-- How much harder this weapon hits than a Common one.
function InventoryPoC.damage_multiplier(item)
    if type(item) ~= "table" then
        return 1
    end
    local tpl = WeaponCatalog.find_exact(item.base_item_id)
    if not tpl then
        return 1
    end
    return tpl.power
end

function InventoryPoC.get_sprite_id(item)
    if type(item) == "table" and type(item.metadata) == "table" and type(item.metadata.sprite) == "string" then
        return item.metadata.sprite
    end
    local tpl = WeaponCatalog.find_by_base_id(type(item) == "table" and item.base_item_id or "")
    return tpl.sprite
end

function InventoryPoC.get_display_name(item)
    if type(item) == "table" and type(item.metadata) == "table" and type(item.metadata.name) == "string" then
        return item.metadata.name
    end
    local tpl = WeaponCatalog.find_by_base_id(type(item) == "table" and item.base_item_id or "")
    return tpl.name
end

function InventoryPoC.find_item(state, instance_id)
    local lists = { state.stash, state.loadout }
    for l = 1, #lists do
        local list = lists[l]
        if type(list) == "table" then
            for i = 1, #list do
                if type(list[i]) == "table" and list[i].instance_id == instance_id then
                    return list[i]
                end
            end
        end
    end
    return nil
end

function InventoryPoC.format_item(item)
    if type(item) ~= "table" then
        return "none"
    end
    local rm = WeaponCatalog.rarity_meta(item.rarity)
    return InventoryPoC.get_display_name(item) .. " [" .. rm.short .. "]"
end

return InventoryPoC
