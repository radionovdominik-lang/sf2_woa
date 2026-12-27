import {
  CATALOG_ITEMS,
  categoryMeta,
  getCatalogItem,
  itemsOfCategory,
  itemsOfRarity,
  rarityMeta,
} from './catalog';
import {
  BLACK_MARKET_PHRASES,
  CONTRACT_PACKS,
  PAYOUT_TASKS,
  PRESTIGE_QUESTS,
  QUEST_CATEGORIES,
  SYNDICATE_NAMES,
  getContractPack,
  getTerritory,
  pickAgentsFor,
  pickBossFor,
  regionsForPack,
  targetCountFor,
} from './data';
import { tr } from './lang';
import { MAX_MASTERY_LEVEL, XP_PER_LEVEL, getLevelReward, isStoryMilestoneKey } from './levels';
import { rngMix, stateChance, stateRoll } from './rng';
import type {
  CampaignState,
  CatalogItem,
  ContractPackDef,
  ContractReport,
  EnemyEntry,
  FightStats,
  GameSettings,
  GearCategory,
  ItemInstance,
  LangCode,
  MarketOfferRaw,
  MarketOfferView,
  PayoutTaskDef,
  PrestigeQuestDef,
  RarityId,
  ReportObjectiveRow,
  RouletteResult,
  TerritoryDef,
  VoucherTierId,
} from './types';
import {
  ENCHANT_LIST,
  FRAGMENTS_PER_VOUCHER,
  getEnchant,
  getVoucherTier,
  rollFragmentTier,
} from './vouchers';

const SAVE_KEY = 'sf2_woa_save_v2';
const SETTINGS_KEY = 'sf2_woa_settings_v1';

export const FRAGMENT_CHANCE = 20;
export const EXTRA_TARGET_MONEY = 0.35;
export const ALL_OWNED_MONEY = 400;
export const TOKEN_PRICE_CRYSTALS = 100;
export const HARDCORE_QUEST_CHANCE = 25;

// Single-drop chances per fight (rolled highest-to-lowest for clean single-drop cap)
export const SINGLE_DROP_CHANCES: Array<{ id: 'common' | 'uncommon' | 'rare' | 'epic'; chance: number }> = [
  { id: 'epic', chance: 10 },
  { id: 'rare', chance: 30 },
  { id: 'uncommon', chance: 40 },
  { id: 'common', chance: 50 },
];

export const DROP_SYNDICATE = SINGLE_DROP_CHANCES.map((x) => ({ id: x.id, weight: x.chance }));
export const DROP_BOSS = [
  { id: 'epic' as const, weight: 50 },
  { id: 'legendary' as const, weight: 25 },
];

// Economy: common weapons start at 2000+, each next tier +20% to +35%
const RARITY_ORDER: Array<'common' | 'uncommon' | 'rare' | 'epic' | 'legendary'> = [
  'common',
  'uncommon',
  'rare',
  'epic',
  'legendary',
];

export function computeWeaponPrice(
  baseRarity: 'common' | 'uncommon' | 'rare' | 'epic' | 'legendary',
  seedRollPct: number, // 0..15 mapped to +20%..+35%
  isStory = false
): number {
  let price = 2000;
  const idx = RARITY_ORDER.indexOf(baseRarity);
  for (let i = 1; i <= idx; i++) {
    const mult = 1.2 + Math.max(0, Math.min(0.15, seedRollPct / 100));
    price = Math.round((price * mult) / 50) * 50;
  }
  return isStory ? price * 3 : price;
}

const WEAPON_WEIGHTS: Array<{ id: 'common' | 'uncommon' | 'rare' | 'epic' | 'legendary'; weight: number }> = [
  { id: 'common', weight: 25 },
  { id: 'uncommon', weight: 30 },
  { id: 'rare', weight: 25 },
  { id: 'epic', weight: 15 },
  { id: 'legendary', weight: 5 },
];

const MARKET_FRAGMENTS_PER_TIER = 3;
const HEAL_OFFER = { pp: 30, price: 500 };

function stepLcg(seed: number): number {
  return (Math.imul(seed, 1103515245) + 12345) & 0x7fffffff;
}

function rollLcg(seed: number, maxVal: number): [number, number] {
  const s = stepLcg(seed);
  if (maxVal <= 1) return [1, s];
  return [(Math.floor(s / 65536) % maxVal) + 1, s];
}

export function defaultSettings(): GameSettings {
  return {
    lang: 'ru',
    music: 85,
    animate: true,
    fight_hud: true,
    hp_bars: true,
  };
}

export function loadSettings(): GameSettings {
  try {
    const raw = localStorage.getItem(SETTINGS_KEY);
    if (!raw) return defaultSettings();
    const parsed = JSON.parse(raw) as Partial<GameSettings>;
    return {
      lang: parsed.lang === 'en' ? 'en' : 'ru',
      music: typeof parsed.music === 'number' ? Math.max(0, Math.min(100, parsed.music)) : 85,
      animate: typeof parsed.animate === 'boolean' ? parsed.animate : true,
      fight_hud: typeof parsed.fight_hud === 'boolean' ? parsed.fight_hud : true,
      hp_bars: typeof parsed.hp_bars === 'boolean' ? parsed.hp_bars : true,
    };
  } catch {
    return defaultSettings();
  }
}

export function saveSettings(settings: GameSettings): void {
  try {
    localStorage.setItem(SETTINGS_KEY, JSON.stringify(settings));
  } catch {
    // ignore storage errors
  }
}

export function makeItemInstance(
  tpl: CatalogItem,
  enchantmentId: string | null = null,
  asStory = false
): ItemInstance {
  const story = asStory || isStoryMilestoneKey(tpl.key);
  return {
    instance_id: `w_${tpl.key}`,
    base_item_id: tpl.base_item_id,
    category: tpl.category,
    rarity: story ? 'story' : tpl.rarity,
    original_rarity: tpl.rarity,
    power_override: tpl.power, // Story rarity preserves original hit power bonus!
    damage: tpl.base_damage,
    enchantment_id: enchantmentId,
    key: tpl.key,
    name: tpl.name,
    sprite: tpl.sprite,
    subtype: tpl.subtype,
  };
}

