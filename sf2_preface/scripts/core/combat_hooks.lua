-- Player combat behavior for the Preface spike: relative damage model, gems,
-- affixes and Resonance Patterns (v3.0 §6, §8).  All timers live in the
-- behavior's round state; only stat_combos_triggered may be written to
-- sf2.state.  stats only; no sf2.state timers.
local sf2 = require("sf2")
local loot = require("core.loot")
local combos = require("core.combos")
local audit = require("core.audit")

local M = {}
local pending_probe = nil

-- First-fight tutorial grace (live feedback 2026-01-02).  The very first
-- a1_f1 attempt uses the fixed level-1 starter blade and has no earned affix
-- bonuses yet; third-party difficulty plans can also make Ren Very Hard.
-- Until the first win only, soften both sides and give the player a short
-- opening after each round bell.  After fight_progress reaches 1 this mercy
-- is disabled; all real gem/affix/pattern rules then run unchanged.
-- 02.01 second live pass: x1.60 was eaten almost entirely by DE128 Very Hard
-- (strength 2.904 makes the opponent take ~0.59x damage).  The first build
-- also skipped unarmed hits before applying mercy, and the log had zero
-- DMG_DEALING_MERCY entries.  Mercy now covers EVERY outgoing hit kind and is
-- large enough to finish inside the timer.
-- Full-campaign accessibility tuning (provisional): DE128 Very Hard applies
-- strength~2.9 to every story fight, so the same assistance now lasts for all
-- first-clear progression (progress < 12).  With earned gear the outgoing
-- assist is x2.0 on top of total_bonus and incoming is x0.60; without gear
-- (the first fight) the stronger x3.00 / x0.50 values remain.
local MERCY_OUTGOING = 3.00
local MERCY_INCOMING = 0.50
local MERCY_OUTGOING_GEAR = 2.00
local MERCY_INCOMING_GEAR = 0.60
local MERCY_AI_HOLD_FRAMES = 240

local function tutorial_mercy_active()
    return sf2.state.get("fight_progress") < 12
end

-- Live Eclipse 1.2.5 omits event.frame on several combat callbacks (the audit
-- logs printed frame=nil).  Pattern timers therefore use our own frame clock
-- from on_tick; if a future build supplies event.frame, that value wins.
local function frame_of(self, event)
    local f = event and event.frame
    if type(f) == "number" then return f end
    return (self.state and self.state.now) or 0
end

-- The per-pattern tables in v3.0 use multiplication by pattern_tier.  A
-- separate T1..T4 coefficient list is also present; applying both would
-- double-scale.  The explicit per-pattern formula is followed here (for T1
-- the coefficient is 1.00 either way).  This discrepancy is in the report.
local function scaled(tier, base) return base * tier end

local function record_trigger(fighter, id, idx_bit, frame)
    local cur = sf2.state.get("stat_combos_triggered")
    local mask = sf2.state.get("ach_unlocked_mask")
    local newmask = bit32.bor(mask, 2 ^ 4) -- first_combo
    if idx_bit then newmask = bit32.bor(newmask, 2 ^ idx_bit) end
    local payload = { stat_combos_triggered = cur + 1 }
    if newmask ~= mask then payload.ach_unlocked_mask = newmask end
    sf2.state.set(payload)
    audit.log("COMBO_TRIGGER id=" .. tostring(id) .. " frame=" .. tostring(frame)
        .. " stat_combos_triggered=" .. tostring(cur + 1) .. " ach_unlocked_mask=" .. tostring(newmask))
end

local function reset_round(self)
    local s = self.state
    s.combo = 0; s.pulse_ready = 0; s.pulse_spent = 0
    s.weakness_until = -1; s.bleed_left = 0; s.bleed_next = 0; s.bleed_tier = 0
    s.silent_until = -1; s.silent_cd_until = -1
    s.broken_until = -1; s.broken_cd_until = -1
    s.shock_cd_until = -1; s.masters_counted = 0
    s.now = 0
end

function M.on_round_begin(self, fighter, event)
    reset_round(self)
    local rec = loot.equipped_record(true)
    if rec then
        local pat, tier = combos.active(rec)
        audit.log("ROUND_BEGIN frame=" .. tostring(event.frame) .. " arch=" .. tostring(rec.arch)
            .. " pattern=" .. (pat and pat.id or "none") .. " tier=" .. tostring(tier or 0)
            .. " combo=" .. tostring(self.state.combo))
    else
        audit.log("ROUND_BEGIN frame=" .. tostring(event.frame) .. " no equipped Preface weapon (blade form)")
    end
