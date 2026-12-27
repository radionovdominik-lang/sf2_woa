import { enemyWeaponsOfRarities } from './catalog';
import { ENCHANT_LIST } from './vouchers';
import { rngChance, rngMix, rngRoll } from './rng';
import type {
  ContractPackDef,
  EnemyEntry,
  EnemyGearSlot,
  FightStats,
  PayoutTaskDef,
  PrestigeQuestDef,
  RarityId,
  TerritoryDef,
} from './types';

export const TERRITORIES: TerritoryDef[] = [
  { id: 'night_bridge', name: 'Ночной мост', region: 'Северный берег', location: 'core:locations/night_bridge', map_x: 236, map_y: 182, music: 'fight5_ninja_in_the_night', boss_music: 'fight8_final_boss' },
  { id: 'bamboo_grove', name: 'Бамбуковая роща', region: 'Западные джунгли', location: 'core:locations/bamboo_grove', map_x: 318, map_y: 398, music: 'fight4_forest_of_death', boss_music: 'fight7_fat_boss' },
  { id: 'village', name: 'Деревня', region: 'Северный остров', location: 'core:locations/village', map_x: 620, map_y: 104, music: 'fight2_blade_dance', boss_music: 'fight15_shadow_lady' },
  { id: 'shades_ruins', name: 'Руины теней', region: 'Восточный предел', location: 'core:locations/shades_ruins', map_x: 808, map_y: 232, music: 'fight24_ruins_village', boss_music: 'fight30_gates_of_shadows' },
  { id: 'dock', name: 'Доки', region: 'Срединные острова', location: 'core:locations/dock', map_x: 566, map_y: 432, music: 'fight14_ship_battle', boss_music: 'fight12_deadly_smoke' },
  { id: 'fuji', name: 'Склоны Фудзи', region: 'Восточные горы', location: 'core:locations/fuji', map_x: 902, map_y: 404, music: 'fight18_fuji', boss_music: 'fight9_master_skills' },
  { id: 'volcano', name: 'Вулкан', region: 'Южный архипелаг', location: 'core:locations/volcano', map_x: 852, map_y: 598, music: 'fight19_volcano', boss_music: 'fight37_titan_epic_fight' },
  { id: 'sakura', name: 'Сад сакуры', region: 'Юго-западный мыс', location: 'core:locations/sakura', map_x: 196, map_y: 588, music: 'fight38_sakura_forest', boss_music: 'fight38_dark_ritual' },
];

export const ALL_REGION_IDS = TERRITORIES.map((t) => t.id);

export function getTerritory(id: string): [TerritoryDef | undefined, number] {
  const idx = TERRITORIES.findIndex((t) => t.id === id);
  return idx >= 0 ? [TERRITORIES[idx], idx + 1] : [undefined, 0];
}

export const SPARE_REGIONS = 2;

