-- Shadow Fight 2: Preface — v0.2.0 full campaign combat.
-- Full campaign combat: 12 story fights + optional a0 Dojo sparring.
local sf2 = require("sf2")
local audit = require("core.audit")
local State = require("core.state")
local loot = require("core.loot")
local flow = require("core.flow")
local hooks = require("core.combat_hooks")
local carrier = require("core.carrier_form")
local achievements = require("core.achievements")
local W = require("data.weapons")
local CAMPAIGN = require("data.campaign")

audit.log("BOOT sf2_preface v0.2.0 (full campaign combat) mod.id=" .. tostring(sf2.mod and sf2.mod.id))
State.register()
audit.log("STATE registered version=1 fields=" .. tostring(State.field_count())
    .. " (38 scalar fields: 18 base + 20 gem counters)")

-- ---------------------------------------------------------------------------
-- Seven carriers registered while loading (v3.0 §3).  No shop listing exists.
-- ---------------------------------------------------------------------------
local item_handles = {}
for _, w in ipairs(W.weapons) do
    local handle = sf2.items.register {
        category = "weapon", id = w.key,
        display_name = sf2.text.get("item." .. w.key),
        icon = sf2.assets.sprite(w.icon),
        model = sf2.assets.model(w.model),
        subtype = w.subtype,
    }
    item_handles[w.idx] = handle
    audit.log("ITEM registered " .. w.key .. " category=weapon subtype=" .. w.subtype
        .. " icon=" .. w.icon .. " model=" .. w.model
        .. " exists.icon=" .. tostring(sf2.assets.exists(w.icon))
        .. " exists.model=" .. tostring(sf2.assets.exists(w.model)))
end
local ranged_handle = sf2.items.register {
    category = "ranged", id = W.ranged.key,
    display_name = sf2.text.get("item." .. W.ranged.key),
    icon = sf2.assets.sprite(W.ranged.icon), model = sf2.assets.model(W.ranged.model),
    subtype = W.ranged.subtype,
}
audit.log("ITEM registered " .. W.ranged.key .. " category=ranged subtype=" .. W.ranged.subtype)
local magic_handle = sf2.items.register {
    category = "magic", id = W.magic.key,
    display_name = sf2.text.get("item." .. W.magic.key),
    icon = sf2.assets.sprite(W.magic.icon), model = sf2.assets.model(W.magic.model),
    subtype = W.magic.subtype,
}
audit.log("ITEM registered " .. W.magic.key .. " category=magic subtype=" .. W.magic.subtype)

-- Five carrier templates.  items replaces the parent list, so every template
-- lists armor, helm, its weapon, ranged and magic in full; skeleton is set.
local default_fighter = sf2.fighters.get("core:warrior-templates/default")
local armor = sf2.items.get(W.armor)
local helm = sf2.items.get(W.helm)
local fighter_handles = {}
for _, w in ipairs(W.weapons) do
    local id = "preface_fighter_" .. w.slug
    fighter_handles[w.idx] = sf2.fighters.register {
        id = id, fighter = default_fighter, tactic = "Standard", skeleton = W.skeleton,
        -- Explicit level/name/avatar are required for a visible temporary player.
        level = 1,
        first_name = sf2.text.get("speaker.stranger"),
        avatar = sf2.assets.sprite("sprites/portrait_stranger"),
        items = { armor, helm, item_handles[w.idx], ranged_handle, magic_handle },
    }
    audit.log("FIGHTER registered id=" .. id .. " parent=core:warrior-templates/default tactic=Standard skeleton=" .. W.skeleton
        .. " items=5(armor_leather,helm_light,weapon,ranged,magic) level=1 first_name=speaker.stranger avatar=sprites/portrait_stranger")
end
carrier.set_handles(fighter_handles)

-- ---------------------------------------------------------------------------
-- All fights: 12 story steps + a0_sparring, hidden from the native map.
-- The working temporary-player path is mode on_prepare -> EncounterPlan.player
-- (the same documented mechanism used by freelancer_foundation).
-- ---------------------------------------------------------------------------
local campaign_battles = {}
local campaign_fight_ids = {}