export function itemPowerOf(item: ItemInstance): number {
  if (typeof item.power_override === 'number') return item.power_override;
  const tpl = getCatalogItem(item.key);
  if (tpl) return tpl.power;
  return rarityMeta(item.original_rarity ?? item.rarity).power;
}

export function newCampaignState(): CampaignState {
  return {
    schema_version: 7,
    status: 'active',
    stage_index: 1,
    syndicate_index: 1,
    syndicates_in_stage: 3,
    hardmode_active: false,
    chapter5_reward_claimed: false,
    money: 0,
    blood_crystals: 0,
    assassination_tokens: 1, // Start with 1 sample token so user can test Roulette 47 immediately
    mastery_xp: 0,
    mastery_level: 1,
    claimed_levels: [],
    lost_story_keys: [],
    alerted_territories: [],
    vouchers: { common: 0, uncommon: 0, rare: 0, epic: 0 },
    fragments: { common: 0, uncommon: 0, rare: 0, epic: 0 },
    rng_seed: rngMix(Date.now() % 1000000, 4747),
    market_key: '',
    market_pending: false,
    market_used: false,
    market_stock: [],
    market_phrase: 1,
    selected_territory_id: '',
    campaign_pack_id: '',
    visited: [],
    prestige_selected: '',
    prestige_hardcore_ids: [],
    fights_won: 0,
    fights_lost: 0,
    last_result: '',
    last_roulette: null,
    player_hp_pct: 100,
    awaiting_fight: false,
    boss_pending: false,
    final_boss_index: 0,
    active_contract_title: '',
    active_contract_kind: '',
    pending_report: null,
    stash: [],
    loadout: [],
    reward_history: [],
  };
}

export function cloneState(state: CampaignState): CampaignState {
  return JSON.parse(JSON.stringify(state)) as CampaignState;
}

export function loadCampaignState(): CampaignState {
  try {
    const raw = localStorage.getItem(SAVE_KEY);
    if (!raw) return newCampaignState();
    const parsed = JSON.parse(raw) as Partial<CampaignState>;
    if (!parsed || typeof parsed.stage_index !== 'number') return newCampaignState();
    const base = newCampaignState();
    return {
      ...base,
      ...parsed,
      vouchers: { ...base.vouchers, ...(parsed.vouchers ?? {}) },
      fragments: { ...base.fragments, ...(parsed.fragments ?? {}) },
      claimed_levels: Array.isArray(parsed.claimed_levels) ? parsed.claimed_levels : [],
      lost_story_keys: Array.isArray(parsed.lost_story_keys) ? parsed.lost_story_keys : [],
      alerted_territories: Array.isArray(parsed.alerted_territories) ? parsed.alerted_territories : [],
      prestige_hardcore_ids: Array.isArray(parsed.prestige_hardcore_ids) ? parsed.prestige_hardcore_ids : [],
    };
  } catch {
    return newCampaignState();
  }
}

export function saveCampaignState(state: CampaignState): void {
  try {
    localStorage.setItem(SAVE_KEY, JSON.stringify(state));
  } catch {
    // ignore storage errors
  }
}

export function resetCampaignState(): CampaignState {
  const s = newCampaignState();
  saveCampaignState(s);
  return s;
}

export function hasPack(state: CampaignState): boolean {
  return CONTRACT_PACKS.some((p) => p.id === state.campaign_pack_id);
}

export function isBossContract(state: CampaignState): boolean {
  return state.hardmode_active || state.boss_pending || state.final_boss_index > 0;
}

export function isTerritoryAlerted(state: CampaignState, territoryId: string): boolean {
  return Boolean(territoryId) && state.alerted_territories.includes(territoryId);
}

export function contractPhase(state: CampaignState): 'choose_pack' | 'choose_territory' | 'ready' {
  if (!hasPack(state)) return 'choose_pack';
  if (!state.selected_territory_id) return 'choose_territory';
  return 'ready';
}

export function contractSeed(state: CampaignState, territoryIndex: number): number {
  return (
    state.stage_index * 7717 +
    state.syndicate_index * 331 +
    (state.boss_pending ? 97 : 0) +
    state.final_boss_index * 61 +
    territoryIndex * 1009 +
    5381
  );
}

export function offerPrestigeQuests(state: CampaignState): PrestigeQuestDef[] {
  let seed = contractSeed(state, 0) + state.fights_lost * 13;
  const taken = new Set<string>();
  const out: PrestigeQuestDef[] = [];
  let guard = 0;
  while (out.length < 3 && guard < 200) {
    guard += 1;
    let w: number;
    [w, seed] = rollLcg(seed, 100);
    let acc = 0;
    let cat: string = QUEST_CATEGORIES[0].id;
    for (const c of QUEST_CATEGORIES) {
      acc += c.weight;
      if (w <= acc) {
        cat = c.id;
        break;
      }
    }
    const pool = PRESTIGE_QUESTS.filter((q) => q.category === cat && !taken.has(q.id));
    if (pool.length > 0) {
      let idx: number;
      [idx, seed] = rollLcg(seed, pool.length);
      const picked = pool[idx - 1];
      taken.add(picked.id);
      // 25% deterministic chance to spawn as a Hardcore Quest (2x vouchers + 1 Assassination Token!)
      let hcRoll: number;
      [hcRoll, seed] = rollLcg(seed, 100);
      const isHardcore = hcRoll <= HARDCORE_QUEST_CHANCE;
      out.push({
        ...picked,
        is_hardcore: isHardcore,
        fragments: isHardcore ? picked.fragments * 2 : picked.fragments,
      });
    }
  }
  return out;
}

export function payoutTasksFor(
  state: CampaignState,
  pack: ContractPackDef,
  territoryIndex: number
): PayoutTaskDef[] {
  let seed = contractSeed(state, territoryIndex);
  const tags = new Set(pack.task_tags);
  const favoured = PAYOUT_TASKS.filter((q) => tags.has(q.tag));
  const rest = PAYOUT_TASKS.filter((q) => !tags.has(q.tag));
  const out: PayoutTaskDef[] = [];
  const take = (pool: PayoutTaskDef[]) => {
    if (pool.length === 0) return false;
    let idx: number;
    [idx, seed] = rollLcg(seed, pool.length);
    out.push(pool.splice(idx - 1, 1)[0]);
    return true;
  };
  for (let i = 0; i < 2; i++) {
    if (!take(favoured)) take(rest);
  }
  take(rest);
  return out;
}

