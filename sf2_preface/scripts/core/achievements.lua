-- Own achievement masks.  Condition bits are only ever raised; rewards are
-- paid solely by claim() from the CLAIM button (v3.0 §4, §11).
local sf2 = require("sf2")
local list = require("data.achievements")
local audit = require("core.audit")

local M = { list = list }

function M.bit(idx) return 2 ^ idx end
function M.unlocked(idx)
    return bit32.band(sf2.state.get("ach_unlocked_mask"), 2 ^ idx) ~= 0
end
function M.claimed(idx)
    return bit32.band(sf2.state.get("ach_claimed_mask"), 2 ^ idx) ~= 0
end

function M.unlock(idx)
    local bit = 2 ^ idx
    local mask = sf2.state.get("ach_unlocked_mask")
    if bit32.band(mask, bit) ~= 0 then return false end
    sf2.state.set { ach_unlocked_mask = bit32.bor(mask, bit) }
    audit.log("ACH unlock bit=" .. tostring(idx) .. " mask=" .. tostring(sf2.state.get("ach_unlocked_mask")))
    return true
end

-- Raise progress-derived condition bits in one write.
function M.refresh_progress()
    local p = sf2.state.get("fight_progress")
    local mask = sf2.state.get("ach_unlocked_mask")
    local new = mask
    if p >= 3 then new = bit32.bor(new, M.bit(2)) end
    if p >= 6 then new = bit32.bor(new, M.bit(5)) end
    if p >= 12 then new = bit32.bor(new, M.bit(8)) end
    if new ~= mask then
        sf2.state.set { ach_unlocked_mask = new }
        audit.log("ACH progress unlock mask=" .. tostring(new) .. " progress=" .. tostring(p))
    end
end

function M.claim(idx)
    if not M.unlocked(idx) then return false, "locked" end
    if M.claimed(idx) then return false, "claimed" end
    local entry = list[idx + 1]
    if not entry then return false, "bad" end
    local mask = sf2.state.get("ach_claimed_mask")
    local payload = { ach_claimed_mask = bit32.bor(mask, 2 ^ idx) }
    if entry.coins then
        payload.preface_coins = sf2.state.get("preface_coins") + entry.coins
    end
    if entry.gems then
        for field, delta in pairs(entry.gems) do
            payload[field] = sf2.state.get(field) + delta
        end
    end
    if entry.mark then payload.mark_of_preface = true end
    sf2.state.set(payload)
    audit.log("ACH CLAIM bit=" .. tostring(idx) .. " id=" .. entry.id
        .. " coins=" .. tostring(sf2.state.get("preface_coins"))
        .. " claimed_mask=" .. tostring(sf2.state.get("ach_claimed_mask")))
    return true, entry
end

return M
