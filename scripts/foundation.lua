-- Freelancer-inspired mod for Project Eclipse 1.2.5
-- Phase 1 Foundation: campaign state schema, Stash/Loadout model, ItemInstance,
-- defeat handling, and safe serialization (no pcall, Luau 0.749 sandbox compatible).

local Foundation = {}

Foundation.SCHEMA_VERSION = 6

local function is_nonempty_string(value)
    return type(value) == "string" and value ~= ""
end

local function copy_shallow(tbl)
    local out = {}
    if type(tbl) == "table" then
        for k, v in pairs(tbl) do
            out[k] = v
        end
    end
    return out
end

-- Simple deterministic serializer for flat/nested Lua tables (strings, numbers, booleans, arrays, maps)
-- so stash/loadout/history can be persisted safely in sf2.state string fields.
local function escape_string(s)
    s = tostring(s)
    s = s:gsub("\\", "\\\\")
    s = s:gsub("\n", "\\n")
    s = s:gsub("\r", "\\r")
    s = s:gsub("\"", "\\\"")
    return "\"" .. s .. "\""
end

local function is_array(t)
    local count = 0
    for k, _ in pairs(t) do
        if type(k) ~= "number" or k < 1 or math.floor(k) ~= k then
            return false
        end
        count = count + 1
    end
    return count == #t
end

local function encode_value(v)
    local tv = type(v)
    if tv == "nil" then
        return "null"
    elseif tv == "boolean" then
        return v and "true" or "false"
    elseif tv == "number" then
        if v ~= v or v == math.huge or v == -math.huge then
            return "0"
        end
        return tostring(v)
    elseif tv == "string" then
        return escape_string(v)
    elseif tv == "table" then
        local parts = {}
        if is_array(v) then
            for i = 1, #v do
                table.insert(parts, encode_value(v[i]))
            end
            return "[" .. table.concat(parts, ",") .. "]"
        else
            local keys = {}
            for k, _ in pairs(v) do
                if type(k) == "string" then
                    table.insert(keys, k)
                end
            end
            table.sort(keys)
            for i = 1, #keys do
                local k = keys[i]
                table.insert(parts, escape_string(k) .. ":" .. encode_value(v[k]))
            end
            return "{" .. table.concat(parts, ",") .. "}"
        end
    end
    return "null"
end

function Foundation.encode_json(value)
    return encode_value(value)
end

-- Minimal JSON decoder for restoring saved stash/loadout/history tables.
function Foundation.decode_json(str)
    if type(str) ~= "string" or str == "" then
        return nil
    end

    local pos = 1
    local len = #str

    local function skip_ws()
        while pos <= len do
            local b = str:byte(pos)
            if b == 32 or b == 9 or b == 10 or b == 13 then
                pos = pos + 1
            else
                break
            end
        end
    end

    local parse_value

    local function parse_string()
        if str:byte(pos) ~= 34 then return nil end -- '"'
        pos = pos + 1
        local buf = {}
        while pos <= len do
            local ch = str:sub(pos, pos)
            if ch == "\"" then
                pos = pos + 1
                return table.concat(buf)
            elseif ch == "\\" then
                pos = pos + 1
                local esc = str:sub(pos, pos)
                if esc == "n" then
                    table.insert(buf, "\n")
                elseif esc == "r" then
                    table.insert(buf, "\r")
                elseif esc == "t" then
                    table.insert(buf, "\t")
                elseif esc == "\"" or esc == "\\" or esc == "/" then
                    table.insert(buf, esc)
                else
                    table.insert(buf, esc)
                end
                pos = pos + 1
            else
                table.insert(buf, ch)
                pos = pos + 1
            end
        end
        return nil
    end

    local function parse_number()
        local start = pos
        while pos <= len do
            local ch = str:sub(pos, pos)
            if ch:match("[%d%.eE%+%-]") then
                pos = pos + 1
            else
                break
            end
        end
        return tonumber(str:sub(start, pos - 1))
    end

    local function parse_array()
        pos = pos + 1 -- skip '['
        local arr = {}
        skip_ws()
        if str:sub(pos, pos) == "]" then
            pos = pos + 1
            return arr
        end
        while pos <= len do
            skip_ws()
            local val = parse_value()
            table.insert(arr, val)
            skip_ws()
            local sep = str:sub(pos, pos)
            if sep == "]" then
                pos = pos + 1
                return arr
            elseif sep == "," then
                pos = pos + 1
            else
                return nil
            end
        end
        return nil
    end

    local function parse_object()
        pos = pos + 1 -- skip '{'
        local obj = {}
        skip_ws()
        if str:sub(pos, pos) == "}" then
            pos = pos + 1
            return obj
        end
        while pos <= len do
            skip_ws()
            local key = parse_string()
            if key == nil then return nil end
            skip_ws()
            if str:sub(pos, pos) ~= ":" then return nil end
            pos = pos + 1
            skip_ws()
            obj[key] = parse_value()
            skip_ws()
            local sep = str:sub(pos, pos)
            if sep == "}" then
                pos = pos + 1
                return obj
            elseif sep == "," then
                pos = pos + 1
            else
                return nil
            end
        end
        return nil
    end

    parse_value = function()
        skip_ws()
        local ch = str:sub(pos, pos)
        if ch == "\"" then
            return parse_string()
        elseif ch == "{" then
            return parse_object()
        elseif ch == "[" then
            return parse_array()
        elseif str:sub(pos, pos + 3) == "true" then
            pos = pos + 4
            return true
        elseif str:sub(pos, pos + 4) == "false" then
            pos = pos + 5
            return false
        elseif str:sub(pos, pos + 3) == "null" then
            pos = pos + 4
            return nil
        elseif ch:match("[%d%-]") then
            return parse_number()
        end
        return nil
    end

    return parse_value()