export function getObjectives(
  state: CampaignState,
  territoryId?: string,
  packOverride?: ContractPackDef
): { prestige: PrestigeQuestDef | null; payout: PayoutTaskDef[] } {
  const pack = packOverride ?? getContractPack(state.campaign_pack_id);
  const [, terrIndex] = getTerritory(territoryId ?? state.selected_territory_id);
  const offered = offerPrestigeQuests(state);
  const prestige = state.prestige_selected
    ? offered.find((q) => q.id === state.prestige_selected) ??
      PRESTIGE_QUESTS.find((q) => q.id === state.prestige_selected) ??
      null
    : null;
  return {
    prestige,
    payout: payoutTasksFor(state, pack, terrIndex),
  };
}

export function bossSlot(state: CampaignState): number {
  if (state.final_boss_index === 1) return 4;
  if (state.final_boss_index === 2) return 5;
  return ((state.stage_index - 1) % 3) + 1;
}

export function rosterFor(state: CampaignState, territoryId?: string): { boss: boolean; targets: EnemyEntry[] } {
  const tid = territoryId ?? state.selected_territory_id;
  const alerted = isTerritoryAlerted(state, tid);
  if (isBossContract(state)) {
    const boss = { ...pickBossFor(bossSlot(state), contractSeed(state, 0)) };
    return { boss: true, targets: [boss] };
  }
  const [, terrIndex] = getTerritory(tid);
  const seed = contractSeed(state, terrIndex);
  const count = targetCountFor(state.stage_index, seed);
  const agents = pickAgentsFor(state.stage_index, seed, count).map((a, idx) => {
    if (!alerted) return a;
    // Alerted syndicate gets 1 random weapon enchantment
    const [eRoll] = rollLcg(rngMix(seed, idx + 1, 777), ENCHANT_LIST.length);
    return {
      ...a,
      weapon_enchant: ENCHANT_LIST[eRoll - 1],
    };
  });
  return { boss: false, targets: agents };
}

export function territoryStatus(
  state: CampaignState,
  territoryId: string
): 'open' | 'done' | 'locked' | 'absent' {
  const pack = getContractPack(state.campaign_pack_id);
  const allowed = regionsForPack(pack, state.syndicates_in_stage);
  if (!allowed.includes(territoryId)) return 'absent';
  if (state.visited.includes(territoryId)) return 'done';
  if (state.final_boss_index === 2 && state.selected_territory_id && state.selected_territory_id !== territoryId) {
    return 'locked';
  }
  return 'open';
}

export function hasMarketAt(state: CampaignState, territoryId: string): boolean {
  return !isBossContract(state) && !state.market_used && Boolean(territoryId) && state.market_key === territoryId;
}

export interface TargetInfo {
  kind: 'syndicate' | 'boss' | 'final_boss_1' | 'final_boss_2' | 'hardmode_boss';
  title: string;
  label: string;
  reward_money: number;
  reward_crystals: number;
  heal_pp: number;
  weapon_chance: number;
  fragment_chance: number;
  voucher_chance: number;
  is_boss: boolean;
  is_alerted: boolean;
  pack: ContractPackDef;
  territory?: TerritoryDef;
  targets: EnemyEntry[];
  target_count: number;
}

export function currentTarget(
  state: CampaignState,
  territoryId?: string,
  packOverride?: ContractPackDef,
  lang: LangCode = 'ru'
): TargetInfo {
  const tid = territoryId ?? state.selected_territory_id;
  const pack = packOverride ?? getContractPack(state.campaign_pack_id);
  const [territory] = getTerritory(tid);
  const roster = rosterFor(state, tid);
  const count = roster.targets.length;
  const alerted = isTerritoryAlerted(state, tid);

  let kind: TargetInfo['kind'] = 'syndicate';
  let title = '';
  let label = '';
  let reward_money = 0;
  let reward_crystals = 0;
  let heal_pp = 20;

  if (state.hardmode_active) {
    kind = 'hardmode_boss';
    label = lang === 'ru' ? `ХАРДКОР • Глава ${state.stage_index}` : `HARDMODE • Stage ${state.stage_index}`;
    reward_money = 2000 + pack.bonus_money;
    reward_crystals = 20 + pack.bonus_crystals;
    heal_pp = 25;
  } else if (state.final_boss_index === 1) {
    kind = 'final_boss_1';
    label = tr('Финал 1/2 (без лечения после)', lang);
    reward_money = 1500 + pack.bonus_money;
    reward_crystals = 18 + pack.bonus_crystals;
    heal_pp = 0;
  } else if (state.final_boss_index === 2) {
    kind = 'final_boss_2';
    label = tr('Финал 2/2 (+30 п.п. за оба)', lang);
    reward_money = 2500 + pack.bonus_money;
    reward_crystals = 30 + pack.bonus_crystals;
    heal_pp = 30;
  } else if (state.boss_pending) {
    kind = 'boss';
    label = tr('Главарь этапа ', lang) + String(state.stage_index);
    reward_money = 1200 + (state.stage_index - 1) * 400 + pack.bonus_money;
    reward_crystals = 12 + (state.stage_index - 1) * 4 + pack.bonus_crystals;
    heal_pp = 30;
  } else {
    const idx = (state.syndicate_index + state.stage_index - 2) % SYNDICATE_NAMES.length;
    const base = 500 + (state.stage_index - 1) * 200;
    kind = 'syndicate';
    title = tr(SYNDICATE_NAMES[idx], lang);
    label = tr('Синдикат ', lang) + `${state.syndicate_index}/${state.syndicates_in_stage}`;
    reward_money = Math.round(base * (1 + EXTRA_TARGET_MONEY * (count - 1))) + pack.bonus_money;
    reward_crystals = 4 + (state.stage_index - 1) * 2 + (count - 1) * 2 + pack.bonus_crystals;
    heal_pp = 20;
  }

  const is_boss = kind !== 'syndicate';
  if (is_boss) title = tr(roster.targets[0].name, lang);

  return {
    kind,
    title,
    label,
    reward_money,
    reward_crystals,
    heal_pp,
    weapon_chance: 50,
    fragment_chance: is_boss ? 0 : FRAGMENT_CHANCE,
    voucher_chance: is_boss ? 25 : 0,
    is_boss,
    is_alerted: alerted,
    pack,
    territory,
    targets: roster.targets,
    target_count: count,
  };
}

