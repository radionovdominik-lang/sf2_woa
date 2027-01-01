-- Affix codes, ranges, weights and caps (v3.0 table in §7).
return {
    order = { "DMG", "CRT", "PEN", "GMP", "STG", "BLK", "MGC" },
    defs = {
        DMG = { min = 5, max = 16, weight = 20, cap = 0.40 },
        CRT = { min = 3, max = 12, weight = 18, cap = 0.45 },
        PEN = { min = 5, max = 18, weight = 16, cap = 0.55 },
        GMP = { min = 5, max = 20, weight = 12, cap = 0.25 },
        STG = { min = 8, max = 22, weight = 14, cap = 0.30 },
        BLK = { min = 5, max = 15, weight = 12, cap = 0.35 },
        MGC = { min = 6, max = 18, weight = 8, cap = 0.40 },
    },
}