end

function Foundation.new_state()
    return {
        schema_version = Foundation.SCHEMA_VERSION,
        status = "active",
        stage_index = 1,
        syndicate_index = 1,
        syndicates_in_stage = 3,
        money = 0,
        blood_crystals = 0,
        voucher_fragments = 0,
        fights_won = 0,
        fights_lost = 0,
        last_result = "",
        stash = {},
        loadout = {},
        reward_history = {},
    }
end

function Foundation.new_item_instance(base_item_id, instance_id, category, rarity, stat_snapshot, enchantment_data, metadata)
    if not is_nonempty_string(base_item_id) then
        return nil, "base_item_id must be a non-empty string"
    end
    if not is_nonempty_string(instance_id) then
        return nil, "instance_id must be a non-empty string"
    end
    if type(stat_snapshot) ~= "table" then
        stat_snapshot = {}
    end

    return {
        instance_id = instance_id,
        base_item_id = base_item_id,
        category = category or "weapon",
        rarity = rarity or "common",
        stat_snapshot = copy_shallow(stat_snapshot),
        enchantment_data = enchantment_data,
        metadata = copy_shallow(metadata),
    }, nil
end

function Foundation.validate_state(state)
    if type(state) ~= "table" then
        return false, "state must be a table"
    end
    if state.schema_version ~= Foundation.SCHEMA_VERSION then
        return false, "unsupported schema_version"
    end
    if type(state.stash) ~= "table" then
        return false, "stash must be a table"
    end
    if type(state.loadout) ~= "table" then
        return false, "loadout must be a table"
    end
    if type(state.money) ~= "number" or type(state.blood_crystals) ~= "number" then
        return false, "currency fields must be numeric"
    end
    return true, nil
end

function Foundation.migrate_state(state)
    if type(state) ~= "table" then
        return Foundation.new_state(), true
    end
    local migrated = false
    if state.schema_version == nil or state.schema_version < Foundation.SCHEMA_VERSION then
        state.schema_version = Foundation.SCHEMA_VERSION
        migrated = true
    end
    if type(state.stash) ~= "table" then state.stash = {}; migrated = true end
    if type(state.loadout) ~= "table" then state.loadout = {}; migrated = true end
    if type(state.reward_history) ~= "table" then state.reward_history = {}; migrated = true end
    if type(state.money) ~= "number" then state.money = 0; migrated = true end
    if type(state.blood_crystals) ~= "number" then state.blood_crystals = 0; migrated = true end
    if type(state.voucher_fragments) ~= "number" then state.voucher_fragments = 0; migrated = true end
    if type(state.fights_won) ~= "number" then state.fights_won = 0; migrated = true end
    if type(state.fights_lost) ~= "number" then state.fights_lost = 0; migrated = true end
    if type(state.last_result) ~= "string" then state.last_result = ""; migrated = true end
    return state, migrated
end

local function find_instance(list, instance_id)
    for index, item in ipairs(list) do
        if type(item) == "table" and item.instance_id == instance_id then
            return index, item
        end
    end
    return nil, nil
end

function Foundation.add_to_stash(state, item)
    local valid, err = Foundation.validate_state(state)
    if not valid then return false, err end
    if type(item) ~= "table" or not is_nonempty_string(item.instance_id) then
        return false, "invalid item instance"
    end
    if find_instance(state.stash, item.instance_id) or find_instance(state.loadout, item.instance_id) then
        return false, "duplicate instance_id"
    end
    table.insert(state.stash, item)
    return true, nil
end

function Foundation.move_stash_to_loadout(state, instance_id)
    local valid, err = Foundation.validate_state(state)
    if not valid then return false, err end
    local index, item = find_instance(state.stash, instance_id)
    if not index then return false, "item not found in stash" end
    if find_instance(state.loadout, instance_id) then
        return false, "duplicate instance in loadout"
    end
    table.remove(state.stash, index)
    table.insert(state.loadout, item)
    return true, nil
end

function Foundation.move_loadout_to_stash(state, instance_id)
    local valid, err = Foundation.validate_state(state)
    if not valid then return false, err end
    local index, item = find_instance(state.loadout, instance_id)
    if not index then return false, "item not found in loadout" end
    table.remove(state.loadout, index)
    table.insert(state.stash, item)
    return true, nil
end

-- Called when a fight ends with "loss" or "surrender".
-- Loadout is wiped; Stash is deliberately untouched.
function Foundation.on_player_defeat(state, fight_id, result_name)
    local valid, err = Foundation.validate_state(state)
    if not valid then return false, err end
    local lost_count = #state.loadout
    state.loadout = {}
    state.fights_lost = (state.fights_lost or 0) + 1
    state.last_result = result_name or "loss"
    table.insert(state.reward_history, {
        fight = fight_id or "",
        result = state.last_result,
        lost_items = lost_count,
    })
    -- Keep history bounded
    while #state.reward_history > 50 do
        table.remove(state.reward_history, 1)
    end
    return true, lost_count
end

function Foundation.on_player_victory(state, fight_id)
    local valid, err = Foundation.validate_state(state)
    if not valid then return false, err end
    state.fights_won = (state.fights_won or 0) + 1
    state.last_result = "win"
    table.insert(state.reward_history, {
        fight = fight_id or "",
        result = "win",
        lost_items = 0,
    })
    while #state.reward_history > 50 do
        table.remove(state.reward_history, 1)
    end
    return true, nil
end

function Foundation.initialize()
    return {
        schema_version = Foundation.SCHEMA_VERSION,
        initialized = true,
        state = Foundation.new_state(),
    }
end

return Foundation