export const CONTRACT_PACKS: ContractPackDef[] = [
  {
    id: 'syn_night',
    pack_name: 'Ночной Синдикат',
    motto: 'Контрабанда и засады',
    about: 'Перевозит запретный груз по ночам и не оставляет свидетелей. Бьёт первым и уходит раньше, чем поднимут тревогу.',
    lines: ['Задания чаще на скорость.', 'Каждый контракт: +100 денег.'],
    task_tags: ['speed', 'first'],
    bonus_money: 100,
    bonus_crystals: 0,
    bonus_label: '+100 денег за контракт',
    emblem: 'fl_emb_night',
    regions: ['night_bridge', 'dock', 'village', 'shades_ruins', 'sakura', 'fuji', 'bamboo_grove', 'volcano'],
  },
  {
    id: 'syn_bamboo',
    pack_name: 'Бамбуковый Клан',
    motto: 'Стража и оборона',
    about: 'Держит лесные тропы и берёт плату за проход. Его бойцы терпеливы: ждут ошибки и наказывают за неё.',
    lines: ['Задания чаще на блоки и уклонения.', 'Каждый контракт: +2 Blood Crystals.'],
    task_tags: ['guard', 'dodge'],
    bonus_money: 0,
    bonus_crystals: 2,
    bonus_label: '+2 Blood Crystals за контракт',
    emblem: 'fl_emb_bamboo',
    regions: ['bamboo_grove', 'sakura', 'fuji', 'village', 'night_bridge', 'dock', 'volcano', 'shades_ruins'],
  },
  {
    id: 'syn_fire',
    pack_name: 'Огненная Деревня',
    motto: 'Грубая сила',
    about: 'Жжёт непокорные селения и забирает всё, что уцелело. Тонкой работы не знает: давит числом и напором.',
    lines: ['Задания чаще на серии и удары оружием.', 'Каждый контракт: +150 денег, +1 кристалл.'],
    task_tags: ['combo', 'weapon'],
    bonus_money: 150,
    bonus_crystals: 1,
    bonus_label: '+150 денег, +1 кристалл',
    emblem: 'fl_emb_fire',
    regions: ['village', 'volcano', 'fuji', 'dock', 'bamboo_grove', 'shades_ruins', 'night_bridge', 'sakura'],
  },
  {
    id: 'syn_shades',
    pack_name: 'Теневые Руины',
    motto: 'Тихая работа',
    about: 'Прячется в развалинах старых крепостей и торгует чужими тайнами. Ценит чистую работу без лишних следов.',
    lines: ['Задания чаще на чистую победу.', 'Каждый контракт: +50 денег, +3 кристалла.'],
    task_tags: ['clean', 'dodge'],
    bonus_money: 50,
    bonus_crystals: 3,
    bonus_label: '+50 денег, +3 кристалла',
    emblem: 'fl_emb_shades',
    regions: ['shades_ruins', 'night_bridge', 'volcano', 'sakura', 'village', 'dock', 'fuji', 'bamboo_grove'],
  },
  {
    id: 'syn_blade',
    pack_name: 'Орден Тихого Клинка',
    motto: 'Точность и хладнокровие',
    about: 'Школа наёмных мастеров клинка. Один выверенный удар здесь ставят выше десятка суетливых.',
    lines: ['Задания чаще на удары в голову и криты.', 'Каждый контракт: +200 денег.'],
    task_tags: ['head', 'crit'],
    bonus_money: 200,
    bonus_crystals: 0,
    bonus_label: '+200 денег за контракт',
    emblem: 'fl_emb_blade',
    regions: ['fuji', 'sakura', 'village', 'night_bridge', 'shades_ruins', 'bamboo_grove', 'dock', 'volcano'],
  },
  {
    id: 'syn_pagoda',
    pack_name: 'Чёрная Пагода',
    motto: 'Выносливость',
    about: 'Закрытый монастырь, где бойцов годами учат терпеть боль. Берёт измором: кто устал первым, тот проиграл.',
    lines: ['Задания чаще на запас здоровья.', 'Каждый контракт: +4 Blood Crystals.'],
    task_tags: ['clean', 'guard'],
    bonus_money: 0,
    bonus_crystals: 4,
    bonus_label: '+4 Blood Crystals за контракт',
    emblem: 'fl_emb_pagoda',
    regions: ['volcano', 'shades_ruins', 'bamboo_grove', 'dock', 'fuji', 'night_bridge', 'sakura', 'village'],
  },
  {
    id: 'syn_north',
    pack_name: 'Северный Орден',
    motto: 'Холодный расчёт',
    about: 'Наёмники с ледяных перевалов. Каждый бой у них расписан заранее: быстрый вход, точный удар, быстрый уход.',
    lines: ['Задания чаще на скорость и криты.', 'Каждый контракт: +100 денег, +2 кристалла.'],
    task_tags: ['speed', 'crit'],
    bonus_money: 100,
    bonus_crystals: 2,
    bonus_label: '+100 денег, +2 кристалла',
    emblem: 'fl_emb_north',
    regions: ['village', 'night_bridge', 'shades_ruins', 'fuji', 'dock', 'volcano', 'sakura', 'bamboo_grove'],
  },
  {
    id: 'syn_lotus',
    pack_name: 'Железный Лотос',
    motto: 'Натиск и сталь',
    about: 'Портовая гильдия оружейников и вышибал. Не отступает ни на шаг и первой идёт в размен ударами.',
    lines: ['Задания чаще на первый удар и удары оружием.', 'Каждый контракт: +250 денег.'],
    task_tags: ['first', 'weapon'],
    bonus_money: 250,
    bonus_crystals: 0,
    bonus_label: '+250 денег за контракт',
    emblem: 'fl_emb_lotus',
    regions: ['dock', 'bamboo_grove', 'sakura', 'volcano', 'night_bridge', 'village', 'fuji', 'shades_ruins'],
  },
];

