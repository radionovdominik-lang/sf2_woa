-- Own achievement set.  No native sf2.achievements are used.
-- reward fields use the state field names written by CLAIM.
return {
    { idx = 0, id = "first_blood",  title = "No Longer a Ghost", desc = "Defeat Ren in the first yard duel.", coins = 100 },
    { idx = 1, id = "first_weapon", title = "Steel Remembers", desc = "Equip a weapon for the first time.", coins = 80 },
    { idx = 2, id = "act1_done", title = "Shattered Silence", desc = "Complete Act I.", coins = 150 },
    { idx = 3, id = "first_merge", title = "Lapidary's Hand", desc = "Merge three matching gems in the Gem Forge.", gems = { amber_t1 = 1 } },
    { idx = 4, id = "first_combo", title = "Resonant Blade", desc = "Trigger a Resonance Pattern in battle.", coins = 300 },
    { idx = 5, id = "magic_awake", title = "Waking Ash", desc = "Reach Act III and awaken magic.", coins = 400 },
    { idx = 6, id = "master_combo", title = "Master's Breath", desc = "Activate the five-slot Resonance Pattern, Master's Breath.", coins = 2500, gems = { moonstone_t4 = 1 } },
    { idx = 7, id = "relic_hunter", title = "Keeper of Relics", desc = "Obtain a Relic weapon in Free Mode.", gems = { obsidian_t2 = 1 } },
    { idx = 8, id = "preface_end", title = "The Name That Burned", desc = "Defeat Seiran, the Hollow, and finish the Preface.", mark = true },
}
