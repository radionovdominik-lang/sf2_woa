import type { LevelReward, VoucherTierId } from './types';

export const MAX_MASTERY_LEVEL = 200;
export const XP_PER_LEVEL = 1000;

// Exact Story-rarity Weapon Milestones (levels 10..200)
export const STORY_WEAPON_MILESTONES: Record<number, string> = {
  10: 'silver_glaive',
  20: 'silver_spear',
  30: 'golden_katana',
  40: 'super_glaive', // Sapphire Fang
  50: 'super_kusarigama', // Blood Reaper
  60: 'ind21_keris', // Krises of an Intercessor
  70: 'c4_z1_warlock_staff', // Shepherd's Staff
  80: 'butcher_knives', // Butcher's Knives
  90: 'super_composite_sword', // Composite Sword
  100: 'power_fists', // Pneumo Fists
  120: 'knuckles_sparks_of_prometheus_25', // Sparks of Prometheus
  140: 'sword_shadow_lord_25', // Shadow Lord
  160: 'new_year_25', // Lost Desire
  180: 'tonfa_guns', // Blaster Tonfas
  200: 'titan_giant_sword', // Titan's Desolator
};

// Exact Story-rarity Magic Milestones (levels 5..195)
export const STORY_MAGIC_MILESTONES: Record<number, string> = {
  5: 'm_fire_pillar',
  15: 'm_lightning_arrow',
  25: 'm_hw17_voodoo', // Dark Blood Magic
  35: 'm_asteroid',
  45: 'm_fire_aura', // Wrath of Flame
  55: 'm_bp_s2_skanda', // Kundalini
  65: 'm_cards_hw_24', // Major Arcana
  75: 'm_c2_z3_sentinel_dragon', // Sentinel's Spirit
  85: 'm_acid_cloud', // Toxic Cloud
  95: 'm_c2_z2_monk_root_stun', // Monk's Amulet
  115: 'm_forest_demon_25', // Requiem
  135: 'm_futurist_25', // Plasma Cutter
  155: 'm_karcer_hunger_set', // Mandibula
  175: 'm_raid_volcano_set', // Roaring Caldera
  195: 'm_sawmill', // Torturer's Rage
};

export function isStoryMilestoneKey(key: string): boolean {
  return (
    Object.values(STORY_WEAPON_MILESTONES).includes(key) ||
    Object.values(STORY_MAGIC_MILESTONES).includes(key)
  );
}

function postMagicVoucherReward(lvl: number): { tier: VoucherTierId; count: number } | null {
  const magicLvl = lvl - 1;
  if (!STORY_MAGIC_MILESTONES[magicLvl]) return null;
  if (lvl >= 100) return { tier: 'epic', count: 3 };
  if (lvl >= 60) return { tier: 'epic', count: 1 };
  if (lvl >= 40) return { tier: 'rare', count: 1 };
  if (lvl >= 15) return { tier: 'uncommon', count: 1 };
  return { tier: 'common', count: 1 };
}

export function getLevelReward(level: number): LevelReward {
  const lvl = Math.max(1, Math.min(MAX_MASTERY_LEVEL, Math.floor(level)));
  const weaponKey = STORY_WEAPON_MILESTONES[lvl];
  if (weaponKey) {
    return { level: lvl, kind: 'item', money: 0, crystals: 0, item_key: weaponKey };
  }
  const magicKey = STORY_MAGIC_MILESTONES[lvl];
  if (magicKey) {
    return { level: lvl, kind: 'item', money: 0, crystals: 0, item_key: magicKey };
  }
  const voucher = postMagicVoucherReward(lvl);
  if (voucher) {
    return {
      level: lvl,
      kind: 'vouchers',
      money: 0,
      crystals: 0,
      voucher_tier: voucher.tier,
      voucher_count: voucher.count,
    };
  }

  // Coins scale cleanly up to 5000 cap at level 200
  const moneyRaw = 200 + Math.round(((lvl - 1) / (MAX_MASTERY_LEVEL - 1)) * 4800);
  const money = Math.min(5000, Math.round(moneyRaw / 50) * 50);

  // In 2 of every 9 levels, grant Blood Crystals scaling from +1 to +10 cap
  const mod9 = ((lvl - 1) % 9) + 1;
  const hasCrystals = mod9 === 3 || mod9 === 7;
  const crystals = hasCrystals ? Math.min(10, 1 + Math.floor(((lvl - 1) / (MAX_MASTERY_LEVEL - 1)) * 9)) : 0;

  return { level: lvl, kind: 'currency', money, crystals };
}

export function getAllLevelRewards(): LevelReward[] {
  const out: LevelReward[] = [];
  for (let i = 1; i <= MAX_MASTERY_LEVEL; i++) {
    out.push(getLevelReward(i));
  }
  return out;
}