export function equippedItem(state: CampaignState, category: GearCategory = 'weapon'): ItemInstance | undefined {
  return state.loadout.find((it) => it.category === category);
}

export function whereIsKey(state: CampaignState, key: string): { where: 'loadout' | 'stash'; item: ItemInstance } | null {
  const id = `w_${key}`;
  const inLoadout = state.loadout.find((i) => i.instance_id === id);
  if (inLoadout) return { where: 'loadout', item: inLoadout };
  const inStash = state.stash.find((i) => i.instance_id === id);
  if (inStash) return { where: 'stash', item: inStash };
  return null;
}

export function ownedCount(state: CampaignState, category?: GearCategory): number {
  const all = [...state.stash, ...state.loadout];
  if (!category) return all.length;
  return all.filter((i) => i.category === category).length;
}

export function unownedItems(
  state: CampaignState,
  rarityId: 'common' | 'uncommon' | 'rare' | 'epic' | 'legendary' | null,
  category?: GearCategory
): CatalogItem[] {
  const owned = new Set([...state.stash, ...state.loadout].map((i) => i.key));
  const pool = category ? itemsOfCategory(category) : CATALOG_ITEMS;
  return pool.filter(
    (tpl) =>
      (rarityId === null || tpl.rarity === rarityId) &&
      !owned.has(tpl.key) &&
      !isStoryMilestoneKey(tpl.key) // Story items come only from levels or 3x market recovery
  );
}

export function equipItem(state: CampaignState, instanceId: string): void {
  const idx = state.stash.findIndex((i) => i.instance_id === instanceId);
  if (idx < 0) return;
  const item = state.stash[idx];
  const oldIdx = state.loadout.findIndex((i) => i.category === item.category);
  if (oldIdx >= 0) {
    const oldItem = state.loadout.splice(oldIdx, 1)[0];
    state.stash.push(oldItem);
  }
  state.stash.splice(state.stash.findIndex((i) => i.instance_id === instanceId), 1);
  state.loadout.push(item);
}

export function unequipItem(state: CampaignState, instanceId: string): void {
  const idx = state.loadout.findIndex((i) => i.instance_id === instanceId);
  if (idx < 0) return;
  const item = state.loadout.splice(idx, 1)[0];
  state.stash.push(item);
}

// Single-item drop roll across weapon/ranged/magic using exact chances:
// common 50%, uncommon 40%, rare 30%, epic 10%
function rollSingleFightDrop(state: CampaignState): ItemInstance | null {
  for (const tier of SINGLE_DROP_CHANCES) {
    if (stateChance(state, tier.chance)) {
      const pool = unownedItems(state, tier.id);
      if (pool.length > 0) {
        const tpl = pool[stateRoll(state, pool.length) - 1];
        const inst = makeItemInstance(tpl);
        state.stash.push(inst);
        return inst;
      }
    }
  }
  return null;
}

function rollAnyLegendary(state: CampaignState): ItemInstance | null {
  const pool = unownedItems(state, 'legendary');
  if (pool.length === 0) return null;
  const tpl = pool[stateRoll(state, pool.length) - 1];
  const inst = makeItemInstance(tpl);
  state.stash.push(inst);
  return inst;
}

export function grantXp(state: CampaignState, amount: number): number {
  const prevLevel = state.mastery_level;
  state.mastery_xp += Math.max(0, Math.round(amount));
  const newLevel = Math.min(MAX_MASTERY_LEVEL, 1 + Math.floor(state.mastery_xp / XP_PER_LEVEL));
  state.mastery_level = newLevel;
  return Math.max(0, newLevel - prevLevel);
}

export function claimLevelReward(state: CampaignState, level: number): { ok: boolean; desc?: string } {
  if (level > state.mastery_level || state.claimed_levels.includes(level)) {
    return { ok: false };
  }
  const reward = getLevelReward(level);
  state.claimed_levels.push(level);

  if (reward.kind === 'item' && reward.item_key) {
    const tpl = getCatalogItem(reward.item_key);
    if (tpl) {
      if (!whereIsKey(state, tpl.key)) {
        state.stash.push(makeItemInstance(tpl, null, true));
        state.lost_story_keys = state.lost_story_keys.filter((k) => k !== tpl.key);
      } else {
        state.money += 1000;
      }
      return { ok: true, desc: `${tpl.name} (Story)` };
    }
  }
  if (reward.kind === 'vouchers' && reward.voucher_tier && reward.voucher_count) {
    state.fragments[reward.voucher_tier] = (state.fragments[reward.voucher_tier] || 0) + reward.voucher_count;
    return { ok: true, desc: `+${reward.voucher_count} ${reward.voucher_tier}` };
  }
  state.money += reward.money;
  state.blood_crystals += reward.crystals;
  return {
    ok: true,
    desc: `+${reward.money}$${reward.crystals > 0 ? ` +${reward.crystals} BC` : ''}`,
  };
}

export function choosePack(state: CampaignState, packId: string): boolean {
  if (hasPack(state)) return false;
  const pack = CONTRACT_PACKS.find((p) => p.id === packId);
  if (!pack) return false;
  state.campaign_pack_id = packId;
  state.visited = [];
  state.selected_territory_id = '';
  state.prestige_selected = '';
  const regions = regionsForPack(pack, state.syndicates_in_stage);
  state.market_used = false;
  state.market_pending = false;
  state.market_stock = [];
  state.market_key = regions.length > 0 ? regions[stateRoll(state, regions.length) - 1] : '';
  return true;
}

