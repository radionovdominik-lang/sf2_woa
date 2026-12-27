export type LangCode = 'en' | 'ru';

export type GearCategory = 'weapon' | 'ranged' | 'magic';
export type RarityId = 'common' | 'uncommon' | 'rare' | 'epic' | 'legendary' | 'story' | 'contraband';
export type VoucherTierId = 'common' | 'uncommon' | 'rare' | 'epic';

export interface CatalogItem {
  code: number;
  category: GearCategory;
  key: string;
  item: string;
  base_item_id: string;
  name: string;
  sprite: string;
  subtype: string;
  rarity: 'common' | 'uncommon' | 'rare' | 'epic' | 'legendary';
  note: string;
  power: number;
  base_damage: number;
  slot: number;
}

export interface ItemInstance {
  instance_id: string;
  base_item_id: string;
  category: GearCategory;
  rarity: RarityId;
  original_rarity?: 'common' | 'uncommon' | 'rare' | 'epic' | 'legendary';
  power_override?: number;
  damage: number;
  enchantment_id: string | null;
  key: string;
  name: string;
  sprite: string;
  subtype: string;
}

export interface TerritoryDef {
  id: string;
  name: string;
  region: string;
  location: string;
  map_x: number;
  map_y: number;
  music: string;
  boss_music: string;
}

export interface ContractPackDef {
  id: string;
  pack_name: string;
  motto: string;
  about: string;
  lines: string[];
  task_tags: string[];
  bonus_money: number;
  bonus_crystals: number;
  bonus_label: string;
  emblem: string;
  regions: string[];
}

export type QuestTrack =
  | { kind: 'min'; key: keyof FightStats; need: number }
  | { kind: 'max'; key: keyof FightStats; need: number }
  | { kind: 'time'; need: number }
  | { kind: 'hp'; need: number }
  | { kind: 'first'; time?: number }
  | { kind: 'fists' };

export interface FightStats {
  valid: boolean;
  frames: number;
  targets: number;
  rounds: number;
  hits_dealt: number;
  weapon_hits: number;
  head_hits: number;
  crits: number;
  blocks: number;
  dodges: number;
  hits_taken: number;
  max_combo: number;
  cur_combo: number;
  first_blood: boolean;
  any_hit: boolean;
  hp_pct: number;
  hp: number;
  op_hp: number;
}

export interface PrestigeQuestDef {
  id: string;
  category: 'combat' | 'finesse' | 'timed';
  title: string;
  fragments: number;
  lines: string[];
  tag: string;
  track: QuestTrack;
  is_hardcore?: boolean;
  check: (s: FightStats) => boolean;
}

export interface PayoutTaskDef {
  id: string;
  tag: string;
  title: string;
  money: number;
  track: QuestTrack;
  check: (s: FightStats) => boolean;
}

export interface EnchantDef {
  id: string;
  name: string;
  perk: string;
  icon: string;
  chance: number;
  desc: string;
  lifesteal_pct?: number;
}

export interface VoucherTierDef {
  id: VoucherTierId;
  label: string;
  short: string;
  color: string;
  weight: number;
  price: number;
  enchants: string[];
}

export interface EnemyGearSlot {
  id: string;
  label: string;
}

export interface EnemyEntry {
  index: number;
  name: string;
  portrait: string;
  is_boss: boolean;
  tactic: 'Standard' | 'Careful' | 'Aggressive';
  tier?: number;
  slot?: number;
  variant?: number;
  weapon: CatalogItem;
  armor: EnemyGearSlot | null;
  helm: EnemyGearSlot | null;
  ranged: EnemyGearSlot | null;
  magic: EnemyGearSlot | null;
  weapon_enchant?: EnchantDef;
  defense_enchant?: { perk: string; name: string; slot: string };
}

export interface MarketOfferRaw {
  kind: 'w' | 'f' | 'h' | 't';
  id: string;
  price: number;
  left: number;
  is_story?: boolean;
}