export const NO_PACK: ContractPackDef = {
  id: '',
  pack_name: 'Пакет не выбран',
  motto: '',
  about: '',
  lines: [],
  task_tags: [],
  bonus_money: 0,
  bonus_crystals: 0,
  bonus_label: 'нет бонуса',
  emblem: 'fl_emb_blade',
  regions: ALL_REGION_IDS,
};

export function getContractPack(packId: string): ContractPackDef {
  return CONTRACT_PACKS.find((p) => p.id === packId) ?? NO_PACK;
}

export function regionsForPack(pack: ContractPackDef, syndicatesInStage: number): string[] {
  const n = Math.max(2, Math.min(ALL_REGION_IDS.length, Math.floor(syndicatesInStage || 3) + SPARE_REGIONS));
  return pack.regions.slice(0, n);
}

export const SYNDICATE_NAMES = [
  'Железный Лотос',
  'Красные Тени',
  'Синдикат Пепла',
  'Тихий Клинок',
  'Северный Орден',
  'Чёрная Пагода',
];

export const QUEST_CATEGORIES = [
  { id: 'combat', label: 'БОЙ', weight: 45 },
  { id: 'finesse', label: 'МАСТЕРСТВО', weight: 35 },
  { id: 'timed', label: 'НА ВРЕМЯ', weight: 20 },
] as const;

function partsOf(s: FightStats): number {
  return Math.max(1, s.targets || 1) * Math.max(1, s.rounds || 1);
}

function secondsOf(s: FightStats): number {
  return (s.frames || 0) / 60 / partsOf(s);
}