export function buildMarketStock(state: CampaignState): MarketOfferRaw[] {
  const offers: MarketOfferRaw[] = [];
  const taken = new Set<string>();

  // First: if player lost a Story item, offer one for 3x price ONLY on the Black Market
  if (state.lost_story_keys.length > 0) {
    const key = state.lost_story_keys[stateRoll(state, state.lost_story_keys.length) - 1];
    const tpl = getCatalogItem(key);
    if (tpl) {
      const pct = stateRoll(state, 16) - 1; // 0..15 => +20..+35%
      offers.push({
        kind: 'w',
        id: tpl.key,
        price: computeWeaponPrice(tpl.rarity, pct, true),
        left: 1,
        is_story: true,
      });
      taken.add(tpl.key);
    }
  }

  // Regular weapons/ranged/magic using new economy (2000+ common, +20..35% per tier)
  const kinds: GearCategory[] = ['weapon', 'weapon', stateRoll(state, 5) <= 3 ? 'ranged' : 'magic'];
  for (const kind of kinds) {
    const open: Array<{ pool: CatalogItem[]; weight: number }> = [];
    let total = 0;
    for (const w of WEAPON_WEIGHTS) {
      const pool = unownedItems(state, w.id, kind).filter((tpl) => !taken.has(tpl.key));
      if (pool.length > 0) {
        open.push({ pool, weight: w.weight });
        total += w.weight;
      }
    }
    if (open.length > 0) {
      const r = stateRoll(state, total);
      let acc = 0;
      let chosen = open[open.length - 1];
      for (const entry of open) {
        acc += entry.weight;
        if (r <= acc) {
          chosen = entry;
          break;
        }
      }
      const tpl = chosen.pool[stateRoll(state, chosen.pool.length) - 1];
      const pct = stateRoll(state, 16) - 1;
      taken.add(tpl.key);
      offers.push({ kind: 'w', id: tpl.key, price: computeWeaponPrice(tpl.rarity, pct, false), left: 1 });
    }
  }

  // Voucher parts: ONLY Common, Uncommon, and Rare on the Black Market (NO Epic!)
  const fTier = rollFragmentTier(state);
  offers.push({ kind: 'f', id: fTier.id, price: fTier.price, left: MARKET_FRAGMENTS_PER_TIER });

  // Contraband Assassination Token "47" for 100 Blood Crystals
  offers.push({ kind: 't', id: 'token_47', price: TOKEN_PRICE_CRYSTALS, left: 1 });

  // Healer
  offers.push({ kind: 'h', id: String(HEAL_OFFER.pp), price: HEAL_OFFER.price, left: 1 });

  state.market_stock = offers;
  state.market_phrase = stateRoll(state, BLACK_MARKET_PHRASES.length);
  return offers;
}

export function getMarketOffers(state: CampaignState, lang: LangCode): MarketOfferView[] {
  return state.market_stock.map((o, idx) => {
    const currency: 'money' | 'crystals' = o.kind === 'w' || o.kind === 'h' ? 'money' : 'crystals';
    const balance = currency === 'money' ? state.money : state.blood_crystals;
    let title = '';
    let sub = '';
    let color = '#F4F7F7';
    let rarity: RarityId | undefined;
    let blocked: string | null = null;
    let icon: MarketOfferView['icon'] = 'weapon';

    if (o.kind === 't') {
      title = lang === 'ru' ? 'Токен Assassination «47»' : 'Assassination Token "47"';
      sub =
        lang === 'ru'
          ? 'Контрабанда • Прокрут особой рулетки 47'
          : 'Contraband • Spins the special Roulette 47';
      color = '#E03C46';
      rarity = 'contraband';
      icon = 'token';
    } else if (o.kind === 'w') {
      const tpl = getCatalogItem(o.id);
      if (tpl) {
        const isStory = Boolean(o.is_story) || isStoryMilestoneKey(tpl.key);
        const rm = rarityMeta(isStory ? 'story' : tpl.rarity);
        rarity = isStory ? 'story' : tpl.rarity;
        title = tpl.name;
        sub = `${tr(categoryMeta(tpl.category).one, lang)} • ${tr(rm.label, lang)}${
          isStory ? ' (×3)' : ''
        }${tr('  •  сила +', lang)}${Math.round((tpl.power - 1) * 100)}%`;
        color = rm.color;
        icon = tpl.category;
        if (whereIsKey(state, tpl.key)) {
          blocked = tr('Уже есть в Арсенале', lang);
        }
      } else {
        blocked = tr('Товар пропал', lang);
      }
    } else if (o.kind === 'f') {
      const tier = getVoucherTier(o.id);
      if (tier) {
        title = tr('Часть: ', lang) + tr(tier.label, lang);
        sub = `${tr('Собрано ', lang)}${state.fragments[tier.id] || 0}/${FRAGMENTS_PER_VOUCHER}${tr('  •  у продавца ', lang)}${o.left}`;
        color = tier.color;
        icon = 'fragment';
      } else {
        blocked = tr('Товар пропал', lang);
      }
    } else {
      title = `${tr('Лекарь: +', lang)}${o.id}${tr(' п.п. здоровья', lang)}`;
      sub = `${tr('Сейчас ', lang)}${state.player_hp_pct}%`;
      color = '#5FF0D0';
      icon = 'heal';
      if (state.player_hp_pct >= 100) blocked = tr('Здоровье полное', lang);
    }

    return {
      index: idx,
      kind: o.kind,
      id: o.id,
      price: o.price,
      left: o.left,
      sold: o.left < 1,
      currency,
      title,
      sub,
      color,
      rarity,
      blocked,
      affordable: balance >= o.price,
      icon,
    };
  });
}

export function buyMarketOffer(
  state: CampaignState,
  index: number,
  lang: LangCode
): { ok: boolean; error?: string } {
  const o = state.market_stock[index];
  if (!o) return { ok: false, error: tr('Такого товара нет.', lang) };
  if (o.left < 1) return { ok: false, error: tr('Уже продано.', lang) };
  const view = getMarketOffers(state, lang)[index];
  if (view.blocked) return { ok: false, error: view.blocked };
  if (!view.affordable) {
    return {
      ok: false,
      error: view.currency === 'money' ? tr('Не хватает денег.', lang) : tr('Не хватает Blood Crystals.', lang),
    };
  }
  if (o.kind === 'w') {
    const tpl = getCatalogItem(o.id);
    if (!tpl) return { ok: false, error: tr('Товар пропал', lang) };
    state.stash.push(makeItemInstance(tpl, null, Boolean(o.is_story)));
    state.lost_story_keys = state.lost_story_keys.filter((k) => k !== tpl.key);
  } else if (o.kind === 'f') {
    const tid = o.id as VoucherTierId;
    if (tid === 'epic') return { ok: false, error: 'Epic fragments are Guilded Quest exclusive.' };
    state.fragments[tid] = (state.fragments[tid] || 0) + 1;
  } else if (o.kind === 't') {
    state.assassination_tokens = (state.assassination_tokens || 0) + 1;
  } else if (o.kind === 'h') {
    state.player_hp_pct = Math.min(100, state.player_hp_pct + Number(o.id));
  }
  if (view.currency === 'money') state.money -= o.price;
  else state.blood_crystals -= o.price;
  o.left -= 1;
  return { ok: true };
}

