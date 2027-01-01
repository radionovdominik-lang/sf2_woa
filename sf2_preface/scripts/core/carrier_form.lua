-- carrier_form_rule: behaviour rule with target = "player" attached to every
-- Preface battle (v3.0 §3, §5).  The change_form request is a Lua handle and
-- is kept only in these locals, never in sf2.state or self.state.
local sf2 = require("sf2")
local loot = require("core.loot")
local audit = require("core.audit")

local M = {}
local handles = {}
local pending_form = nil
local pending_arch = 0
local applied_arch = 0
local form_failed = false
local round_desired = 0

function M.set_handles(list) handles = list end

local function desired_arch()
    local uid = sf2.state.get("equipped_uid")
    if uid == 0 then return 1 end
    local rec = loot.equipped_record(true)
    if rec then return rec.arch end
    return 1
end

local function on_fight_begin(self, fighter, event)
    pending_form = nil
    pending_arch = 0
    -- The fight is registered with `player = fighter_handles[arch]`, so the
    -- chosen carrier is already the temporary player character before round 1.
    -- Round 1 is therefore correct from the first frame and later rounds keep
    -- that same fight.player template.  applied_arch records this fact; the
    -- on_tick path below remains available only if a desired form ever differs.
    applied_arch = desired_arch()
    round_desired = applied_arch
    form_failed = false
    audit.log("CARRIER fight_begin: preset fight.player arch=" .. tostring(applied_arch)
        .. " pending=nil form_failed=false")
end

local function on_round_begin(self, fighter, event)
    local progress = sf2.state.get("fight_progress")
    fighter:set_control_blocked("ranged", progress < 5)
    fighter:set_control_blocked("magic", progress < 6)
    audit.log("GATE round=" .. tostring(event.round) .. " fight_progress=" .. tostring(progress)
        .. " ranged_blocked=" .. tostring(progress < 5) .. " magic_blocked=" .. tostring(progress < 6))
    -- Runtime finding 2027-01-01: fighter:change_form called from
    -- on_round_begin returns failed immediately with
    -- "Fighter is not available for a form change."  The round is not yet
    -- available there.  The official example calls it from on_tick, so the
    -- request is now made from the first active tick (after this callback).
    round_desired = desired_arch()
    pending_form = nil
    pending_arch = 0
end

local function on_tick(self, fighter, event)
    if pending_form ~= nil then
        local status = pending_form.status
        if status == "applied" then
            applied_arch = pending_arch
            audit.log("CHANGE_FORM applied arch=" .. tostring(applied_arch) .. " frame=" .. tostring(event.frame))
            pending_form = nil
            pending_arch = 0
        elseif status == "failed" then
            local err = tostring(pending_form.error)
            audit.warn("CHANGE_FORM failed arch=" .. tostring(pending_arch) .. " error=" .. err)
            sf2.log.warn("[SF2P] change_form failed: " .. err)
            pending_form = nil
            pending_arch = 0
            form_failed = true
        end
    end
    if pending_form == nil and not form_failed then
        if round_desired == 0 then round_desired = desired_arch() end
        if applied_arch ~= round_desired then
            pending_arch = round_desired
            pending_form = fighter:change_form(handles[pending_arch])
            audit.log("CHANGE_FORM requested from on_tick arch=" .. tostring(pending_arch)
                .. " handle=" .. tostring(handles[pending_arch]) .. " frame=" .. tostring(event.frame)
                .. " status=" .. tostring(pending_form and pending_form.status))
        end
    end
end

M.behavior = {
    on_fight_begin = on_fight_begin,
    on_round_begin = on_round_begin,
    on_tick = on_tick,
}

return M