export const PRESTIGE_QUESTS: PrestigeQuestDef[] = [
  { id: 'g_head', category: 'combat', title: 'ОХОТНИК ЗА ГОЛОВАМИ', fragments: 1, lines: ['Нанеси 6 ударов в голову.', 'Заблокированные удары не считаются.'], tag: 'head', track: { kind: 'min', key: 'head_hits', need: 6 }, check: (s) => s.head_hits >= 6 },
  { id: 'g_crit', category: 'combat', title: 'КРИТИЧЕСКИЙ ИСХОД', fragments: 1, lines: ['Нанеси 4 критических удара.'], tag: 'crit', track: { kind: 'min', key: 'crits', need: 4 }, check: (s) => s.crits >= 4 },
  { id: 'g_combo', category: 'combat', title: 'НЕПРЕРЫВНАЯ СЕРИЯ', fragments: 1, lines: ['Собери серию из 7 ударов.', 'Серия обрывается, если тянуть время.'], tag: 'combo', track: { kind: 'min', key: 'max_combo', need: 7 }, check: (s) => s.max_combo >= 7 },
  { id: 'g_guard', category: 'combat', title: 'ЖЕЛЕЗНАЯ СТОЙКА', fragments: 1, lines: ['Заблокируй 7 ударов противника.'], tag: 'guard', track: { kind: 'min', key: 'blocks', need: 7 }, check: (s) => s.blocks >= 7 },
  { id: 'g_fists', category: 'combat', title: 'ТОЛЬКО КУЛАКИ', fragments: 2, lines: ['Победи, не нанеся ни одного удара оружием.', 'Оружие в Loadout всё равно рискует.'], tag: 'first', track: { kind: 'fists' }, check: (s) => s.weapon_hits === 0 && s.hits_dealt > 0 },
  { id: 'g_flawless', category: 'finesse', title: 'БЕЗУПРЕЧНО', fragments: 2, lines: ['Пропусти не больше 2 ударов.', 'Заблокированные удары не считаются.'], tag: 'clean', track: { kind: 'max', key: 'hits_taken', need: 2 }, check: (s) => s.hits_taken <= 2 },
  { id: 'g_health', category: 'finesse', title: 'НЕТРОНУТЫЙ', fragments: 1, lines: ['Закончи бой со здоровьем 70% или выше.', 'Считается здоровье на конец боя.'], tag: 'clean', track: { kind: 'hp', need: 70 }, check: (s) => s.hp_pct >= 70 },
  { id: 'g_dodge', category: 'finesse', title: 'ТЕНЬ', fragments: 1, lines: ['Уклонись от 5 атак.', 'Атака должна пройти рядом и не задеть.'], tag: 'dodge', track: { kind: 'min', key: 'dodges', need: 5 }, check: (s) => s.dodges >= 5 },
  { id: 'g_time45', category: 'timed', title: 'НА ВРЕМЯ: 45 СЕКУНД', fragments: 2, lines: ['Победи быстрее, чем за 45 секунд боя.', 'Несколько целей: в среднем на цель.'], tag: 'speed', track: { kind: 'time', need: 45 }, check: (s) => s.frames > 0 && secondsOf(s) <= 45 },
  { id: 'g_time30', category: 'timed', title: 'МОЛНИЯ: 30 СЕКУНД', fragments: 3, lines: ['Победи быстрее, чем за 30 секунд боя.', 'Несколько целей: в среднем на цель.'], tag: 'speed', track: { kind: 'time', need: 30 }, check: (s) => s.frames > 0 && secondsOf(s) <= 30 },
  { id: 'g_first', category: 'timed', title: 'ПЕРВАЯ КРОВЬ', fragments: 1, lines: ['Ударь первым.', 'И победи быстрее 60 секунд на цель.'], tag: 'first', track: { kind: 'first', time: 60 }, check: (s) => s.first_blood && s.frames > 0 && secondsOf(s) <= 60 },
];

export const PAYOUT_TASKS: PayoutTaskDef[] = [
  { id: 'p_fast', tag: 'speed', title: 'Победи быстрее 65 секунд на цель', money: 400, track: { kind: 'time', need: 65 }, check: (s) => s.frames > 0 && secondsOf(s) <= 65 },
  { id: 'p_first', tag: 'first', title: 'Ударь первым', money: 150, track: { kind: 'first' }, check: (s) => s.first_blood },
  { id: 'p_head', tag: 'head', title: '4 удара в голову', money: 300, track: { kind: 'min', key: 'head_hits', need: 4 }, check: (s) => s.head_hits >= 4 },
  { id: 'p_crit', tag: 'crit', title: '3 критических удара', money: 300, track: { kind: 'min', key: 'crits', need: 3 }, check: (s) => s.crits >= 3 },
  { id: 'p_guard', tag: 'guard', title: 'Заблокируй 5 ударов', money: 250, track: { kind: 'min', key: 'blocks', need: 5 }, check: (s) => s.blocks >= 5 },
  { id: 'p_combo', tag: 'combo', title: 'Серия из 5 ударов', money: 350, track: { kind: 'min', key: 'max_combo', need: 5 }, check: (s) => s.max_combo >= 5 },
  { id: 'p_weapon', tag: 'weapon', title: '8 ударов оружием', money: 250, track: { kind: 'min', key: 'weapon_hits', need: 8 }, check: (s) => s.weapon_hits >= 8 },
  { id: 'p_clean', tag: 'clean', title: 'Пропусти не больше 4 ударов', money: 500, track: { kind: 'max', key: 'hits_taken', need: 4 }, check: (s) => s.hits_taken <= 4 },
  { id: 'p_health', tag: 'clean', title: 'Закончи со здоровьем от 50%', money: 400, track: { kind: 'hp', need: 50 }, check: (s) => s.hp_pct >= 50 },
  { id: 'p_dodge', tag: 'dodge', title: 'Уклонись от 3 атак', money: 300, track: { kind: 'min', key: 'dodges', need: 3 }, check: (s) => s.dodges >= 3 },
];

