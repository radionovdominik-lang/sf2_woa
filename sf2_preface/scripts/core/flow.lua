-- Full Preface campaign flow (12 story fights + optional a0 sparring).
-- A single state machine covers pre/post dialogs, act screens, one-time
-- rewards, inventory-full handling, and dojo -> map -> fight launch.
local sf2 = require("sf2")
local codec = require("core.codec")
local loot = require("core.loot")
local audit = require("core.audit")
local achievements = require("core.achievements")
local STORY = require("data.story")
local CAMPAIGN = require("data.campaign")

local M = {}

M.fights = {}          -- fight code -> registered FightHandle
M.code_by_fight = {}   -- qualified runtime fight ID -> fight code
M.replacement_handler = nil

local pending_request = nil
local pending_code = nil
local active_seq = nil
local entry_ready_code = nil
local last_full_pending = nil
-- start_fight is only accepted on the map.  The entry UI lives in Dojo, so
-- remember the chosen code, open the map, then launch on scene_enter("map").
local current_scene = nil
local pending_launch_code = nil

function M.register_fights(by_code, ids_by_code)
    M.fights = by_code or {}
    M.code_by_fight = {}
    for code, fight in pairs(M.fights) do
        local qualified = ids_by_code and ids_by_code[code]
        if qualified then M.code_by_fight[qualified] = code end
    end
end

function M.code_for_fight(id)
    return id ~= nil and M.code_by_fight[id] or nil
end

function M.is_our_fight(id)
    return M.code_for_fight(id) ~= nil
end

-- Compatibility helpers for older callers/tests.
function M.is_a1_fight(id) return M.code_for_fight(id) == "a1_f1" end
function M.current_a1_fight() return M.fights["a1_f1"] end

-- Equipped archetype or the starter Blade (arch1) when nothing is equipped.
function M.desired_arch()
    local uid = sf2.state.get("equipped_uid")
    if uid == 0 then return 1 end
    local rec = loot.equipped_record(true)
    if rec then return rec.arch end
    return 1
end

local function speaker_key(role, fight)
    if role == "pupil" then
        if fight == "a3_f1" then return "speaker.kuro" end
        return "speaker.ren"
    elseif role == "guard" then
        local map = { a1_f2 = "daichi", a2_f2 = "baku", a3_f2 = "goro", a4_f1 = "tetsuo" }
        return "speaker." .. (map[fight] or "daichi")
    elseif role == "bandit" then
        return "speaker.hori"
    end
    return "speaker." .. role
end

-- Resolve every dialog and act-screen text handle during the registration
-- transaction.  sf2.text.get is rejected later from story/UI callbacks.
local TITLE_HANDLE, LINE_HANDLE = {}, {}
for _, row in ipairs(STORY.dialog) do
    local fight = string.match(row.key, "^([^%.]+)")
    TITLE_HANDLE[row.key] = sf2.text.get(speaker_key(row.speaker, fight))
    LINE_HANDLE[row.key] = sf2.text.get(row.key)
end
local ACT_HANDLE = {}
for _, a in ipairs(STORY.acts) do ACT_HANDLE[a.key] = sf2.text.get(a.key) end
local CONTINUE_HANDLE = sf2.text.get("ui.continue")

