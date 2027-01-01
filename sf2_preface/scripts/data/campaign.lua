-- The full Preface campaign after the accepted a1_f1 architecture.
-- Data only: handles are resolved in main.lua while the mod loads.
--
-- round_time 300 and the a1_f1 Easy values are deliberate live-playtest
-- deviations (DE128 Very Hard otherwise overrides the first fight).  All
-- other strength/ai_add values are the totals from v3.0 section 8.
local campaign = {
    story_count = 12,
    order = {
        "a1_f1", "a1_f2", "a1_f3",
        "a2_f1", "a2_f2", "a2_f3",
        "a3_f1", "a3_f2", "a3_f3",
        "a4_f1", "a4_f2", "a4_f3",
    },
    list = {
        {
            code = "a1_f1", step = 1, act = 1, level = 1, rounds = 3, round_time = 300,
            strength = 0.35,
            ai_add = { block = -0.30, quick_attack = -0.40, counter_attack = -0.40, dodge = -0.40 },
            weapon_idx = 2, location = "core:locations/dojo",
            name_key = "speaker.ren", title_key = "battle.a1_f1.title", desc_key = "battle.a1_f1.desc",
            portrait = "sprites/portrait_pupil",
            reward = { coins = 60, weapon = { kind = "a1_fixed" } },
        },
        {
            code = "a1_f2", step = 2, act = 1, level = 2, rounds = 3, round_time = 300,
            strength = 0.95, ai_add = { block = 0.35, counter_attack = 0.10 },
            weapon_idx = 4, location = "core:locations/bamboo_grove",
            name_key = "speaker.daichi", title_key = "battle.a1_f2.title", desc_key = "battle.a1_f2.desc",
            portrait = "sprites/portrait_guard",
            reward = { coins = 90, weapon = { kind = "random_weights", level = 2, weights = { 65, 35, 0, 0, 0 }, auto_sell_if_full = true } },
        },
        {
            code = "a1_f3", step = 3, act = 1, level = 4, rounds = 3, round_time = 300,
            strength = 1.05, ai_add = { block = 0.25, dodge = 0.15, counter_attack = 0.20 },
            weapon_idx = 3, location = "core:locations/dojo",
            name_key = "speaker.sensei", title_key = "battle.a1_f3.title", desc_key = "battle.a1_f3.desc",
            portrait = "sprites/portrait_sensei",
            reward = { coins = 150, gems = { ruby_t1 = 3 } },
        },
        {
            code = "a2_f1", step = 4, act = 2, level = 5, rounds = 3, round_time = 300,
            strength = 1.05, ai_add = { quick_attack = 0.25, block = -0.10 },
            weapon_idx = 5, location = "core:locations/dock",
            name_key = "speaker.hori", title_key = "battle.a2_f1.title", desc_key = "battle.a2_f1.desc",
            portrait = "sprites/portrait_bandit",
            reward = { coins = 180, gems = { obsidian_t1 = 1, amber_t1 = 1 } },
        },
        {
            code = "a2_f2", step = 5, act = 2, level = 7, rounds = 3, round_time = 300,
            strength = 1.10, ai_add = { evade = 0.25, dodge_missiles = 0.20 },
            weapon_idx = 3, location = "core:locations/shades_ruins",
            name_key = "speaker.baku", title_key = "battle.a2_f2.title", desc_key = "battle.a2_f2.desc",
            portrait = "sprites/portrait_guard",
            reward = { coins = 220, gems = { jade_t1 = 1, moonstone_t1 = 1 } },
        },
        {
            code = "a2_f3", step = 6, act = 2, level = 9, rounds = 3, round_time = 300,
            strength = 1.20, ai_add = { quick_attack = 0.30, counter_attack = 0.25, dodge = 0.20 },
            weapon_idx = 2, location = "core:locations/sakura",
            name_key = "speaker.seiran", title_key = "battle.a2_f3.title", desc_key = "battle.a2_f3.desc",
            portrait = "sprites/portrait_seiran",
            reward = { coins = 320, weapon = { kind = "fixed_rarity", level = 9, rar = 3, slots = 3 }, gems = { ruby_t2 = 1 } },
        },
        {
            code = "a3_f1", step = 7, act = 3, level = 11, rounds = 3, round_time = 300,
            strength = 1.15, ai_add = { evade = 0.20, dodge_missiles = 0.25, quick_attack = 0.15 },
            weapon_idx = 5, location = "core:locations/bamboo_grove",
            name_key = "speaker.kuro", title_key = "battle.a3_f1.title", desc_key = "battle.a3_f1.desc",
            portrait = "sprites/portrait_pupil",
            reward = { coins = 360, gems = { amber_t2 = 1, obsidian_t1 = 1 } },
        },
        {
            code = "a3_f2", step = 8, act = 3, level = 13, rounds = 3, round_time = 300,
            strength = 1.25, ai_add = { block = 0.45, counter_attack = 0.15 },
            weapon_idx = 4, location = "core:locations/fuji",
            name_key = "speaker.goro", title_key = "battle.a3_f2.title", desc_key = "battle.a3_f2.desc",
            portrait = "sprites/portrait_guard",
            reward = { coins = 420, weapon = { kind = "fixed_rarity", level = 13, rar = 4, slots = 4 }, gems = { jade_t2 = 1 } },
        },
        {
            code = "a3_f3", step = 9, act = 3, level = 15, rounds = 3, round_time = 300,
            strength = 1.30, ai_add = { quick_attack = 0.35, dodge = 0.25 },
            weapon_idx = 1, location = "core:locations/volcano", hot_ground = true,
            name_key = "speaker.sora", title_key = "battle.a3_f3.title", desc_key = "battle.a3_f3.desc",
            portrait = "sprites/portrait_sora",
            reward = { coins = 520, gems = { moonstone_t2 = 1, obsidian_t2 = 1 } },
        },
        {
            code = "a4_f1", step = 10, act = 4, level = 17, rounds = 3, round_time = 300,
            strength = 1.30, ai_add = { block = 0.50, counter_attack = 0.20 },
            weapon_idx = 4, location = "core:locations/night_bridge",
            name_key = "speaker.tetsuo", title_key = "battle.a4_f1.title", desc_key = "battle.a4_f1.desc",
            portrait = "sprites/portrait_guard",
            reward = { coins = 600, gems = { obsidian_t2 = 1, ruby_t2 = 1 } },
        },
        {
            code = "a4_f2", step = 11, act = 4, level = 18, rounds = 3, round_time = 300,
            strength = 1.35, ai_add = { block = 0.35, dodge = 0.30, counter_attack = 0.35 },
            weapon_idx = 2, location = "core:locations/dojo",
            name_key = "speaker.sensei", title_key = "battle.a4_f2.title", desc_key = "battle.a4_f2.desc",
            portrait = "sprites/portrait_sensei",
            reward = { coins = 750, weapon = { kind = "fixed_rarity", level = 18, rar = 5, slots = 5 } },
        },
        {
            code = "a4_f3", step = 12, act = 4, level = 20, rounds = 5, round_time = 300,
            strength = 1.45, ai_add = { quick_attack = 0.40, dodge = 0.35, counter_attack = 0.35, dodge_missiles = 0.30 },
            weapon_idx = 5, location = "core:locations/shades_ruins",
            name_key = "speaker.seiran", title_key = "battle.a4_f3.title", desc_key = "battle.a4_f3.desc",
            portrait = "sprites/portrait_seiran",
            reward = { coins = 1200, gems = { ruby_t4 = 1 } },
        },
        {
            -- Optional practice outside the 12 story steps.  It never grants
            -- rewards and never changes fight_progress / last_rewarded_step.
            code = "a0_sparring", step = 0, act = 0, level = 3, rounds = 1, round_time = 99,
            strength = 0.70, ai_add = { block = 0.30, dodge = -0.20 },
            weapon_idx = 3, location = "core:locations/dojo",
            name_key = "battle.a0_sparring.title", title_key = "battle.a0_sparring.title",
            desc_key = "battle.a0_sparring.desc", portrait = "sprites/portrait_sensei",
            reward = nil,
        },
    },
}

campaign.by_code = {}
campaign.step_by_code = {}
for i, entry in ipairs(campaign.list) do
    campaign.by_code[entry.code] = entry
    campaign.step_by_code[entry.code] = entry.step > 0 and entry.step or nil
    if entry.step > 0 then campaign.order[entry.step] = entry.code end
end

return campaign