export const BLACK_MARKET_SELLER = {
  name: 'КОРСАР',
  title: 'Контрабандист Чёрного рынка',
};

export const BLACK_MARKET_PHRASES = [
  'Тише. Смотри, плати и уходи. Синдикат платит мне, чтобы я молчал, а ты заплатишь, чтобы я продавал.',
  'О, наёмник. Товар свежий, хозяева уже не спросят.',
  'Всё честно украдено. Гарантии не даю, зато цены без пошлины.',
  'Не спрашивай, откуда это. Спроси, сколько стоит.',
  'Сегодня на тебя ставят немного. Купи что-нибудь и удиви их.',
  'Кристаллы крови беру охотнее золота. Золото пахнет, кристаллы молчат.',
  'Выбирай быстрее: за этим углом уже ждут твои цели.',
  'Мёртвым оружие ни к чему. Тебе пока пригодится.',
  'Обрывки ваучеров настоящие. Рвал сам, склеишь сам.',
  'Я тебя не видел, ты меня не видел. Но чек я запомню.',
  'Лекарь у меня свой. Дорогой, зато не болтает.',
  'Бери, пока стража меняется. Потом будет дороже.',
];

// Enemy Pool generation matching scripts/enemies.lua exactly
const AGENT_NAMES = [
  'Шрам', 'Клык', 'Щербатый', 'Кривой', 'Бродяга', 'Пёс', 'Сыч', 'Хромой', 'Крыса', 'Молчун',
  'Ворон', 'Пепел', 'Кобра', 'Тесак', 'Лис', 'Гром', 'Змей', 'Жнец', 'Копоть', 'Шип',
  'Палач', 'Призрак', 'Клинок', 'Стервятник', 'Волк', 'Тень', 'Гадюка', 'Коготь', 'Буран', 'Мрак',
  'Ассасин', 'Душегуб', 'Кровопийца', 'Потрошитель', 'Демон', 'Фантом', 'Каратель', 'Костолом', 'Вестник', 'Могильщик',
];

const ARMOR: EnemyGearSlot[] = [
  'leather', 'old_leather', 'quilted', 'chain', 'bronze', 'robe', 'guard', 'ronin',
  'kendo', 'spike', 'assassin', 'legioner', 'barbarian', 'dark', 'raven', 'shogun',
].map((n) => ({ id: `armor_${n}`, label: 'броня' }));

const HELM: EnemyGearSlot[] = [
  'iron', 'bronze', 'steel', 'kabuto', 'conical_hat', 'kendo_mask', 'horned', 'legioner',
  'spike', 'assassin', 'samurais', 'closed', 'dark', 'demon', 'general', 'silver',
].map((n) => ({ id: `helm_${n}`, label: 'шлем' }));

const RANGED: EnemyGearSlot[] = [
  ['shurikens', 'сюрикены'], ['kunai', 'кунаи'], ['chakram', 'чакрам'], ['needle', 'иглы'],
  ['throwing_daggers', 'метательные ножи'], ['silver_shurikens', 'сюрикены'], ['throwing_axe', 'метательные топоры'],
  ['heavy_shurikens', 'сюрикены'], ['throwing_spikes', 'шипы'], ['weighed_kunai', 'кунаи'],
].map(([id, label]) => ({ id: `ranged_${id}`, label }));

const MAGIC: EnemyGearSlot[] = [
  ['fire_ball', 'магия огня'], ['energy_ball', 'магия энергии'], ['lightning_arrow', 'магия молнии'],
  ['ice_ball', 'магия льда'], ['water_ball', 'магия воды'], ['fire_pillar', 'магия огня'],
  ['wave', 'силовая волна'], ['bomb', 'тёмный взрыв'], ['asteroid', 'астероид'], ['death_ray', 'силовой луч'],
].map(([id, label]) => ({ id: `magic_${id}`, label }));