function M.build_dialog_steps(prefix)
    local steps = {}
    local dot_prefix = prefix .. "."
    for _, row in ipairs(STORY.dialog) do
        if string.sub(row.key, 1, #dot_prefix) == dot_prefix then
            local portrait = sf2.assets.sprite("sprites/portrait_" .. row.speaker)
            steps[#steps + 1] = {
                dialog = {
                    title = TITLE_HANDLE[row.key],
                    portrait = portrait,
                    lines = { { text = LINE_HANDLE[row.key] } },
                    button = CONTINUE_HANDLE,
                },
            }
        end
    end
    return steps
end

function M.build_act_steps(id)
    local handle = ACT_HANDLE[id]
    if not handle then return {} end
    return { { act_screen = { lines = { { text = handle, frames = 240 } } } } }
end

local function split_seq(id)
    if type(id) ~= "string" then return nil, nil end
    local code = id:match("^(.-)_pre$")
    if code and CAMPAIGN.by_code[code] then return "pre", code end
    code = id:match("^(.-)_post$")
    if code and CAMPAIGN.by_code[code] then return "post", code end
    if ACT_HANDLE[id] then return "act", id end
    return nil, nil
end

local function clear_dialog_state()
    sf2.state.set { dlg_id = "", dlg_pos = 1 }
end

-- Start (or resume) a saved-position sequence.  Returns true when accepted.
local function play(id, steps, reset_position)
    if active_seq ~= nil then
        audit.warn("play_sequence skipped: " .. tostring(active_seq) .. " is already active")
        return false
    end
    if reset_position then sf2.state.set { dlg_id = id, dlg_pos = 1 } end
    active_seq = id
    local ok = sf2.story.play_sequence {
        steps = steps,
        position = "dlg_pos",
        on_step = function(index)
            audit.log("SEQ_STEP id=" .. tostring(id) .. " index=" .. tostring(index)
                .. " dlg_pos=" .. tostring(sf2.state.get("dlg_pos")))
        end,
        on_complete = function()
            audit.log("SEQ_COMPLETE id=" .. tostring(id))
            clear_dialog_state()
            active_seq = nil
            M.on_sequence_complete(id)
        end,
        on_cancel = function()
            audit.log("SEQ_CANCEL id=" .. tostring(id) .. " dlg_pos=" .. tostring(sf2.state.get("dlg_pos")))
            active_seq = nil
            if pending_request ~= nil and sf2.story.fight_pending(pending_request) then
                sf2.story.cancel_fight(pending_request)
            end
            pending_request = nil
            pending_code = nil
        end,
    }
    if not ok then
        active_seq = nil
        audit.warn("play_sequence refused id=" .. tostring(id))
    end
    return ok
end
local play_sequence = play

-- Which next act-screen follows the last post dialog of an act?
local AFTER_POST = {
    a1_f3 = "a2.screen",
    a2_f3 = "a3.screen",
    a3_f3 = "a4.screen",
    a4_f3 = "epilogue",
}

-- After a completed pre dialog, resume the held entry or start a fresh one
-- after a restart (entry_ready_code lets the next before_fight pass).
function M.on_pre_complete(code)
    code = code or pending_code or "a1_f1"
    if pending_request ~= nil and pending_code == code and sf2.story.fight_pending(pending_request) then
        local req = pending_request
        pending_request, pending_code = nil, nil
        local accepted = sf2.story.resume_fight(req)
        audit.log("RESUME_FIGHT " .. tostring(code) .. " after pre accepted=" .. tostring(accepted))
        if accepted then return end
        sf2.story.cancel_fight(req)
    end
    entry_ready_code = code
    local started = sf2.story.start_fight(M.fights[code])
    audit.log("START_FIGHT after resumed pre code=" .. tostring(code) .. " accepted=" .. tostring(started))
    if not started then entry_ready_code = nil end
end

-- Backward-compatible name used by older diagnostics.
function M.on_pre_complete_a1() M.on_pre_complete("a1_f1") end

function M.on_sequence_complete(id)
    local kind, code = split_seq(id)
    if kind == "pre" then
        M.on_pre_complete(code)
    elseif kind == "post" then
        local next_act = AFTER_POST[code]
        if next_act then
            local ok = play_sequence(next_act, M.build_act_steps(next_act), true)
            audit.log("ACT sequence started id=" .. next_act .. " accepted=" .. tostring(ok))
        end
    elseif kind == "act" and id == "a1.screen" then
        -- The first act screen was a prelude before the a1_f1 pre dialog.
        -- The held request is still there in a normal flow; after a restart
        -- it is gone and the pre dialog alone prepares a fresh start.
        local fcode = "a1_f1"
        local ok
        if pending_request ~= nil and pending_code == fcode and sf2.story.fight_pending(pending_request) then
            ok = play_sequence(fcode .. "_pre", M.build_dialog_steps(fcode .. ".pre"), true)
        else
            pending_request, pending_code = nil, nil
            ok = play_sequence(fcode .. "_pre", M.build_dialog_steps(fcode .. ".pre"), true)
        end
        if not ok and pending_request ~= nil then
            sf2.story.cancel_fight(pending_request)
            pending_request, pending_code = nil, nil
        end
    end
end

-- One closure per registered fight; code is fixed by main.lua.
-- a0_sparring is optional practice: no story dialog and no state progress.
function M.before_fight(request, code)
    code = code or "a1_f1"
    audit.log("BEFORE_FIGHT code=" .. tostring(code) .. " progress=" .. tostring(sf2.state.get("fight_progress"))
        .. " dlg_id=" .. tostring(sf2.state.get("dlg_id"))
        .. " dlg_pos=" .. tostring(sf2.state.get("dlg_pos")))
    if code == "a0_sparring" then
        audit.log("BEFORE_FIGHT allow a0_sparring (practice, no rewards)")
        return true
    end
    local meta = CAMPAIGN.by_code[code]
    if not meta or meta.step == 0 then return true end
    local progress = sf2.state.get("fight_progress")
    if progress >= meta.step then
        audit.log("BEFORE_FIGHT skip pre: fight " .. code .. " already completed")
        return true
    end
    if meta.step > progress + 1 then
        audit.warn("BEFORE_FIGHT refused locked " .. code .. " step=" .. tostring(meta.step) .. " progress=" .. tostring(progress))
        return false
    end
    if entry_ready_code == code then
        entry_ready_code = nil
        audit.log("BEFORE_FIGHT allow " .. code .. " after completed pre")
        return true
    end
    pending_request, pending_code = request, code
    if active_seq ~= nil then
        audit.log("BEFORE_FIGHT " .. code .. " held: active_seq=" .. tostring(active_seq))
        return nil
    end
    -- Act I screen is a one-time prelude only on the very first entry.  It is
    -- reached through before_fight, so it cannot repeat after progress >= 1.
    if code == "a1_f1" and meta.step == 1 and progress == 0 and sf2.state.get("dlg_id") == "" then
        local ok = play_sequence("a1.screen", M.build_act_steps("a1.screen"), true)
        if not ok then
            pending_request, pending_code = nil, nil
            sf2.story.cancel_fight(request)
            return false
        end
        return nil
    end
    local id = code .. "_pre"
    local steps = M.build_dialog_steps(code .. ".pre")
    local ok = play_sequence(id, steps, true)
    if not ok then
        audit.warn("BEFORE_FIGHT cancel: pre sequence refused code=" .. tostring(code))
        pending_request, pending_code = nil, nil
        sf2.story.cancel_fight(request)
        return false
    end
    return nil
end

local function start_now(code, reason)
    local fight = M.fights[code]
    if not fight then
        audit.warn("start_fight: fight handle is not registered code=" .. tostring(code))
        return false
    end
    local ok = sf2.story.start_fight(fight)
    audit.log("START_FIGHT requested " .. tostring(code) .. " (" .. reason .. ") accepted=" .. tostring(ok)
        .. " player_arch=" .. tostring(M.desired_arch()))
    return ok
end

-- Called from sf2.ui.challenge.on_fight (map or Dojo).  start_fight needs the
-- map scene, so in Dojo remember code -> open_scene(map) -> scene_enter(map).
function M.request_fight(code)
    if not M.fights[code] then
        audit.warn("request_fight: unknown code=" .. tostring(code))
        return false
    end
    if current_scene == "map" then return start_now(code, "on map") end
    pending_launch_code = code
    audit.log("FIGHT launch deferred: code=" .. tostring(code) .. " scene=" .. tostring(current_scene)
        .. " -> sf2.world.open_scene(\"map\")")
    local accepted = sf2.world.open_scene("map")
    audit.log("NAVIGATE open_scene(\"map\") accepted=" .. tostring(accepted)
        .. " pending_launch=" .. tostring(pending_launch_code))
    if not accepted then pending_launch_code = nil; return false end
    return true
end

-- Compatibility for the a1_f1-only API.
function M.request_a1_fight() return M.request_fight("a1_f1") end

function M.on_session()
    pending_launch_code = nil
    current_scene = nil
    pending_request, pending_code = nil, nil
    entry_ready_code = nil
    last_full_pending = nil
    active_seq = nil
end

function M.on_scene_enter(scene)
    current_scene = scene
    if scene == "map" and pending_launch_code ~= nil then
        local code = pending_launch_code
        pending_launch_code = nil
        local ok = start_now(code, "deferred from dojo on scene_enter map")
        audit.log("FIGHT launch after navigation code=" .. tostring(code) .. " accepted=" .. tostring(ok))
        if ok then return end
    end
    if pending_launch_code ~= nil then return end
    if scene == "map" then M.resume_if_needed() end
end

function M.start_post(code)
    if active_seq ~= nil then
        audit.log("POST deferred code=" .. tostring(code) .. ": active_seq=" .. tostring(active_seq))
        return false
    end
    local id = code .. "_post"
    if sf2.state.get("dlg_id") ~= id then
        sf2.state.set { dlg_id = id, dlg_pos = 1 }
    end
    local steps = M.build_dialog_steps(code .. ".post")
    local ok = play_sequence(id, steps, false)
    audit.log("POST sequence started code=" .. tostring(code) .. " accepted=" .. tostring(ok))
    return ok
end

-- Build the one weapon instance for a story reward.  All random generation
-- uses the saved loot_rng stream; a1_f1 stays deterministic.
local function build_reward_weapon(code, meta, uid)
    local rw = meta.reward and meta.reward.weapon
    if not rw then return nil end
    if rw.kind == "a1_fixed" then
        return loot.make_a1_katana(uid)
    elseif rw.kind == "random_weights" then
        return loot.roll_weapon(rw.level, rw.weights, uid)
    elseif rw.kind == "fixed_rarity" then
        return loot.roll_story_weapon(rw.level, rw.rar, rw.slots, uid)
    end
    audit.warn("REWARD unknown weapon reward kind code=" .. tostring(code) .. " kind=" .. tostring(rw.kind))
    return nil
end

-- One atomic state.set for: progress, last_rewarded_step, coins (including
-- an optional full-inventory auto-sale), next_uid/inventory and gem counters.
-- `rec` non-nil is added unless already_present; consume_uid handles a random
-- drop that was generated and immediately auto-sold at 12/12.
local function award_into(records, rec, already_present, code, extra_coins, consume_uid)
    local meta = CAMPAIGN.by_code[code]
    local rw = meta.reward
    local progress = sf2.state.get("fight_progress")
    local last = sf2.state.get("last_rewarded_step")
    local mask = sf2.state.get("ach_unlocked_mask")
    local payload = {
        fight_progress = math.max(progress, meta.step),
        last_rewarded_step = math.max(last, meta.step),
        preface_coins = sf2.state.get("preface_coins") + rw.coins + (extra_coins or 0),
        dlg_id = code .. "_post",
        dlg_pos = 1,
    }
    if rec then
        if not already_present then records[#records + 1] = rec end
        payload.inv_weapons_str = codec.encode(records)
    end
    if rec or consume_uid then
        payload.next_uid = sf2.state.get("next_uid") + 1
    end
    if rw.gems then
        for field, delta in pairs(rw.gems) do
            payload[field] = sf2.state.get(field) + delta
        end
    end
    if code == "a1_f1" then payload.ach_unlocked_mask = bit32.bor(mask, 1) end
    sf2.state.set(payload)
    audit.log("REWARD " .. code .. " step=" .. tostring(meta.step)
        .. " uid=" .. tostring(rec and rec.uid or "-") .. " arch=" .. tostring(rec and rec.arch or "-")
        .. " rar=" .. tostring(rec and rec.rar or "-") .. " slots=" .. tostring(rec and rec.slots or "-")
        .. " lvl=" .. tostring(rec and rec.lvl or "-") .. " qual=" .. tostring(rec and rec.qual or "-")
        .. " affix=" .. tostring(rec and rec.affix or "-")
        .. " coins=" .. tostring(sf2.state.get("preface_coins"))
        .. " fight_progress=" .. tostring(sf2.state.get("fight_progress"))
        .. " last_rewarded_step=" .. tostring(sf2.state.get("last_rewarded_step"))
        .. " ach_unlocked_mask=" .. tostring(sf2.state.get("ach_unlocked_mask")))
    achievements.refresh_progress()
    audit.log("STATE_AFTER_REWARD " .. require("core.state").snapshot_text())
end

function M.on_fight_end(event, code)
    code = code or M.code_for_fight(event.fight)
    if not code then return end
    audit.log("FIGHT_END code=" .. tostring(code) .. " fight=" .. tostring(event.fight)
        .. " result=" .. tostring(event.result) .. " battle=" .. tostring(event.battle))
    if code == "a0_sparring" then
        audit.log("SPARRING_END result=" .. tostring(event.result) .. " rewards=none progress_unchanged=true")
        return
    end
    if event.result ~= "win" then return end
    local meta = CAMPAIGN.by_code[code]
    if not meta or meta.step == 0 then return end
    local progress = sf2.state.get("fight_progress")
    local last = sf2.state.get("last_rewarded_step")
    if last >= meta.step then
        audit.log("REWARD skipped " .. code .. ": replay/duplicate (last_rewarded_step=" .. tostring(last) .. ")")
        return
    end
    if meta.step > progress + 1 then
        audit.warn("REWARD refused out-of-order " .. code .. " step=" .. tostring(meta.step) .. " progress=" .. tostring(progress))
        return
    end
    local records = loot.read_records(true)
    local rec = build_reward_weapon(code, meta, sf2.state.get("next_uid"))
    local rw = meta.reward
    if rec and #records >= 12 then
        if rw.weapon.auto_sell_if_full then
            local payout = loot.salvage_value[rec.rar]
            audit.log("REWARD " .. code .. " inventory full 12/12: random drop uid=" .. tostring(rec.uid)
                .. " auto-salvaged for +" .. tostring(payout) .. " Coins")
            award_into(records, nil, false, code, payout, true)
            M.start_post(code)
            return
        end
        -- Guaranteed story weapons are never auto-salvaged: let the player
        -- choose a non-equipped, unlocked, non-last victim first.
        audit.log("REWARD " .. code .. " delayed: inventory full 12/12 (replacement screen) uid=" .. tostring(rec.uid))
        last_full_pending = { rec = rec, code = code }
        if M.replacement_handler then
            M.replacement_handler(records, rec)
        else
            sf2.log.warn("[SF2P] inventory full and no replacement handler registered")
        end
        return
    end
    award_into(records, rec, false, code, 0, rec ~= nil)
    M.start_post(code)
end

-- Replacement screen picked a victim.  Replaces in place and commits the
-- reward exactly once, adding the victim's salvage payout to the same set.
function M.complete_full_reward(records, rec, victim_uid)
    local pending = last_full_pending
    if not pending or pending.rec ~= rec then return false end
    local code = pending.code
    local meta = CAMPAIGN.by_code[code]
    if not meta or sf2.state.get("last_rewarded_step") >= meta.step then return false end
    local idx = codec.index_of(records, victim_uid)
    if not idx then return false end
    local victim = records[idx]
    if victim.uid == sf2.state.get("equipped_uid") or victim.locked == 1 or #records <= 1 then return false end
    local payout = loot.salvage_value[victim.rar]
    records[idx] = rec
    award_into(records, rec, true, code, payout, true) -- encoded with rec already in place
    audit.log("REWARD replacement code=" .. code .. " victim_uid=" .. tostring(victim_uid)
        .. " salvage_plus=" .. tostring(payout))
    last_full_pending = nil
    M.start_post(code)
    return true
end

-- Resume a cancelled/interrupted sequence after session or scene_enter.
function M.resume_if_needed()
    if active_seq ~= nil then return end
    local id = sf2.state.get("dlg_id")
    if id == "" or id == nil then return end
    local kind, code = split_seq(id)
    if kind == "pre" then
        local meta = CAMPAIGN.by_code[code]
        if not meta or sf2.state.get("fight_progress") >= meta.step then
            audit.warn("stale pre dialog after completed fight; clearing id=" .. tostring(id))
            clear_dialog_state()
            return
        end
        audit.log("RESUME sequence id=" .. id .. " dlg_pos=" .. tostring(sf2.state.get("dlg_pos")))
        play_sequence(id, M.build_dialog_steps(code .. ".pre"), false)
    elseif kind == "post" then
        audit.log("RESUME sequence id=" .. id .. " dlg_pos=" .. tostring(sf2.state.get("dlg_pos")))
        play_sequence(id, M.build_dialog_steps(code .. ".post"), false)
    elseif kind == "act" then
        if id == "a1.screen" and sf2.state.get("fight_progress") >= 1 then
            audit.warn("stale Act I screen after completed fight; clearing")
            clear_dialog_state()
            return
        end
        audit.log("RESUME sequence id=" .. id .. " dlg_pos=" .. tostring(sf2.state.get("dlg_pos")))
        play_sequence(id, M.build_act_steps(id), false)
    else
        audit.warn("unknown dlg_id=" .. tostring(id) .. "; clearing")
        clear_dialog_state()
    end
end

return M