end

function M.on_combo_changed(self, fighter, event)
    self.state.combo = event.combo
    audit.log("COMBO_CHANGED last=" .. tostring(event.last_combo) .. " now=" .. tostring(event.combo)
        .. " frame=" .. tostring(event.frame))
    if event.combo < 4 then
        self.state.pulse_ready = 0
        self.state.pulse_spent = 0
    end
    if event.combo >= 4 then
        local rec = loot.equipped_record(true)
        if rec then
            local pat, tier = combos.active(rec)
            if pat and pat.id == "iron_pulse" and self.state.pulse_spent == 0 then
                self.state.pulse_ready = 1
                audit.log("IRON_PULSE armed at combo=" .. tostring(event.combo) .. " tier=" .. tostring(tier))
            end
        end
    end
end

function M.on_damage_dealing(self, fighter, event)
    -- This callback runs on the attacker.  In the live runtime event.target is
    -- absent here (unlike on_hit_pre_crit), so only reject an explicit "self".
    if event.target and event.target ~= "opponent" then return end
    local rec = loot.equipped_record(true)
    if not rec then
        -- Apply mercy BEFORE the attack-kind filter: the starter may be
        -- throwing unarmed hits (and the previous build logged none of them).
        if tutorial_mercy_active() then
            fighter:scale_outgoing_damage(MERCY_OUTGOING)
            audit.log(string.format("DMG_DEALING_MERCY frame=%s base=%.6f factor=%.2f weapon=%s unarmed=%s ranged=%s magic=%s blocked=%s (no earned weapon yet)",
                tostring(event.frame), event.damage or 0, MERCY_OUTGOING,
                tostring(event.weapon), tostring(event.unarmed), tostring(event.ranged), tostring(event.magic), tostring(event.blocked)))
        end
        return
    end
    -- Do not require event.weapon: live on_damage_dealt showed its kind flags
    -- as nil for ordinary melee hits.  Only explicit ranged/magic are excluded.
    if event.ranged or event.magic then return end
    local calc = combos.calculate(rec, self.state.combo >= 1)
    local pat, tier = combos.active(rec)
    local frame = frame_of(self, event)
    local base = event.damage
    local snap = fighter:snapshot()
    local hp_before = (snap and snap.opponent) and snap.opponent.health or -1
    local assist = tutorial_mercy_active() and MERCY_OUTGOING_GEAR or 1
    local factor = (1 + calc.total_bonus) * assist
    fighter:scale_outgoing_damage(factor)
    local pattern_mult = 1
    local pattern_log = "none"
    if pat then
        local id = pat.id
        if id == "blood_moon" then
            if self.state.combo == 0 then
                self.state.weakness_until = frame + scaled(tier, 300)
                self.state.bleed_left = 3
                self.state.bleed_next = frame + 60
                self.state.bleed_tier = tier
                record_trigger(fighter, "blood_moon", nil, frame)
                audit.log("BLOOD_MOON trigger frame=" .. tostring(frame) .. " tier=" .. tostring(tier)
                    .. " weakness_until=" .. tostring(self.state.weakness_until)
                    .. " bleed=3x(-0.03*tier); first_tick_frame=" .. tostring(self.state.bleed_next))
            end
        elseif id == "broken_seal" and frame <= self.state.broken_until then
            fighter:scale_outgoing_damage(1.15)
            pattern_mult = pattern_mult * 1.15
            pattern_log = "broken_seal_x1.15"
        elseif id == "iron_pulse" and self.state.pulse_ready == 1 then
            fighter:scale_outgoing_damage(1.25)
            pattern_mult = pattern_mult * 1.25
            local heal = scaled(tier, 0.04)
            fighter:change_health(heal)
            self.state.pulse_ready = 0
            self.state.pulse_spent = 1
            record_trigger(fighter, "iron_pulse", nil, frame)
            pattern_log = "iron_pulse_x1.25_heal=" .. tostring(heal)
        elseif id == "masters_breath" then
            fighter:scale_outgoing_damage(1.20)
            pattern_mult = pattern_mult * 1.20
            pattern_log = "masters_breath_x1.20"
            if self.state.masters_counted == 0 then
                self.state.masters_counted = 1
                record_trigger(fighter, "masters_breath", 6, frame)
            end
        end
    end
    local predicted = base * factor * pattern_mult
    pending_probe = {
        frame = frame, base = base, total_bonus = calc.total_bonus, factor = factor,
        pattern_mult = pattern_mult, predicted = predicted, hp_before = hp_before,
        arch = rec.arch, rar = rec.rar, lvl = rec.lvl, qual = rec.qual,
        pattern = pat and pat.id or "none", tier = tier or 0,
    }
    audit.log(string.format(
         "DMG_DEALING frame=%d uid=%d arch=%d rar=%d lvl=%d qual=%d base=%.6f total_bonus=%.6f assist=%.2f factor=%.6f pattern=%s pattern_mult=%.4f predicted=%.6f hp_before=%.6f blocked=%s crit=%s combo_before=%d",
        frame, rec.uid, rec.arch, rec.rar, rec.lvl, rec.qual, base, calc.total_bonus, assist, factor,
        pattern_log, pattern_mult, predicted, hp_before, tostring(event.blocked), tostring(event.critical), self.state.combo))