const DEFENSE_ENCHANTS = [
  { perk: 'damage_absorption_body_armor', name: 'Поглощение урона', slot: 'броня' },
  { perk: 'damage_absorption_head_helm', name: 'Поглощение урона', slot: 'шлем' },
  { perk: 'damage_return_armor', name: 'Возврат урона', slot: 'броня' },
  { perk: 'damage_return_helm', name: 'Возврат урона', slot: 'шлем' },
  { perk: 'regeneration_armor', name: 'Регенерация', slot: 'броня' },
  { perk: 'regeneration_helm', name: 'Регенерация', slot: 'шлем' },
  { perk: 'rejuvenation_armor', name: 'Омоложение', slot: 'броня' },
  { perk: 'rejuvenation_helm', name: 'Омоложение', slot: 'шлем' },
  { perk: 'shielding_armor', name: 'Щит', slot: 'броня' },
  { perk: 'shielding_helm', name: 'Щит', slot: 'шлем' },
  { perk: 'frenzy_defense_armor', name: 'Неистовство', slot: 'броня' },
  { perk: 'frenzy_defense_helm', name: 'Неистовство', slot: 'шлем' },
  { perk: 'magic_pain_recharge_armor', name: 'Восполнение магии', slot: 'броня' },
  { perk: 'magic_pain_recharge_helm', name: 'Восполнение магии', slot: 'шлем' },
  { perk: 'critical_protection_helm', name: 'Защита от критов', slot: 'шлем' },
];

export const BOSS_SLOTS: Array<{ name: string; portrait: string; rarities: RarityId[] }> = [
  { name: 'Архонт Теней', portrait: 'character_shroud', rarities: ['rare', 'epic'] },
  { name: 'Мастер Печатей', portrait: 'character_fanatic', rarities: ['rare', 'epic'] },
  { name: 'Наместник Безвременья', portrait: 'character_emperor', rarities: ['rare', 'epic'] },
  { name: 'Первый Финальный Главарь', portrait: 'character_sadist', rarities: ['epic', 'legendary'] },
  { name: 'Второй Финальный Главарь', portrait: 'character_prince_evil', rarities: ['epic', 'legendary'] },
];

const TIERS: Array<{ rarities: RarityId[]; armor: number; helm: number; ranged: number; magic: number; tactics: Array<'Standard' | 'Careful' | 'Aggressive'> }> = [
  { rarities: ['common'], armor: 35, helm: 30, ranged: 25, magic: 10, tactics: ['Standard'] },
  { rarities: ['common', 'uncommon'], armor: 55, helm: 50, ranged: 45, magic: 25, tactics: ['Standard', 'Careful'] },
  { rarities: ['uncommon', 'rare'], armor: 75, helm: 70, ranged: 60, magic: 40, tactics: ['Standard', 'Aggressive', 'Careful'] },
  { rarities: ['rare', 'epic'], armor: 90, helm: 90, ranged: 75, magic: 60, tactics: ['Aggressive', 'Standard', 'Careful'] },
];

const AGENTS_PER_TIER = 10;
const BOSS_VARIANTS = 4;
export const MAX_TARGETS = 4;

export const ENEMY_AGENTS: EnemyEntry[] = [];
export const ENEMY_BOSSES: EnemyEntry[] = [];

function maybeGear(seed: number, percent: number, list: EnemyGearSlot[]): [EnemyGearSlot | null, number] {
  const [hit, s1] = rngChance(seed, percent);
  if (!hit) return [null, s1];
  const [r, s2] = rngRoll(s1, list.length);
  return [list[r - 1], s2];
}

