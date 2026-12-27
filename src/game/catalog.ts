import rawItems from '../data/catalogItems.json';
import type { CatalogItem, GearCategory, RarityId } from './types';

export interface RarityMeta {
  id: RarityId;
  label: string;
  short: string;
  color: string;
  bg: string;
  power: number;
}

export interface CategoryMeta {
  id: GearCategory;
  label: string;
  one: string;
  rarer: number;
  none: string;
}

export const RARITIES: RarityMeta[] = [
  { id: 'common', label: 'Обычное', short: 'Обычн.', color: '#9AA4B2', bg: '#252B34', power: 1.0 },
  { id: 'uncommon', label: 'Необычное', short: 'Необычн.', color: '#5AC46F', bg: '#1E3026', power: 1.1 },
  { id: 'rare', label: 'Редкое', short: 'Редкое', color: '#4DA3F5', bg: '#1B2A3C', power: 1.22 },
  { id: 'epic', label: 'Эпическое', short: 'Эпич.', color: '#B26EF2', bg: '#2B203A', power: 1.36 },
  { id: 'legendary', label: 'Легендарное', short: 'Легенд.', color: '#F2A533', bg: '#352817', power: 1.5 },
  { id: 'story', label: 'Сюжетное', short: 'Сюжет.', color: '#9B59F6', bg: '#25153B', power: 1.0 },
  { id: 'contraband', label: 'Контрабанда', short: 'Контраб.', color: '#E03C46', bg: '#1A0B0D', power: 1.0 },
];

export const BASE_RARITIES = RARITIES.slice(0, 5);

export const CATEGORIES: CategoryMeta[] = [
  { id: 'weapon', label: 'ОРУЖИЕ', one: 'Оружие', rarer: 1, none: 'БЕЗ ОРУЖИЯ (КУЛАКИ)' },
  { id: 'ranged', label: 'МЕТАТЕЛЬНОЕ', one: 'Метательное', rarer: 2, none: 'МЕТАТЕЛЬНОГО НЕТ' },
  { id: 'magic', label: 'МАГИЯ', one: 'Магия', rarer: 3, none: 'МАГИИ НЕТ' },
];

export function rarityMeta(id: RarityId): RarityMeta {
  return RARITIES.find((r) => r.id === id) ?? RARITIES[0];
}

export function categoryMeta(id: GearCategory): CategoryMeta {
  return CATEGORIES.find((c) => c.id === id) ?? CATEGORIES[0];
}

const slotCounters: Record<GearCategory, number> = { weapon: 0, ranged: 0, magic: 0 };

export const CATALOG_ITEMS: CatalogItem[] = (rawItems as Array<Omit<CatalogItem, 'power' | 'base_damage' | 'slot'>>).map(
  (it) => {
    const rm = rarityMeta(it.rarity);
    slotCounters[it.category] += 1;
    return {
      ...it,
      power: rm.power,
      base_damage: Math.floor(100 * rm.power + 0.5),
      slot: slotCounters[it.category],
    };
  }
);

const byKey = new Map<string, CatalogItem>();
const byBase = new Map<string, CatalogItem>();
const byCode = new Map<number, CatalogItem>();
const byCategory: Record<GearCategory, CatalogItem[]> = { weapon: [], ranged: [], magic: [] };

for (const it of CATALOG_ITEMS) {
  byKey.set(it.key, it);
  byBase.set(it.base_item_id, it);
  byCode.set(it.code, it);
  byCategory[it.category].push(it);
}

export function getCatalogItem(key: string): CatalogItem | undefined {
  return byKey.get(key);
}

export function getCatalogByBaseId(baseId: string): CatalogItem | undefined {
  return byBase.get(baseId);
}

export function getCatalogByCode(code: number): CatalogItem | undefined {
  return byCode.get(code);
}

export function itemsOfCategory(cat: GearCategory): CatalogItem[] {
  return byCategory[cat];
}

export function itemsOfRarity(rarity: 'common' | 'uncommon' | 'rare' | 'epic' | 'legendary'): CatalogItem[] {
  return CATALOG_ITEMS.filter((it) => it.rarity === rarity);
}

const PLAYER_ONLY_SUBTYPES = new Set(['TitanGiantSword', 'Rifle', 'Musket']);

export function enemyWeaponsOfRarities(rarities: RarityId[]): CatalogItem[] {
  const set = new Set(rarities);
  return byCategory.weapon.filter((it) => set.has(it.rarity) && !PLAYER_ONLY_SUBTYPES.has(it.subtype));
}