end

function M.on_damage_dealt(self, fighter, event)
    if event.target and event.target ~= "opponent" then return end
    local actual = event.damage or 0
    if actual <= 0 then return end
    local rec = loot.equipped_record(true)
    if not rec then
        if tutorial_mercy_active() then
            local snap = fighter:snapshot()
            local hp_after = (snap and snap.opponent) and snap.opponent.health or -1
            audit.log(string.format("DMG_DEALT_MERCY frame=%s event.damage=%.6f opponent_health_after=%.6f weapon=%s unarmed=%s",
                tostring(event.frame), actual, hp_after, tostring(event.weapon), tostring(event.unarmed)))
        end
        return
    end
    local pat, tier = combos.active(rec)
    local frame = frame_of(self, event)
    -- Silent Step: heal and consume the window only on a real positive hit.
    if pat and pat.id == "silent_step" and frame <= self.state.silent_until then
        local heal = scaled(tier, 0.05)
        fighter:change_health(heal)
        self.state.silent_until = -1
        audit.log("SILENT_STEP consumed frame=" .. tostring(frame) .. " heal=" .. tostring(heal))
    end
    if event.ranged or event.magic then return end
    local calc = combos.calculate(rec, false)
    local snap = fighter:snapshot()
    local hp_after = (snap and snap.opponent) and snap.opponent.health or -1
    if pending_probe and pending_probe.frame == frame then
        audit.log(string.format(
            "DMG_DEALT frame=%d uid=%d event.damage=%.6f health_before=%.6f health_after=%.6f auto_health_loss=%.6f predicted=%.6f",
            frame, rec.uid, actual, pending_probe.hp_before, hp_after,
            pending_probe.hp_before - hp_after, pending_probe.predicted))
        pending_probe = nil
    else
        audit.log(string.format("DMG_DEALT frame=%d uid=%d event.damage=%.6f hp_after=%.6f (no matching probe)", frame, rec.uid, actual, hp_after))
    end
    if calc.jade > 0 then
        local heal = actual * calc.jade
        fighter:change_health(heal)
        audit.log(string.format("JADE heal=%.6f jade_bonus=%.6f from event.damage=%.6f", heal, calc.jade, actual))
    end
    if sf2.state.get("fight_progress") >= 6 and (calc.amber > 0 or calc.mgc > 0) then
        local gain = 0.12 * (1 + calc.amber + calc.mgc)
        fighter:add_magic_charge(gain)
        audit.log(string.format("MAGIC_CHARGE requested=%.6f amber_bonus=%.6f mgc_bonus=%.6f progress=%d",
            gain, calc.amber, calc.mgc, sf2.state.get("fight_progress")))
    end
end