(() => {
  let seed = 902107;
  let n = 0;
  for (let tier = 0; tier < TIERS.length; tier++) {
    const def = TIERS[tier];
    const weapons = enemyWeaponsOfRarities(def.rarities);
    for (let j = 0; j < AGENTS_PER_TIER; j++) {
      n += 1;
      let r: number;
      [r, seed] = rngRoll(seed, weapons.length);
      const weapon = weapons[r - 1];
      let armor: EnemyGearSlot | null;
      [armor, seed] = maybeGear(seed, def.armor, ARMOR);
      let helm: EnemyGearSlot | null;
      [helm, seed] = maybeGear(seed, def.helm, HELM);
      let ranged: EnemyGearSlot | null;
      [ranged, seed] = maybeGear(seed, def.ranged, RANGED);
      let magic: EnemyGearSlot | null;
      [magic, seed] = maybeGear(seed, def.magic, MAGIC);
      [r, seed] = rngRoll(seed, def.tactics.length);
      ENEMY_AGENTS.push({
        index: n,
        tier: tier + 1,
        name: AGENT_NAMES[n - 1],
        portrait: `agent_${n}`,
        is_boss: false,
        tactic: def.tactics[r - 1],
        weapon,
        armor,
        helm,
        ranged,
        magic,
      });
    }
  }

  let bn = 0;
  for (let slot = 0; slot < BOSS_SLOTS.length; slot++) {
    const def = BOSS_SLOTS[slot];
    const weapons = enemyWeaponsOfRarities(def.rarities);
    for (let variant = 1; variant <= BOSS_VARIANTS; variant++) {
      bn += 1;
      let r: number;
      [r, seed] = rngRoll(seed, weapons.length);
      const weapon = weapons[r - 1];
      [r, seed] = rngRoll(seed, ARMOR.length);
      const armor = ARMOR[r - 1];
      [r, seed] = rngRoll(seed, HELM.length);
      const helm = HELM[r - 1];
      [r, seed] = rngRoll(seed, RANGED.length);
      const ranged = RANGED[r - 1];
      [r, seed] = rngRoll(seed, MAGIC.length);
      const magic = MAGIC[r - 1];
      [r, seed] = rngRoll(seed, ENCHANT_LIST.length);
      const weapon_enchant = ENCHANT_LIST[r - 1];
      [r, seed] = rngRoll(seed, DEFENSE_ENCHANTS.length);
      const defense_enchant = DEFENSE_ENCHANTS[r - 1];
      ENEMY_BOSSES.push({
        index: bn,
        slot: slot + 1,
        variant,
        name: def.name,
        portrait: def.portrait,
        is_boss: true,
        tactic: 'Aggressive',
        weapon,
        armor,
        helm,
        ranged,
        magic,
        weapon_enchant,
        defense_enchant,
      });
    }
  }
})();

export function targetCountFor(stageIndex: number, seed: number): number {
  const most = Math.max(1, Math.min(MAX_TARGETS, Math.floor(stageIndex || 1)));
  if (most <= 1) return 1;
  const [r] = rngRoll(rngMix(seed, 17), 2);
  return r === 1 ? most - 1 : most;
}

export function pickAgentsFor(stageIndex: number, seed: number, count: number): EnemyEntry[] {
  const tier = Math.max(1, Math.min(TIERS.length, Math.floor(stageIndex || 1)));
  const first = (tier - 1) * AGENTS_PER_TIER;
  const pool = ENEMY_AGENTS.slice(first, first + AGENTS_PER_TIER);
  const out: EnemyEntry[] = [];
  let s = rngMix(seed, 29, tier);
  const lim = Math.min(count, pool.length);
  for (let i = 0; i < lim; i++) {
    let r: number;
    [r, s] = rngRoll(s, pool.length);
    out.push(pool.splice(r - 1, 1)[0]);
  }
  return out;
}

export function pickBossFor(slot: number, seed: number): EnemyEntry {
  const s = Math.max(1, Math.min(BOSS_SLOTS.length, slot));
  const [variant] = rngRoll(rngMix(seed, 31, s), BOSS_VARIANTS);
  return ENEMY_BOSSES[(s - 1) * BOSS_VARIANTS + (variant - 1)];
}
