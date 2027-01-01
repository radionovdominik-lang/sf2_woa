-- Mineral, tier, affix and Resonance Pattern constants (v3.0 §6–§7).
local G = {}
G.minerals = { "ruby", "jade", "amber", "obsidian", "moonstone" }
G.chars = { ruby = "r", jade = "j", amber = "a", obsidian = "o", moonstone = "m" }
G.by_char = { r = "ruby", j = "jade", a = "amber", o = "obsidian", m = "moonstone" }
G.tiers = 4
G.values = {
    ruby = { 0.04, 0.07, 0.11, 0.16 },
    jade = { 0.02, 0.035, 0.055, 0.08 },
    amber = { 0.06, 0.10, 0.15, 0.22 },
    obsidian = { 0.05, 0.09, 0.14, 0.20 },
    moonstone = { 0.04, 0.07, 0.11, 0.16 },
}
G.caps = { ruby = 0.55, jade = 0.25, amber = 0.60, obsidian = 0.55, moonstone = 0.45 }
G.tier_name_keys = { "tier.1", "tier.2", "tier.3", "tier.4" }
G.merge_cost = { [1] = 50, [2] = 150, [3] = 400 }
G.tier_coefficients = { [1] = 1.00, [2] = 1.15, [3] = 1.30, [4] = 1.50 }

G.patterns = {
    { id = "blood_moon",   key = "pattern.blood_moon",   tokens = { "r", "o", "r" } },
    { id = "silent_step",  key = "pattern.silent_step",  tokens = { "a", "m", "j" } },
    { id = "broken_seal",  key = "pattern.broken_seal",  tokens = { "o", "o", "a" } },
    { id = "iron_pulse",   key = "pattern.iron_pulse",   tokens = { "r", "r", "j", "o" } },
    { id = "masters_breath", key = "pattern.masters_breath", tokens = { "r", "j", "a", "o", "m" } },
}

function G.field(mineral, tier)
    return mineral .. "_t" .. tier
end

function G.token(mineral_char, tier)
    return mineral_char .. tostring(tier)
end

return G