function M.on_damage_resolving(self, fighter, event)
    local rec = loot.equipped_record(true)
    if not rec then
        if tutorial_mercy_active() and (event.damage or 0) > 0 then
            fighter:scale_incoming_damage(MERCY_INCOMING)
            audit.log(string.format("DMG_RESOLVING_MERCY frame=%s incoming=%.6f multiplier=%.2f resulting=%.6f",
                tostring(event.frame), event.damage or 0, MERCY_INCOMING, (event.damage or 0) * MERCY_INCOMING))
        end
        return
    end
    local calc = combos.calculate(rec, false)
    local pat, tier = combos.active(rec)
    local frame = frame_of(self, event)
    local mult = 1
    local sources = {}
    if event.blocked and calc.blk > 0 then
        local f = 1 - calc.blk
        fighter:scale_incoming_damage(f)
        mult = mult * f
        sources[#sources + 1] = string.format("BLK%.4f", calc.blk)
    end
    if pat then
        if pat.id == "blood_moon" and frame <= self.state.weakness_until then
            fighter:scale_incoming_damage(0.80)
            mult = mult * 0.80
            sources[#sources + 1] = "blood_moon_0.80"
        elseif pat.id == "broken_seal" and frame <= self.state.broken_until then
            fighter:scale_incoming_damage(0.80)
            mult = mult * 0.80
            sources[#sources + 1] = "broken_seal_0.80"
        elseif pat.id == "masters_breath" then
            fighter:scale_incoming_damage(0.82)
            mult = mult * 0.82
            sources[#sources + 1] = "masters_breath_0.82"
        end
    end
    if tutorial_mercy_active() and (event.damage or 0) > 0 then
        fighter:scale_incoming_damage(MERCY_INCOMING_GEAR)
        mult = mult * MERCY_INCOMING_GEAR
        sources[#sources + 1] = "campaign_assist_0.60"
    end
    if mult < 1 then
        audit.log(string.format("DMG_RESOLVING frame=%d incoming=%.6f multiplier=%.6f resulting=%.6f sources=%s blocked=%s",
            frame, event.damage or 0, mult, (event.damage or 0) * mult, table.concat(sources, "+"), tostring(event.blocked)))
    end
end

function M.on_hit_post_crit(self, fighter, event)
    if event.target ~= "opponent" then return end
    local rec = loot.equipped_record(true)
    if not rec then return end
    local calc = combos.calculate(rec, false)
    local pat, tier = combos.active(rec)
    local frame = frame_of(self, event)
    local crit = event.critical and true or false
    if pat and pat.id == "silent_step" and frame <= self.state.silent_until and not event.blocked then
        fighter:set_hit_critical(true)
        crit = true
        audit.log("SILENT_STEP critical applied frame=" .. tostring(frame) .. " tier=" .. tostring(tier))
    end
    if not event.blocked and not crit then
        local chance = math.min(0.45, calc.moonstone + calc.crt)
        if chance > 0 then
            local roll = math.random()
            local success = roll < chance
            audit.log(string.format("CRIT_ROLL frame=%d chance=%.6f roll=%.6f success=%s moonstone=%.6f crt=%.6f",
                frame, chance, roll, tostring(success), calc.moonstone, calc.crt))
            if success then
                fighter:set_hit_critical(true)
                crit = true
            end
        end
    end
    if pat and pat.id == "broken_seal" and event.blocked and frame >= self.state.broken_cd_until then
        self.state.broken_until = frame + scaled(tier, 180)
        self.state.broken_cd_until = frame + 300
        record_trigger(fighter, "broken_seal", nil, frame)
        audit.log("BROKEN_SEAL trigger frame=" .. tostring(frame) .. " until=" .. tostring(self.state.broken_until)
            .. " cd_until=" .. tostring(self.state.broken_cd_until))
    end
end

function M.on_post_hit(self, fighter, event)
    if event.target ~= "opponent" or not event.critical then return end
    local rec = loot.equipped_record(true)
    if not rec then return end
    local pat, tier = combos.active(rec)
    local frame = frame_of(self, event)
    if pat and pat.id == "masters_breath" and frame >= self.state.shock_cd_until then
        fighter:force_hit_shock { weapon_returns_after = 180 }
        self.state.shock_cd_until = frame + 720
        audit.log("MASTER_SHOCK frame=" .. tostring(frame) .. " weapon_returns_after=180 cd_until=" .. tostring(self.state.shock_cd_until))
    end
end

function M.on_block(self, fighter, event)
    local rec = loot.equipped_record(true)
    if not rec then return end
    local pat, tier = combos.active(rec)
    local frame = frame_of(self, event)
    if pat and pat.id == "silent_step" and frame >= self.state.silent_cd_until then
        self.state.silent_until = frame + scaled(tier, 180)
        self.state.silent_cd_until = frame + 360
        record_trigger(fighter, "silent_step", nil, frame)
        audit.log("SILENT_STEP trigger frame=" .. tostring(frame) .. " until=" .. tostring(self.state.silent_until)
            .. " cd_until=" .. tostring(self.state.silent_cd_until))
    end
end

-- During the first-win mercy only, a blocked hit becomes a clean hit.  This
-- is the documented on_hit_pre_crit use of fighter:set_hit_blocked(false);
-- it addresses Ren's overly defensive (high block/dodge from Very Hard AI).
function M.on_hit_pre_crit(self, fighter, event)
    if event.target == "opponent" and event.blocked and tutorial_mercy_active() then
        fighter:set_hit_blocked(false)
        audit.log("CAMPAIGN_ASSIST unblocked outgoing hit frame=" .. tostring(event.frame))
    end
end

function M.on_tick(self, fighter, event)
    local delta = event.delta_frames
    if type(delta) ~= "number" then delta = 1 end
    local frame = event.frame
    if type(frame) ~= "number" then frame = (self.state.now or 0) + delta end
    self.state.now = frame
    local left = self.state.bleed_left
    if left > 0 and frame >= self.state.bleed_next then
        local tier = self.state.bleed_tier
        local amount = -scaled(tier, 0.03)
        if fighter.opponent then
            fighter.opponent:change_health(amount)
            audit.log(string.format("BLEED_TICK frame=%d tier=%d damage=%.4f ticks_left_before=%d", frame, tier, amount, left))
        end
        left = left - 1
        self.state.bleed_left = left
        if left > 0 then self.state.bleed_next = self.state.bleed_next + 60 end
    end
end

function M.on_fight_begin(self, fighter, event)
    reset_round(self)
    audit.log("FIGHT_BEGIN frame=" .. tostring(event.frame))
end

function M.behavior()
    return {
        state = {
            lifetime = "round",
            fields = {
                combo = 0, pulse_ready = 0, pulse_spent = 0,
                weakness_until = -1, bleed_left = 0, bleed_next = 0, bleed_tier = 0,
                silent_until = -1, silent_cd_until = -1,
                broken_until = -1, broken_cd_until = -1,
                shock_cd_until = -1, masters_counted = 0,
                now = 0,
            },
        },
        on_fight_begin = M.on_fight_begin,
        on_round_begin = M.on_round_begin,
        on_tick = M.on_tick,
        on_combo_changed = M.on_combo_changed,
        on_damage_dealing = M.on_damage_dealing,
        on_damage_dealt = M.on_damage_dealt,
        on_damage_resolving = M.on_damage_resolving,
        on_hit_pre_crit = M.on_hit_pre_crit,
        on_hit_post_crit = M.on_hit_post_crit,
        on_post_hit = M.on_post_hit,
        on_block = M.on_block,
    }
end

-- A behavior on the OPPONENT, because fighter:set_ai_held only affects the
-- computer-controlled fighter it runs on (player behavior cannot hold it).
-- During provisional campaign assist (before the 12th story reward) each
-- opponent waits for the opening 240 frames of every round.
-- This is the readable on_tick example from reference/fighter.lua adapted to
-- a simple tick counter; it does not touch his health, positions or profile.
function M.opponent_mercy_behavior()
    return {
        state = { lifetime = "round", fields = { frames = 0, held = 0 } },
        on_tick = function(self, fighter, event)
            local n = (self.state.frames or 0) + 1
            self.state.frames = n
            if not tutorial_mercy_active() then
                if self.state.held == 1 then fighter:set_ai_held(false); self.state.held = 0 end
                return
            end
            if n == 1 then
                fighter:set_ai_held(true)
                self.state.held = 1
                audit.log("CAMPAIGN_ASSIST opponent AI held for " .. tostring(MERCY_AI_HOLD_FRAMES) .. " frames")
            elseif n == MERCY_AI_HOLD_FRAMES + 1 and self.state.held == 1 then
                fighter:set_ai_held(false)
                self.state.held = 0
                audit.log("CAMPAIGN_ASSIST opponent AI released at tick " .. tostring(n))
            end
        end,
    }
end

-- a3_f3 Sora, the Fractured: standing/grounded time burns 0.02 HP per 60
-- active frames.  While in one of the three airborne animations the carry
-- resets and no damage is dealt.  This is the exact behavior from section 8;
-- direct health loss is not attributed to the player (no Jade/MGC).
function M.sora_hot_ground_behavior()
    return {
        state = { lifetime = "round", fields = { carry = 0 } },
        on_round_begin = function(self, fighter, event)
            self.state.carry = 0
            audit.log("SORA_HOT_GROUND armed round=" .. tostring(event.round))
        end,
        on_tick = function(self, fighter, event)
            local snap = fighter:snapshot()
            if not snap or not snap.round_active then return end
            local a = snap.animation
            local airborne = a ~= nil and (a.name == "Jump" or a.name == "ThrowFall" or a.name == "PhysicalFall")
            if airborne then self.state.carry = 0; return end
            local delta = event.delta_frames
            if type(delta) ~= "number" then delta = 1 end
            self.state.carry = self.state.carry + delta
            while self.state.carry >= 60 do
                self.state.carry = self.state.carry - 60
                fighter:change_health(-0.02)
            end
        end,
    }
end

return M
