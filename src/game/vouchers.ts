import type { CampaignState, EnchantDef, ItemInstance, VoucherTierDef, VoucherTierId } from './types';
import { stateRoll } from './rng';

export const FRAGMENTS_PER_VOUCHER = 5;

// Rare & Epic voucher enchants nerfed to 10% trigger chance; Lifesteal heals 15% of damage.
// Enemy / boss enchant trigger chances are halved via ENEMY_ENCHANT_MULT.
export const ENEMY_ENCHANT_MULT = 0.5;
export const LIFESTEAL_HEAL_PCT = 0.15;

export const ENCHANT_LIST: EnchantDef[] = [
  { id: 'precision', name: 'Меткость', perk: 'core:perks/perk_item_special_precision_weapon', icon: 'precision', chance: 0.2, desc: 'Шанс, что удар оружием станет критическим.' },
  { id: 'weakness', name: 'Ослабление', perk: 'core:perks/perk_item_special_weakness_weapon', icon: 'weakness', chance: 0.2, desc: 'Шанс ослабить противника: его удары бьют слабее.' },
  { id: 'overheat', name: 'Перегрев', perk: 'core:perks/perk_item_special_overheat_weapon', icon: 'overheat', chance: 0.2, desc: 'Шанс разогреть оружие: следующие удары сильнее.' },
  { id: 'poison', name: 'Отравление', perk: 'core:perks/perk_item_special_intoxication_weapon', icon: 'poison', chance: 0.2, desc: 'Шанс отравить: противник теряет здоровье со временем.' },
  { id: 'bloodrage', name: 'Жажда крови', perk: 'core:perks/perk_item_special_bloodrage_weapon', icon: 'bloodrage', chance: 0.2, desc: 'Шанс ударить намного сильнее ценой своего здоровья.' },
  { id: 'enfeeble', name: 'Проклятие', perk: 'core:perks/perk_item_special_enfeeble_weapon', icon: 'enfeeble', chance: 0.2, desc: 'Шанс проклясть противника: он на время слабеет.' },
  // Rare voucher: nerfed to 10%
  { id: 'bleeding', name: 'Кровотечение', perk: 'core:perks/perk_item_special_bleeding_weapon', icon: 'bleeding', chance: 0.1, desc: 'Шанс 10% вызвать кровотечение: урон со временем.' },
  { id: 'time_bomb', name: 'Бомба', perk: 'core:perks/perk_item_special_time_bomb_weapon', icon: 'bomb', chance: 0.1, desc: 'Шанс 10% повесить бомбу: взрывается чуть позже.' },
  { id: 'stun', name: 'Оглушение', perk: 'core:perks/perk_item_special_stun_weapon', icon: 'stun', chance: 0.1, desc: 'Шанс 10% оглушить противника на несколько секунд.' },
  // Epic voucher: nerfed to 10%, Lifesteal heals 15%
  { id: 'frenzy', name: 'Неистовство', perk: 'core:perks/perk_item_special_frenzy_weapon', icon: 'frenzy', chance: 0.1, desc: 'Шанс 10% впасть в неистовство: удары сильнее.' },
  { id: 'lifesteal', name: 'Похищение здоровья', perk: 'core:perks/perk_item_special_lifesteal_weapon', icon: 'lifesteal', chance: 0.1, lifesteal_pct: LIFESTEAL_HEAL_PCT, desc: 'Шанс 10% вернуть 15% здоровья от нанесённого урона.' },
  { id: 'magic_recharge', name: 'Восстановление магии', perk: 'core:perks/perk_item_special_magic_damage_recharge_weapon', icon: 'magic_recharge', chance: 0.1, desc: 'Шанс 10%: удары оружием быстрее заряжают магию.' },
];

export const VOUCHER_TIERS: VoucherTierDef[] = [
  { id: 'common', label: 'Обычный ваучер', short: 'Обычн.', color: '#9AA4B2', weight: 50, price: 2, enchants: ['precision', 'weakness', 'overheat'] },
  { id: 'uncommon', label: 'Необычный ваучер', short: 'Необыч.', color: '#5AC46F', weight: 30, price: 4, enchants: ['poison', 'bloodrage', 'enfeeble'] },
  { id: 'rare', label: 'Редкий ваучер', short: 'Редкий', color: '#4DA3F5', weight: 15, price: 6, enchants: ['bleeding', 'time_bomb', 'stun'] },
  { id: 'epic', label: 'Эпический ваучер', short: 'Эпич.', color: '#B26EF2', weight: 5, price: 10, enchants: ['frenzy', 'lifesteal', 'magic_recharge'] },
];

// Market sells ONLY common, uncommon, and rare voucher parts (epic comes from Guilded Quests!).
const MARKET_FRAGMENT_DROP: Array<{ id: VoucherTierId; weight: number }> = [
  { id: 'common', weight: 50 },
  { id: 'uncommon', weight: 30 },
  { id: 'rare', weight: 20 },
];

export function getEnchant(id: string | null | undefined): EnchantDef | undefined {
  if (!id) return undefined;
  return ENCHANT_LIST.find((e) => e.id === id);
}

export function getVoucherTier(id: string): VoucherTierDef | undefined {
  return VOUCHER_TIERS.find((t) => t.id === id);
}

export function getEnchantOptions(tierId: VoucherTierId): EnchantDef[] {
  const tier = getVoucherTier(tierId);
  if (!tier) return [];
  return tier.enchants.map((eid) => getEnchant(eid)).filter((e): e is EnchantDef => Boolean(e));
}

export function totalVouchers(state: CampaignState): number {
  return VOUCHER_TIERS.reduce((sum, t) => sum + (state.vouchers[t.id] || 0), 0);
}

export function totalFragments(state: CampaignState): number {
  return VOUCHER_TIERS.reduce((sum, t) => sum + (state.fragments[t.id] || 0), 0);
}

export function rollVoucherTier(state: CampaignState): VoucherTierDef {
  const total = VOUCHER_TIERS.reduce((acc, t) => acc + t.weight, 0);
  const r = stateRoll(state, total);
  let acc = 0;
  for (const t of VOUCHER_TIERS) {
    acc += t.weight;
    if (r <= acc) return t;
  }
  return VOUCHER_TIERS[0];
}

export function rollFragmentTier(state: CampaignState): VoucherTierDef {
  const r = stateRoll(state, 100);
  let acc = 0;
  for (const d of MARKET_FRAGMENT_DROP) {
    acc += d.weight;
    if (r <= acc) return getVoucherTier(d.id) ?? VOUCHER_TIERS[0];
  }
  return VOUCHER_TIERS[0];
}

export function canAssembleVoucher(state: CampaignState, tierId: VoucherTierId): boolean {
  return (state.fragments[tierId] || 0) >= FRAGMENTS_PER_VOUCHER;
}

export function assembleVoucher(state: CampaignState, tierId: VoucherTierId): boolean {
  if (!canAssembleVoucher(state, tierId)) return false;
  state.fragments[tierId] -= FRAGMENTS_PER_VOUCHER;
  state.vouchers[tierId] = (state.vouchers[tierId] || 0) + 1;
  return true;
}

export function applyVoucher(
  state: CampaignState,
  item: ItemInstance,
  tierId: VoucherTierId,
  enchantId: string
): boolean {
  if (item.category !== 'weapon') return false;
  const tier = getVoucherTier(tierId);
  if (!tier || (state.vouchers[tierId] || 0) < 1) return false;
  if (!tier.enchants.includes(enchantId)) return false;
  state.vouchers[tierId] -= 1;
  item.enchantment_id = enchantId;
  return true;
}
