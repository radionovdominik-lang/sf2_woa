// Small deterministic Park-Miller RNG matching scripts/rng.lua

const MOD = 2147483647;

export function rngNext(seed: number): number {
  let s = Math.floor(Number(seed) || 1) % MOD;
  if (s <= 0) s += 2147483646;
  return (s * 16807) % MOD;
}

export function rngRoll(seed: number, maxVal: number): [number, number] {
  const s = rngNext(seed);
  if (maxVal <= 1) return [1, s];
  return [(s % maxVal) + 1, s];
}

export function rngChance(seed: number, percent: number): [boolean, number] {
  const [r, s] = rngRoll(seed, 100);
  return [r <= percent, s];
}

export function rngMix(...parts: number[]): number {
  let s = 48271;
  for (let i = 0; i < parts.length; i++) {
    const p = Math.floor(Number(parts[i]) || 0) % 1000003;
    s = rngNext(s + p * 31 + (i + 1) * 7919);
  }
  return rngNext(s);
}

export interface SeededState {
  rng_seed: number;
  money: number;
  fights_won: number;
  fights_lost: number;
  blood_crystals: number;
  stash: unknown[];
}

export function stateRoll(state: SeededState, maxVal: number): number {
  let seed = Number(state.rng_seed) || 0;
  if (seed <= 0) {
    seed = rngMix(
      state.money || 0,
      state.fights_won || 0,
      state.fights_lost || 0,
      state.blood_crystals || 0,
      state.stash.length || 0,
      20261224
    );
  }
  const [r, next] = rngRoll(seed, maxVal);
  state.rng_seed = next;
  return r;
}

export function stateChance(state: SeededState, percent: number): boolean {
  return stateRoll(state, 100) <= percent;
}

export function formatMoney(n: number): string {
  const s = String(Math.floor(Number(n) || 0));
  return s.replace(/\B(?=(\d{3})+(?!\d))/g, ' ');
}
