-- inv_weapons_str codec (v3.0 §4).  Decoding is deliberately pcall-free:
-- every record is split and validated field by field.  Bad records are
-- dropped, never trusted.  The caller can persist the cleaned string.
local sf2 = require("sf2")
local AFF = require("data.affixes")

local M = {}

local RARITY_SLOTS = {
    [1] = { [1] = true },
    [2] = { [1] = true, [2] = true },
    [3] = { [2] = true, [3] = true },
    [4] = { [3] = true, [4] = true },
    [5] = { [5] = true },
}
local AFFIX_COUNT = { [1] = 0, [2] = 1, [3] = 2, [4] = 3, [5] = 3 }

local function split(text, sep)
    local out, pos = {}, 1
    while true do
        local at = string.find(text, sep, pos, true)
        if not at then
            out[#out + 1] = string.sub(text, pos)
            return out
        end
        out[#out + 1] = string.sub(text, pos, at - 1)
        pos = at + 1
    end
end

local function uint(text)
    if type(text) ~= "string" or not string.match(text, "^%d+$") then return nil end
    local n = tonumber(text)
    if n == nil or n > 2147483647 then return nil end
    return math.floor(n)
end

M.split = split
M.rarity_slots = RARITY_SLOTS
M.affix_count = AFFIX_COUNT

-- Parse affix_code into a list of { code, value, token }.  Invalid -> nil.
function M.parse_affix(code, rar_idx, progress, quiet)
    local need = AFFIX_COUNT[rar_idx]
    if code == "-" then
        if need == 0 then return {} end
        return nil
    end
    if need == 0 then return nil end
    local parts = split(code, "|")
    if #parts ~= need then return nil end
    local seen, list = {}, {}
    for _, part in ipairs(parts) do
        local prefix, digits = string.match(part, "^(%a%a%a)(%d%d)$")
        if not prefix then return nil end
        local def = AFF.defs[prefix]
        if not def then return nil end
        if seen[prefix] then return nil end
        local value = tonumber(digits)
        if not value or value < def.min or value > def.max then return nil end
        if prefix == "MGC" and progress < 6 then return nil end
        seen[prefix] = true
        list[#list + 1] = { code = prefix, value = value, token = part }
    end
    return list
end

function M.format_affix(list)
    if #list == 0 then return "-" end
    local parts = {}
    for _, a in ipairs(list) do parts[#parts + 1] = a.token end
    return table.concat(parts, "|")
end

local function valid_gem(token, slots, index, count)
    if token == "0" then
        if index > slots then return true, count end
        return true, count
    end
    if index > slots then return false, count end
    local ch, tier = string.match(token, "^([rjaom])([1-4])$")
    if not ch then return false, count end
    if count + 1 > slots then return false, count end
    return true, count + 1
end

-- Returns records, invalid_count.  When quiet is not set, invalid records are
-- reported once per decode with sf2.log.warn, exactly as required by §4.
function M.decode(raw, progress, quiet)
    local records, invalid = {}, 0
    local function reject(why)
        invalid = invalid + 1
        if not quiet then sf2.log.warn("[SF2P] inventory record rejected: " .. why) end
    end
    if type(raw) ~= "string" then return records, 1 end
    if raw == "" then return records, 0 end
    if #raw > 1200 then
        reject("inv_weapons_str longer than 1200 characters")
        return records, invalid
    end
    local chunks = split(raw, ";")
    for _, rec in ipairs(chunks) do
        if rec == "" then
            reject("empty record")
        else
            local f = split(rec, ",")
            if #f ~= 13 then
                reject("expected 13 fields, got " .. tostring(#f))
            else
                local uid, arch, rar, lvl, qual = uint(f[1]), uint(f[2]), uint(f[3]), uint(f[4]), uint(f[5])
                local slots = uint(f[7])
                local locked = uint(f[13])
                local ok = uid ~= nil and uid >= 1 and arch ~= nil and arch >= 1 and arch <= 5
                    and rar ~= nil and rar >= 1 and rar <= 5 and lvl ~= nil and lvl >= 1 and lvl <= 20
                    and qual ~= nil and qual >= 95 and qual <= 105
                    and slots ~= nil and RARITY_SLOTS[rar][slots] and (locked == 0 or locked == 1)
                local affix_list
                if ok then
                    affix_list = M.parse_affix(f[6], rar, progress or 0, quiet)
                    ok = affix_list ~= nil
                end
                local g = {}
                local gem_count = 0
                if ok then
                    for i = 1, 5 do
                        local good
                        good, gem_count = valid_gem(f[7 + i], slots, i, gem_count)
                        if not good then ok = false break end
                        g[i] = f[7 + i]
                    end
                end
                if not ok then
                    reject("fields/ranges/enum outside the white list")
                elseif #records >= 12 then
                    reject("more than 12 records")
                else
                    records[#records + 1] = {
                        uid = uid, arch = arch, rar = rar, lvl = lvl, qual = qual,
                        affix = f[6], affix_list = affix_list, slots = slots,
                        g = g, locked = locked,
                    }
                end
            end
        end
    end
    return records, invalid
end

function M.encode(records)
    local out = {}
    for _, r in ipairs(records) do
        local g = r.g or {}
        out[#out + 1] = table.concat({
            tostring(r.uid), tostring(r.arch), tostring(r.rar), tostring(r.lvl), tostring(r.qual),
            r.affix, tostring(r.slots), g[1] or "0", g[2] or "0", g[3] or "0", g[4] or "0", g[5] or "0",
            tostring(r.locked),
        }, ",")
    end
    return table.concat(out, ";")
end

function M.find(records, uid)
    for _, r in ipairs(records) do if r.uid == uid then return r end end
    return nil
end

function M.index_of(records, uid)
    for i, r in ipairs(records) do if r.uid == uid then return i end end
    return nil
end

return M