local function ai_text(ai)
    local parts = {}
    for k, v in pairs(ai or {}) do parts[#parts + 1] = tostring(k) .. "=" .. tostring(v) end
    table.sort(parts)
    return table.concat(parts, ",")
end

local function register_campaign_fight(meta)
    local code = meta.code
    local rules = {
        { kind = "behavior", behavior = carrier.behavior, target = "player" },
        { kind = "behavior", behavior = hooks.behavior(), target = "player" },
        -- Opponent-side behavior: tutorial/campaign opening break.
        { kind = "behavior", behavior = hooks.opponent_mercy_behavior(), target = "opponent" },
    }
    if meta.hot_ground then
        -- a3_f3 Sora.  Must be on the player and use round state `carry`.
        rules[#rules + 1] = { kind = "behavior", behavior = hooks.sora_hot_ground_behavior(), target = "player" }
    end
    local battle = sf2.battles.register {
        id = code, page = sf2.map.get("core:zones/zone_1"), type = "story",
        title = sf2.text.get(meta.title_key),
        description = sf2.text.get(meta.desc_key),
        location = meta.location,
        music = sf2.assets.audio("core:gamedata/music/fight6_sparring"),
        fights = {
            {
                rounds = meta.rounds, round_time = meta.round_time,
                opponents = {
                    {
                        fighter = "core:warrior-templates/default", level = meta.level, tactic = "Standard",
                        skeleton = W.skeleton,
                        items = { armor, helm, item_handles[meta.weapon_idx] },
                        first_name = sf2.text.get(meta.name_key),
                        avatar = sf2.assets.sprite(meta.portrait),
                    },
                },
                rules = rules,
            },
        },
    }
    local fight = battle.fights[1]
    campaign_battles[code] = fight
    campaign_fight_ids[code] = sf2.mod.id .. ":fights/" .. code .. "_1"

    local prepared_mode = sf2.modes.register {
        id = "sf2_preface_" .. code .. "_mode",
        fights = { fight },
        repeatable = true,
        reset_on_loss = true,
        on_prepare = function(request, event)
            local arch = flow.desired_arch()
            local chosen = fighter_handles[arch] or fighter_handles[1]
            audit.log("PREPARE_MODE " .. code .. " player_arch=" .. tostring(arch)
                .. " player=" .. tostring(W.weapons[arch].slug) .. " handle=" .. tostring(chosen)
                .. " equipped_uid=" .. tostring(sf2.state.get("equipped_uid"))
                .. " progress=" .. tostring(sf2.state.get("fight_progress"))
                .. " round_time=" .. tostring(meta.round_time))
            return { player = chosen, round_time = meta.round_time }
        end,
    }
    audit.log("MODE registered sf2_preface_" .. code .. "_mode fights=1 repeatable=true reset_on_loss=true on_prepare=dynamic_player")
    audit.log("BATTLE registered " .. code .. " story page=core:zones/zone_1 opponent_level=" .. tostring(meta.level)
        .. " rounds=" .. tostring(meta.rounds) .. " round_time=" .. tostring(meta.round_time)
        .. " location=" .. tostring(meta.location) .. " rules=carrier_form+combat_hooks+tutorial_mercy"
        .. (meta.hot_ground and "+sora_hot_ground" or "") .. " rewards=own_state_only"
        .. " fight_id=" .. campaign_fight_ids[code])
end

for _, meta in ipairs(CAMPAIGN.list) do register_campaign_fight(meta) end
flow.register_fights(campaign_battles, campaign_fight_ids)
local function bind_before_fight(code)
    return function(request)
        return flow.before_fight(request, code)
    end
end
for _, meta in ipairs(CAMPAIGN.list) do
    sf2.story.before_fight(campaign_battles[meta.code], bind_before_fight(meta.code))
end

-- Global fight plan (documented fields).  A mode-specific on_prepare also
-- exists for player/round_time in this Eclipse build; both are harmless when
-- the engine merges them and keep the intended values explicit.
sf2.battles.on_prepare(function(fight)
    local code = flow.code_for_fight(fight.id)
    if not code then return nil end
    local meta = CAMPAIGN.by_code[code]
    if not meta then return nil end
    local ai = {}
    for k, v in pairs(meta.ai_add or {}) do ai[k] = v end
    audit.log("PREPARE " .. code .. " strength=" .. tostring(meta.strength)
        .. " ai_add={" .. ai_text(ai) .. "} round_time=" .. tostring(meta.round_time) .. " preview=" .. tostring(fight.preview))
    return { strength = meta.strength, ai_add = ai, round_time = meta.round_time }
end)

-- Own replacement screen for guaranteed story weapons at 12/12.
flow.replacement_handler = function(records, rec)
    local view = require("ui.replacement_view")
    return view.open(records, rec, flow)
end

-- Entry button lives in the ORIGINAL dojo screen, not on the story map.
local preface_dojo_button = sf2.ui.dojo_button {
    id = "preface_entry",
    image = sf2.assets.sprite("sprites/btn_preface_entry"),
}
audit.log("DOJO button registered name=" .. tostring(preface_dojo_button) .. " image=sprites/btn_preface_entry")

-- ---------------------------------------------------------------------------
-- Story events and lifecycle hooks.
-- ---------------------------------------------------------------------------
sf2.story.on("session", function()
    audit.log("EVENT session")
    flow.on_session()
    loot.reconcile()
    achievements.refresh_progress()
    -- Remove the old map entry saved by the first builds; entry is Dojo-only.
    local hidden = sf2.map.hide_button("preface_entry")
    audit.log("MAP hide_button(old preface_entry) -> " .. tostring(hidden))
    flow.resume_if_needed()
end)

sf2.story.on("scene_enter", function(event)
    audit.log("EVENT scene_enter scene=" .. tostring(event.scene))
    flow.on_scene_enter(event.scene)
end)

sf2.story.on("dojo_button", function(event)
    if event.button == preface_dojo_button then
        audit.log("EVENT dojo_button " .. tostring(event.button) .. " -> open scroll menu")
        require("ui.scroll_menu").open()
    end
end)

sf2.story.on("fight_end", function(event)
    local code = flow.code_for_fight(event.fight)
    if code then flow.on_fight_end(event, code) end
end)

sf2.story.on("fight_start", function(event)
    local code = flow.code_for_fight(event.fight)
    if code then
        audit.log("EVENT fight_start code=" .. tostring(code) .. " fight=" .. tostring(event.fight) .. " battle=" .. tostring(event.battle))
    end
end)

-- Eagerly require every UI module while the entrypoint is still running so
-- localization handles are cached inside the registration transaction.
require("ui.scroll_menu")
require("ui.map_view")
require("ui.dojo_view")
require("ui.inventory_view")
require("ui.gem_forge_view")
require("ui.achievements_view")
require("ui.replacement_view")
require("ui.dev_view")

audit.log("READY sf2_preface: state=38 fields, items=7, fighters=5, battles=13 (12 story + a0_sparring), modes=13, prepare=1, handlers=8")