export function leaveMarket(state: CampaignState): void {
  if (state.market_pending) state.market_used = true;
  state.market_pending = false;
}

// Special Roulette "47":
// Nothing 30%, Common 25%, Uncommon 15%, Rare 15%, Epic 10%, Legendary 5%
// Voucher parts always 2 pcs, NO legendary vouchers.
export function spinRoulette(state: CampaignState, lang: LangCode): RouletteResult | null {
  if ((state.assassination_tokens || 0) < 1) return null;
  state.assassination_tokens -= 1;

  const r = stateRoll(state, 100);
  let rarity: RouletteResult['rarity'] = 'nothing';
  if (r <= 30) rarity = 'nothing';
  else if (r <= 55) rarity = 'common';
  else if (r <= 70) rarity = 'uncommon';
  else if (r <= 85) rarity = 'rare';
  else if (r <= 95) rarity = 'epic';
  else rarity = 'legendary';

  let result: RouletteResult;
  if (rarity === 'nothing') {
    result = {
      rarity: 'nothing',
      reward_kind: 'nothing',
      label: lang === 'ru' ? 'Пусто — в следующий раз повезёт.' : 'Nothing — better luck next spin.',
    };
  } else if (rarity === 'legendary') {
    const legPool = unownedItems(state, 'legendary');
    if (legPool.length > 0 && stateRoll(state, 100) <= 85) {
      const tpl = legPool[stateRoll(state, legPool.length) - 1];
      state.stash.push(makeItemInstance(tpl));
      result = {
        rarity: 'legendary',
        reward_kind: 'item',
        item_key: tpl.key,
        label: tpl.name,
      };
    } else {
      state.money += 5000;
      state.blood_crystals += 15;
      result = {
        rarity: 'legendary',
        reward_kind: 'currency',
        money: 5000,
        crystals: 15,
        label: '+$5 000 • +15 BC',
      };
    }
  } else {
    const rollType = stateRoll(state, 100);
    if (rollType <= 55) {
      const pool = unownedItems(state, rarity);
      if (pool.length > 0) {
        const tpl = pool[stateRoll(state, pool.length) - 1];
        state.stash.push(makeItemInstance(tpl));
        result = { rarity, reward_kind: 'item', item_key: tpl.key, label: tpl.name };
      } else {
        const cash = rarity === 'epic' ? 3000 : rarity === 'rare' ? 2000 : rarity === 'uncommon' ? 1200 : 800;
        state.money += cash;
        result = { rarity, reward_kind: 'currency', money: cash, label: `+$${cash}` };
      }
    } else if (rollType <= 85) {
      // Voucher parts: ALWAYS 2 pcs, never legendary
      state.fragments[rarity] = (state.fragments[rarity] || 0) + 2;
      result = {
        rarity,
        reward_kind: 'vouchers',
        voucher_tier: rarity,
        voucher_count: 2,
        label: `+2 ${tr(getVoucherTier(rarity)?.label ?? rarity, lang)}`,
      };
    } else {
      const cash = rarity === 'epic' ? 2500 : rarity === 'rare' ? 1600 : rarity === 'uncommon' ? 1000 : 600;
      const bc = rarity === 'epic' ? 8 : rarity === 'rare' ? 4 : rarity === 'uncommon' ? 2 : 1;
      state.money += cash;
      state.blood_crystals += bc;
      result = { rarity, reward_kind: 'currency', money: cash, crystals: bc, label: `+$${cash} • +${bc} BC` };
    }
  }

  state.last_roulette = result;
  return result;
}

export function liveQuestStatus(
  def: PrestigeQuestDef | PayoutTaskDef,
  s: FightStats,
  lang: LangCode
): { status: 'open' | 'done' | 'hold' | 'risk' | 'failed'; text: string } {
  const t = def.track;
  if (!s.valid) return { status: 'open', text: '' };
  const parts = Math.max(1, s.targets || 1) * Math.max(1, s.rounds || 1);
  const seconds = Math.floor((s.frames || 0) / 60);

  if (t.kind === 'min') {
    const v = Number(s[t.key]) || 0;
    return v >= t.need ? { status: 'done', text: `${t.need}/${t.need}` } : { status: 'open', text: `${v}/${t.need}` };
  }
  if (t.kind === 'max') {
    const v = Number(s[t.key]) || 0;
    return v > t.need ? { status: 'failed', text: `${v}/${t.need}` } : { status: 'hold', text: `${v}/${t.need}` };
  }
  if (t.kind === 'time') {
    const limit = t.need * parts;
    return seconds > limit
      ? { status: 'failed', text: '' }
      : { status: 'hold', text: `${limit - seconds}${tr(' с', lang)}` };
  }
  if (t.kind === 'hp') {
    const hp = s.hp_pct ?? 100;
    return { status: hp >= t.need ? 'hold' : 'risk', text: `${hp}%` };
  }
  if (t.kind === 'first') {
    if (!s.first_blood) return { status: s.any_hit ? 'failed' : 'open', text: '' };
    if (typeof t.time === 'number') {
      const limit = t.time * parts;
      return seconds > limit
        ? { status: 'failed', text: '' }
        : { status: 'hold', text: `${limit - seconds}${tr(' с', lang)}` };
    }
    return { status: 'done', text: '' };
  }
  if (t.kind === 'fists') {
    return s.weapon_hits > 0 ? { status: 'failed', text: '' } : { status: 'hold', text: '' };
  }
  return { status: 'open', text: '' };
}

