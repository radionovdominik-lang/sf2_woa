-- Small deterministic random helper (Park-Miller). Every step stays below 2^53,
-- so it gives the same numbers on PC and Android and uses all bits of the seed.

local Rng = {}

local MOD = 2147483647

function Rng.next(seed)
    seed = math.floor(tonumber(seed) or 1) % MOD
    if seed <= 0 then
        seed = seed + 2147483646
    end
    return (seed * 16807) % MOD
end

-- A whole number from 1 to max_val and the next seed.
function Rng.roll(seed, max_val)
    local s = Rng.next(seed)
    if max_val <= 1 then
        return 1, s
    end
    return (s % max_val) + 1, s
end

-- true with the given chance in percent, and the next seed.
function Rng.chance(seed, percent)
    local r, s = Rng.roll(seed, 100)
    return r <= percent, s
end

-- Turns several whole numbers into one well-stirred seed.
function Rng.mix(...)
    local parts = { ... }
    local s = 48271
    for i = 1, #parts do
        s = Rng.next(s + (math.floor(tonumber(parts[i]) or 0) % 1000003) * 31 + i * 7919)
    end
    return Rng.next(s)
end

-- Rolls that must differ from visit to visit use a seed kept in the saved state.
function Rng.state_roll(state, max_val)
    local seed = tonumber(state.rng_seed) or 0
    if seed <= 0 then
        seed = Rng.mix(
            state.money or 0, state.fights_won or 0, state.fights_lost or 0,
            state.blood_crystals or 0, state.next_instance_seq or 0, 20261224)
    end
    local r
    r, seed = Rng.roll(seed, max_val)
    state.rng_seed = seed
    return r
end

function Rng.state_chance(state, percent)
    return Rng.state_roll(state, 100) <= percent
end

return Rng