export interface MarketOfferView {
  index: number;
  kind: 'w' | 'f' | 'h' | 't';
  id: string;
  price: number;
  left: number;
  sold: boolean;
  currency: 'money' | 'crystals';
  title: string;
  sub: string;
  color: string;
  rarity?: RarityId;
  blocked: string | null;
  affordable: boolean;
  icon: 'weapon' | 'ranged' | 'magic' | 'fragment' | 'heal' | 'token';
}

export interface LevelReward {
  level: number;
  kind: 'currency' | 'item' | 'vouchers';
  money: number;
  crystals: number;
  item_key?: string;
  voucher_tier?: VoucherTierId;
  voucher_count?: number;
}

export interface RouletteResult {
  rarity: 'nothing' | 'common' | 'uncommon' | 'rare' | 'epic' | 'legendary';
  reward_kind: 'nothing' | 'item' | 'vouchers' | 'currency';
  item_key?: string;
  voucher_tier?: VoucherTierId;
  voucher_count?: number;
  money?: number;
  crystals?: number;
  label: string;
}

export interface ReportObjectiveRow {
  kind: 'prestige' | 'payout';
  title: string;
  done: boolean;
  reward: string;
  is_hardcore?: boolean;
}

export interface ContractReport {
  outcome: 'win' | 'loss' | 'surrender';
  target_title: string;
  target_label: string;
  target_count: number;
  pack_name: string;
  location_label: string;
  reward_money: number;
  task_money: number;
  reward_crystals: number;
  reward_fragments: number;
  fragment_tier: VoucherTierId | '';
  epic_fragments: number;
  tokens_earned: number;
  xp_earned: number;
  levels_gained: number;
  heal_pp: number;
  hp_before: number;
  hp_after: number;
  tracked: boolean;
  lost_items: number;
  lost_name?: string;
  lost_enchant?: string;
  stash_count: number;
  objectives: ReportObjectiveRow[];
  from_boss?: boolean;
  was_alerted?: boolean;
  newly_alerted?: string;
  run_reset?: boolean;
  drops: string[];
  legendary_drop?: string;
  drop_note: string;
  fragment_drop?: VoucherTierId | '';
  voucher_drop?: VoucherTierId | '';
  progress_text: string;
}

export interface HistoryEntry {
  fight: string;
  result: string;
  lost_items: number;
}

export interface GameSettings {
  lang: LangCode;
  music: number;
  animate: boolean;
  fight_hud: boolean;
  hp_bars: boolean;
}

export interface CampaignState {
  schema_version: number;
  status: string;
  stage_index: number;
  syndicate_index: number;
  syndicates_in_stage: number;
  hardmode_active: boolean;
  chapter5_reward_claimed: boolean;
  money: number;
  blood_crystals: number;
  assassination_tokens: number;
  mastery_xp: number;
  mastery_level: number;
  claimed_levels: number[];
  lost_story_keys: string[];
  alerted_territories: string[];
  vouchers: Record<VoucherTierId, number>;
  fragments: Record<VoucherTierId, number>;
  rng_seed: number;
  market_key: string;
  market_pending: boolean;
  market_used: boolean;
  market_stock: MarketOfferRaw[];
  market_phrase: number;
  selected_territory_id: string;
  campaign_pack_id: string;
  visited: string[];
  prestige_selected: string;
  prestige_hardcore_ids: string[];
  fights_won: number;
  fights_lost: number;
  last_result: string;
  last_roulette: RouletteResult | null;
  player_hp_pct: number;
  awaiting_fight: boolean;
  boss_pending: boolean;
  final_boss_index: number;
  active_contract_title: string;
  active_contract_kind: string;
  pending_report: ContractReport | null;
  stash: ItemInstance[];
  loadout: ItemInstance[];
  reward_history: HistoryEntry[];
}

export type ScreenId =
  | 'hub'
  | 'books'
  | 'map'
  | 'contract'
  | 'prestige'
  | 'market'
  | 'arsenal'
  | 'levels'
  | 'roulette'
  | 'fight'
  | 'report'
  | 'settings';