export function resolveVictory(state: CampaignState, stats: FightStats, lang: LangCode): ContractReport {
  const target = currentTarget(state, undefined, undefined, lang);
  stats.targets = target.target_count;
  const tid = state.selected_territory_id;

  const hpBefore = Math.max(1, Math.min(100, Math.round(stats.hp_pct)));
  const hpAfter = Math.max(1, Math.min(100, Math.round(hpBefore + target.heal_pp)));

  const obj = getObjectives(state);
  const rows: ReportObjectiveRow[] = [];
  let taskMoney = 0;
  let fragments = 0;
  let epicFragments = 0;
  let tokensEarned = 0;
  let allDone = true;

  if (obj.prestige) {
    const done = obj.prestige.check(stats);
    if (!done) allDone = false;
    if (done) {
      fragments += obj.prestige.fragments;
      // Guilded Quest grants +1 epic voucher part + round 1000..2000 coins!
      epicFragments += obj.prestige.is_hardcore ? 2 : 1;
      const guildMoney = 1000 + (stateRoll(state, 11) - 1) * 100; // 1000, 1100, ..., 2000
      taskMoney += guildMoney;
      if (obj.prestige.is_hardcore) tokensEarned += 1;
    }
    rows.push({
      kind: 'prestige',
      title: `${obj.prestige.is_hardcore ? '[HARDCORE] ' : ''}${tr(obj.prestige.title, lang)}`,
      done,
      is_hardcore: obj.prestige.is_hardcore,
      reward: `+${obj.prestige.fragments} ${lang === 'ru' ? 'ч.' : 'pt'} • +${obj.prestige.is_hardcore ? 2 : 1} EPIC • +$1k-2k${
        obj.prestige.is_hardcore ? ' • +1 🪙47' : ''
      }`,
    });
  } else {
    allDone = false;
  }

  for (const q of obj.payout) {
    const done = q.check(stats);
    if (!done) allDone = false;
    if (done) taskMoney += q.money;
    rows.push({
      kind: 'payout',
      title: tr(q.title, lang),
      done,
      reward: `+${q.money}${tr(' денег', lang)}`,
    });
  }

  // Completing ALL optional objectives grants 1 Assassination Token "47"
  if (allDone && obj.payout.length > 0) {
    tokensEarned += 1;
  }

  state.money += target.reward_money + taskMoney;
  state.blood_crystals += target.reward_crystals;
  state.assassination_tokens = (state.assassination_tokens || 0) + tokensEarned;

  let taskTier: VoucherTierId | '' = '';
  if (fragments > 0) {
    taskTier = rollFragmentTier(state).id;
    state.fragments[taskTier] = (state.fragments[taskTier] || 0) + fragments;
  }
  if (epicFragments > 0) {
    state.fragments.epic = (state.fragments.epic || 0) + epicFragments;
  }

  // Grant Mastery XP
  const xpEarned = (target.is_boss ? 1200 : 600) + (target.is_alerted ? 350 : 0) + (allDone ? 400 : 0);
  const levelsGained = grantXp(state, xpEarned);

  state.player_hp_pct = hpAfter;
  state.awaiting_fight = false;
  state.active_contract_title = '';
  state.active_contract_kind = '';
  leaveMarket(state);

  // Clear alerted flag if cleared
  if (target.is_alerted && tid) {
    state.alerted_territories = state.alerted_territories.filter((id) => id !== tid);
  }

  // Single item drop per fight (common 50%, uncommon 40%, rare 30%, epic 10%)
  const drops: string[] = [];
  const dropped = rollSingleFightDrop(state);
  if (dropped) drops.push(dropped.key);

  // Legendary rule:
  // - Completing Chapter 5 (before hardmode): 100% guaranteed legendary
  // - Hardmode fights: 10% chance for any legendary
  let legendaryDrop: string | undefined;
  let dropNote = '';
  if (state.hardmode_active && stateChance(state, 10)) {
    const leg = rollAnyLegendary(state);
    if (leg) {
      legendaryDrop = leg.key;
      drops.push(leg.key);
    }
  }

  let fragmentDrop: VoucherTierId | '' = '';
  if (target.fragment_chance > 0 && stateChance(state, target.fragment_chance)) {
    fragmentDrop = rollFragmentTier(state).id;
    state.fragments[fragmentDrop] = (state.fragments[fragmentDrop] || 0) + 1;
  }

  const territoryName = target.territory ? tr(target.territory.name, lang) : '';
  let keepTerritory = false;
  let progressText = '';

  if (target.kind === 'final_boss_1') {
    state.final_boss_index = 2;
    keepTerritory = true;
    progressText = tr('Первый финальный главарь повержен. Впереди Финал 2/2: здоровье не восстановлено.', lang);
  } else if (target.kind === 'final_boss_2' || (target.kind === 'boss' && state.stage_index === 5)) {
    if (!state.chapter5_reward_claimed && state.stage_index >= 5) {
      state.chapter5_reward_claimed = true;
      const guaranteedLeg = rollAnyLegendary(state);
      if (guaranteedLeg) {
        legendaryDrop = guaranteedLeg.key;
        drops.push(guaranteedLeg.key);
      }
      dropNote =
        lang === 'ru'
          ? '5-я глава завершена! 100% легендарная награда. Открыт ХАРДКОР-режим (только боссы, 10% шанс легендарки).'
          : 'Chapter 5 cleared! 100% Legendary reward granted. Hardmode unlocked (all bosses, 10% legendary chance).';
    }
    state.final_boss_index = 0;
    state.boss_pending = false;
    state.stage_index += 1;
    state.syndicate_index = 1;
    state.syndicates_in_stage = 6;
    state.hardmode_active = true;
    state.campaign_pack_id = '';
    state.visited = [];
    progressText = dropNote || `${tr('Этап пройден. Этап ', lang)}${state.stage_index}`;
  } else if (target.kind === 'boss' || target.kind === 'hardmode_boss') {
    state.boss_pending = false;
    state.stage_index += 1;
    state.syndicate_index = 1;
    state.syndicates_in_stage = Math.min(6, state.syndicates_in_stage + 1);
    state.campaign_pack_id = '';
    state.visited = [];
    progressText = `${tr('Этап пройден. Этап ', lang)}${state.stage_index}: ${
      state.hardmode_active
        ? lang === 'ru'
          ? 'Хардкор (только боссы).'
          : 'Hardmode (all bosses).'
        : tr(': выбери новую книгу контрактов.', lang)
    }`;
  } else if (state.syndicate_index >= state.syndicates_in_stage) {
    if (state.syndicates_in_stage >= 6) {
      state.final_boss_index = 1;
      progressText = tr('Все 6 синдикатов повержены. Открыт Финал 1/2.', lang);
    } else {
      state.boss_pending = true;
      progressText = tr('Все синдикаты повержены. Открыт главарь этапа.', lang);
    }
  } else {
    state.syndicate_index += 1;
    progressText = `${tr('Следующий синдикат: ', lang)}${state.syndicate_index}/${state.syndicates_in_stage}`;
  }

  if (hasPack(state) && tid && !keepTerritory && !state.visited.includes(tid)) {
    state.visited.push(tid);
  }
  if (!keepTerritory) state.selected_territory_id = '';
  state.prestige_selected = '';

  state.fights_won += 1;
  state.last_result = 'win';
  state.reward_history = [...state.reward_history, { fight: target.title, result: 'win', lost_items: 0 }].slice(-8);

  const report: ContractReport = {
    outcome: 'win',
    target_title: target.title,
    target_label: target.label,
    target_count: target.target_count,
    pack_name: tr(target.pack.pack_name, lang),
    location_label: territoryName,
    reward_money: target.reward_money,
    task_money: taskMoney,
    reward_crystals: target.reward_crystals,
    reward_fragments: fragments,
    fragment_tier: taskTier,
    epic_fragments: epicFragments,
    tokens_earned: tokensEarned,
    xp_earned: xpEarned,
    levels_gained: levelsGained,
    heal_pp: target.heal_pp,
    hp_before: hpBefore,
    hp_after: hpAfter,
    tracked: true,
    lost_items: 0,
    stash_count: state.stash.length,
    objectives: rows,
    from_boss: target.is_boss,
    was_alerted: target.is_alerted,
    drops,
    legendary_drop: legendaryDrop,
    drop_note: dropNote,
    fragment_drop: fragmentDrop,
    progress_text: progressText,
  };
  state.pending_report = report;
  return report;
}

export function resolveDefeat(
  state: CampaignState,
  result: 'loss' | 'surrender',
  lang: LangCode
): ContractReport {
  const target = currentTarget(state, undefined, undefined, lang);
  const tid = state.selected_territory_id;
  const wasAlerted = target.is_alerted;
  const obj = getObjectives(state);

  const rows: ReportObjectiveRow[] = [];
  if (obj.prestige) {
    rows.push({
      kind: 'prestige',
      title: `${obj.prestige.is_hardcore ? '[HARDCORE] ' : ''}${tr(obj.prestige.title, lang)}`,
      done: false,
      reward: `+${obj.prestige.fragments} ${lang === 'ru' ? 'ч.' : 'pt'}`,
    });
  }
  for (const q of obj.payout) {
    rows.push({
      kind: 'payout',
      title: tr(q.title, lang),
      done: false,
      reward: `+${q.money}${tr(' денег', lang)}`,
    });
  }

  let lostEnchant = '';
  const names = state.loadout.map((it) => {
    if (it.rarity === 'story' || isStoryMilestoneKey(it.key)) {
      if (!state.lost_story_keys.includes(it.key)) {
        state.lost_story_keys.push(it.key);
      }
    }
    if (it.enchantment_id) {
      const e = getEnchant(it.enchantment_id);
      if (e) lostEnchant = tr(e.name, lang);
    }
    return it.name;
  });

  const lostCount = state.loadout.length;
  state.loadout = [];
  state.fights_lost += 1;
  state.last_result = result;
  state.reward_history = [...state.reward_history, { fight: target.title, result, lost_items: lostCount }].slice(-8);
  state.awaiting_fight = false;
  state.active_contract_title = '';
  state.active_contract_kind = '';
  state.player_hp_pct = 100;
  state.prestige_selected = '';
  leaveMarket(state);

  let newlyAlerted = '';
  let runReset = false;
  let progressText = '';

  if (wasAlerted) {
    // Losing on an alerted territory resets the run to the very beginning!
    runReset = true;
    state.stage_index = 1;
    state.syndicate_index = 1;
    state.syndicates_in_stage = 3;
    state.hardmode_active = false;
    state.boss_pending = false;
    state.final_boss_index = 0;
    state.campaign_pack_id = '';
    state.selected_territory_id = '';
    state.visited = [];
    state.alerted_territories = [];
    progressText =
      lang === 'ru'
        ? 'Поражение на встревоженной локации! Путь сброшен к самому началу (выбор книги, 3 синдиката, 1 босс).'
        : 'Defeated on an Alerted Territory! Run reset to the beginning (book choice, 3 syndicates, 1 boss).';
  } else {
    // Losing to syndicates alerts one random open location
    if (!target.is_boss) {
      const pack = getContractPack(state.campaign_pack_id);
      const candidates = regionsForPack(pack, state.syndicates_in_stage).filter(
        (id) => !state.visited.includes(id) && !state.alerted_territories.includes(id)
      );
      if (candidates.length > 0) {
        const pickedId = candidates[stateRoll(state, candidates.length) - 1];
        state.alerted_territories.push(pickedId);
        const [t] = getTerritory(pickedId);
        newlyAlerted = t ? tr(t.name, lang) : pickedId;
      }
    }
    progressText = newlyAlerted
      ? lang === 'ru'
        ? `Снаряжение потеряно. Встревожена локация: ${newlyAlerted}!`
        : `Loadout lost. Territory alerted: ${newlyAlerted}!`
      : tr('Снаряжение, взятое на контракт, потеряно', lang);
  }

  // unused guard
  void tid;

  const report: ContractReport = {
    outcome: result,
    target_title: target.title,
    target_label: target.label,
    target_count: target.target_count,
    pack_name: tr(target.pack.pack_name, lang),
    location_label: target.territory ? tr(target.territory.name, lang) : '',
    reward_money: 0,
    task_money: 0,
    reward_crystals: 0,
    reward_fragments: 0,
    fragment_tier: '',
    epic_fragments: 0,
    tokens_earned: 0,
    xp_earned: 0,
    levels_gained: 0,
    heal_pp: 0,
    hp_before: 0,
    hp_after: 100,
    tracked: false,
    lost_items: lostCount,
    lost_name: names.join(', '),
    lost_enchant: lostEnchant,
    stash_count: state.stash.length,
    objectives: rows,
    was_alerted: wasAlerted,
    newly_alerted: newlyAlerted,
    run_reset: runReset,
    drops: [],
    drop_note: '',
    progress_text: progressText,
  };
  state.pending_report = report;
  return report;
}

export function totalCatalogCount(): number {
  return CATALOG_ITEMS.length;
}
