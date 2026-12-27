import React, { useEffect, useRef, useState } from 'react';
import { Shield, Swords, Zap, Wind, Flag, Sparkles, Crosshair, AlertTriangle } from 'lucide-react';
import {
  currentTarget,
  equippedItem,
  getObjectives,
  isTerritoryAlerted,
  itemPowerOf,
  liveQuestStatus,
} from '../game/engine';
import { ENCHANT_LIST, ENEMY_ENCHANT_MULT, LIFESTEAL_HEAL_PCT, getEnchant } from '../game/vouchers';
import { tr, pickText } from '../game/lang';
import { BarcodeHealthBar } from './BarcodeHealthBar';
import type { CampaignState, FightStats, GameSettings, LangCode } from '../game/types';

interface FightScreenProps {
  state: CampaignState;
  settings: GameSettings;
  lang: LangCode;
  onVictory: (stats: FightStats) => void;
  onDefeat: (result: 'loss' | 'surrender') => void;
}

export const FightScreen: React.FC<FightScreenProps> = ({
  state,
  settings,
  lang,
  onVictory,
  onDefeat,
}) => {
  const target = currentTarget(state, undefined, undefined, lang);
  const obj = getObjectives(state);
  const alerted = isTerritoryAlerted(state, state.selected_territory_id);
  const eqWeapon = equippedItem(state, 'weapon');
  const eqRanged = equippedItem(state, 'ranged');
  const eqMagic = equippedItem(state, 'magic');
  const playerEnch = eqWeapon?.enchantment_id ? getEnchant(eqWeapon.enchantment_id) : undefined;
  const weaponPower = eqWeapon ? itemPowerOf(eqWeapon) : 0.85;

  const [targetIdx, setTargetIdx] = useState(0);
  const [roundNum, setRoundNum] = useState(1);
  const maxRounds = target.is_boss ? 2 : 1;

  const [playerHp, setPlayerHp] = useState(Math.max(10, state.player_hp_pct));
  const [enemyHp, setEnemyHp] = useState(100);
  const [magicCharge, setMagicCharge] = useState(25);
  const [rangedAmmo, setRangedAmmo] = useState(3);
  const [enemyStunTurns, setEnemyStunTurns] = useState(0);
  const [enemyDot, setEnemyDot] = useState(0);
  const [enemyWeak, setEnemyWeak] = useState(0);
  const [playerFrenzy, setPlayerFrenzy] = useState(0);
  const [superArmor, setSuperArmor] = useState(() => (alerted && target.is_boss ? 3 : 0));
  const [syndicateHealUsed, setSyndicateHealUsed] = useState(false);
  const [shake, setShake] = useState<'none' | 'player' | 'enemy'>('none');
  const [busy, setBusy] = useState(false);
  const [logs, setLogs] = useState<string[]>([
    `${pickText('Encounter started:', 'Контракт начат:', lang)} ${target.title}${
      alerted ? (lang === 'ru' ? ' [ТРЕВОГА]' : ' [ALERTED]') : ''
    }`,
  ]);

  const [stats, setStats] = useState<FightStats>({
    valid: true,
    frames: 0,
    targets: target.target_count,
    rounds: maxRounds,
    hits_dealt: 0,
    weapon_hits: 0,
    head_hits: 0,
    crits: 0,
    blocks: 0,
    dodges: 0,
    hits_taken: 0,
    max_combo: 0,
    cur_combo: 0,
    first_blood: false,
    any_hit: false,
    hp_pct: Math.max(10, state.player_hp_pct),
    hp: Math.max(10, state.player_hp_pct) / 100,
    op_hp: 1,
  });

  const statsRef = useRef(stats);
  statsRef.current = stats;

  // Real-time fight frame ticker (60 ticks/sec scaled cleanly)
  useEffect(() => {
    const id = window.setInterval(() => {
      setStats((prev) => ({
        ...prev,
        frames: prev.frames + 30, // 0.5s per real 0.5s
      }));
    }, 500);
    return () => window.clearInterval(id);
  }, []);

  const currentEnemy = target.targets[Math.min(targetIdx, target.targets.length - 1)];

  // Alerted syndicate gets 1 random weapon enchantment
  const enemyWeaponEnch = currentEnemy.is_boss
    ? currentEnemy.weapon_enchant
    : alerted
      ? ENCHANT_LIST[(state.rng_seed + targetIdx * 7) % ENCHANT_LIST.length]
      : undefined;

  const addLog = (msg: string) => {
    setLogs((prev) => [msg, ...prev].slice(0, 6));
  };

  // Alerted boss passive regen: +1% HP every 3 seconds when HP <= 30%
  useEffect(() => {
    if (!alerted || !currentEnemy.is_boss) return;
    const id = window.setInterval(() => {
      setEnemyHp((hp) => {
        if (hp > 0 && hp <= 30) {
          addLog(
            lang === 'ru'
              ? '[ТРЕВОГА] Босс восстановил +1% HP (регенерация).'
              : '[ALERTED] Boss regenerated +1% HP.'
          );
          return Math.min(100, hp + 1);
        }
        return hp;
      });
    }, 3000);
    return () => window.clearInterval(id);
  }, [alerted, currentEnemy.is_boss, lang]);

  const triggerShake = (who: 'player' | 'enemy') => {
    setShake(who);
    window.setTimeout(() => setShake('none'), 300);
  };

  const finishOrAdvanceEnemy = (nextStats: FightStats) => {
    if (roundNum < maxRounds) {
      setRoundNum((r) => r + 1);
      setEnemyHp(100);
      setEnemyDot(0);
      setEnemyStunTurns(0);
      setSyndicateHealUsed(false);
      if (alerted && currentEnemy.is_boss) setSuperArmor(3);
      addLog(`${pickText('Round', 'Раунд', lang)} ${roundNum + 1} / ${maxRounds}`);
      return;
    }
    if (targetIdx + 1 < target.targets.length) {
      const nextIsBoss = target.targets[targetIdx + 1].is_boss;
      setTargetIdx((i) => i + 1);
      setRoundNum(1);
      setEnemyHp(100);
      setEnemyDot(0);
      setEnemyStunTurns(0);
      setSyndicateHealUsed(false);
      setSuperArmor(alerted && nextIsBoss ? 3 : 0);
      setRangedAmmo(3);
      addLog(`${pickText('Next target:', 'Следующая цель:', lang)} ${tr(target.targets[targetIdx + 1].name, lang)}`);
      return;
    }
    onVictory(nextStats);
  };

  const executeTurn = (action: 'weapon' | 'head' | 'fists' | 'ranged' | 'magic' | 'block' | 'dodge') => {
    if (busy) return;
    setBusy(true);

    let nextPlayerHp = playerHp;
    let nextEnemyHp = enemyHp;
    let nextMagic = magicCharge;
    let nextRanged = rangedAmmo;
    let nextStun = enemyStunTurns;
    let nextDot = enemyDot;
    let nextWeak = enemyWeak;
    let nextFrenzy = playerFrenzy;
    let nextArmor = superArmor;
    let nextHealUsed = syndicateHealUsed;

    const s: FightStats = { ...statsRef.current };
    const markFirst = (byPlayer: boolean) => {
      if (!s.any_hit) {
        s.any_hit = true;
        if (byPlayer) s.first_blood = true;
      }
    };

    const critChance = 0.16 + (playerEnch?.id === 'precision' ? 0.2 : 0) + (action === 'head' ? 0.08 : 0);
    const enemyDmgBase = target.is_boss ? 16 : 9 + Math.min(8, (state.stage_index - 1) * 2);
    const enemyMult = nextWeak > 0 ? 0.65 : 1;
    const playerMult = weaponPower * (nextFrenzy > 0 ? 1.4 : 1);

    const applyBossArmor = (rawDmg: number): { dmg: number; armored: boolean } => {
      if (nextArmor > 0) {
        nextArmor -= 1;
        return { dmg: Math.max(1, Math.round(rawDmg * 0.45)), armored: true };
      }
      return { dmg: rawDmg, armored: false };
    };

    // Player action
    if (action === 'weapon' || action === 'head' || action === 'fists') {
      const isCrit = Math.random() < critChance;
      const isHead = action === 'head' && Math.random() < 0.78;
      let rawDmg = action === 'fists' ? 11 : action === 'head' ? 18 : 16;
      rawDmg = Math.round(rawDmg * (action === 'fists' ? 1 : playerMult) * (isCrit ? 1.55 : 1) * (isHead ? 1.18 : 1));
      if (!eqWeapon && action !== 'fists') rawDmg = Math.max(8, Math.round(rawDmg * 0.72));
      const { dmg, armored } = applyBossArmor(rawDmg);

      nextEnemyHp = Math.max(0, nextEnemyHp - dmg);
      nextMagic = Math.min(100, nextMagic + (playerEnch?.id === 'magic_recharge' ? 28 : 14));
      s.hits_dealt += 1;
      if (action !== 'fists' && eqWeapon) s.weapon_hits += 1;
      if (isHead) s.head_hits += 1;
      if (isCrit) s.crits += 1;
      s.cur_combo += 1;
      if (s.cur_combo > s.max_combo) s.max_combo = s.cur_combo;
      markFirst(true);
      triggerShake('enemy');

      let note = `${
        action === 'fists'
          ? pickText('Fist strike', 'Удар кулаками', lang)
          : isHead
            ? pickText('Head hit', 'Удар в голову', lang)
            : pickText('Weapon strike', 'Удар оружием', lang)
      }: -${dmg}${isCrit ? ' CRIT!' : ''}${armored ? (lang === 'ru' ? ' [СУПЕРБРОНЯ]' : ' [ARMOR]') : ''}`;

      // Trigger weapon enchantment (rare/epic nerfed to 10%, lifesteal heals 15%)
      if (action !== 'fists' && eqWeapon && playerEnch && Math.random() < playerEnch.chance) {
        if (playerEnch.id === 'bleeding' || playerEnch.id === 'poison' || playerEnch.id === 'time_bomb') {
          nextDot = 3;
          note += ` [${tr(playerEnch.name, lang)}]`;
        } else if (playerEnch.id === 'stun') {
          nextStun = 1;
          note += ` [${tr(playerEnch.name, lang)}]`;
        } else if (playerEnch.id === 'lifesteal') {
          const heal = Math.max(1, Math.round(dmg * LIFESTEAL_HEAL_PCT));
          nextPlayerHp = Math.min(100, nextPlayerHp + heal);
          note += ` [+${heal} HP]`;
        } else if (playerEnch.id === 'weakness' || playerEnch.id === 'enfeeble') {
          nextWeak = 2;
          note += ` [${tr(playerEnch.name, lang)}]`;
        } else if (playerEnch.id === 'frenzy' || playerEnch.id === 'overheat') {
          nextFrenzy = 2;
          note += ` [${tr(playerEnch.name, lang)}]`;
        } else if (playerEnch.id === 'bloodrage') {
          nextPlayerHp = Math.max(1, nextPlayerHp - 4);
          nextEnemyHp = Math.max(0, nextEnemyHp - 14);
          note += ` [${tr(playerEnch.name, lang)} -14]`;
        }
      }
      addLog(note);
    } else if (action === 'ranged' && eqRanged && nextRanged > 0) {
      nextRanged -= 1;
      const { dmg, armored } = applyBossArmor(Math.round(14 * itemPowerOf(eqRanged)));
      nextEnemyHp = Math.max(0, nextEnemyHp - dmg);
      s.hits_dealt += 1;
      s.cur_combo += 1;
      if (s.cur_combo > s.max_combo) s.max_combo = s.cur_combo;
      markFirst(true);
      triggerShake('enemy');
      addLog(`${eqRanged.name}: -${dmg}${armored ? ' [ARMOR]' : ''}`);
    } else if (action === 'magic' && eqMagic && nextMagic >= 100) {
      nextMagic = 0;
      const { dmg, armored } = applyBossArmor(Math.round(30 * itemPowerOf(eqMagic)));
      nextEnemyHp = Math.max(0, nextEnemyHp - dmg);
      s.hits_dealt += 1;
      s.cur_combo += 1;
      if (s.cur_combo > s.max_combo) s.max_combo = s.cur_combo;
      markFirst(true);
      triggerShake('enemy');
      addLog(`${eqMagic.name}: -${dmg}${armored ? ' [ARMOR]' : ''}`);
    } else if (action === 'block') {
      s.blocks += 1;
      addLog(pickText('Guard raised — incoming hit blocked.', 'Блок поставлен — удар заблокирован.', lang));
    } else if (action === 'dodge') {
      s.dodges += 1;
      nextMagic = Math.min(100, nextMagic + 10);
      addLog(pickText('Shadow step — attack evaded.', 'Уклонение — атака прошла мимо.', lang));
    }

    // Apply DoT on enemy
    if (nextDot > 0 && nextEnemyHp > 0) {
      nextEnemyHp = Math.max(0, nextEnemyHp - 7);
      nextDot -= 1;
      addLog(`${pickText('DoT damage', 'Периодический урон', lang)}: -7`);
    }

    // Alerted Syndicate one-time 20% HP heal when dropping to <= 50% HP
    if (alerted && !currentEnemy.is_boss && !nextHealUsed && nextEnemyHp > 0 && nextEnemyHp <= 50) {
      nextHealUsed = true;
      nextEnemyHp = Math.min(100, nextEnemyHp + 20);
      addLog(
        lang === 'ru'
          ? '[ТРЕВОГА] Синдикат разово восстановил +20% HP!'
          : '[ALERTED] Syndicate triggered one-time +20% HP heal!'
      );
    }

    // Boss defense enchantment (halved chance via ENEMY_ENCHANT_MULT)
    if (currentEnemy.is_boss && nextEnemyHp > 0 && currentEnemy.defense_enchant) {
      if (currentEnemy.defense_enchant.perk.includes('regeneration') && Math.random() < 0.25 * ENEMY_ENCHANT_MULT) {
        nextEnemyHp = Math.min(100, nextEnemyHp + 5);
        addLog(`${tr(currentEnemy.defense_enchant.name, lang)}: +5`);
      } else if (
        currentEnemy.defense_enchant.perk.includes('damage_return') &&
        action !== 'block' &&
        action !== 'dodge' &&
        Math.random() < 0.22 * ENEMY_ENCHANT_MULT
      ) {
        nextPlayerHp = Math.max(1, nextPlayerHp - 4);
      }
    }

    // Check enemy defeat before counter
    if (nextEnemyHp <= 0) {
      const finStats: FightStats = {
        ...s,
        hp_pct: nextPlayerHp,
        hp: nextPlayerHp / 100,
        op_hp: 0,
      };
      setStats(finStats);
      setPlayerHp(nextPlayerHp);
      setEnemyHp(0);
      setMagicCharge(nextMagic);
      setRangedAmmo(nextRanged);
      setSuperArmor(nextArmor);
      setSyndicateHealUsed(nextHealUsed);
      window.setTimeout(() => {
        finishOrAdvanceEnemy(finStats);
        setBusy(false);
      }, 260);
      return;
    }

    // Enemy counter turn (weapon enchants halved via ENEMY_ENCHANT_MULT)
    if (nextStun > 0) {
      nextStun -= 1;
      addLog(pickText('Enemy stunned — misses turn!', 'Враг оглушён и пропускает ход!', lang));
    } else if (action === 'block') {
      const chip = Math.max(1, Math.round(enemyDmgBase * 0.2 * enemyMult));
      nextPlayerHp = Math.max(1, nextPlayerHp - chip);
      s.cur_combo = 0;
    } else if (action === 'dodge') {
      // No damage taken, combo preserved!
    } else if (Math.random() < 0.72) {
      let hitDmg = Math.max(4, Math.round((enemyDmgBase + (Math.random() * 5 - 2)) * enemyMult));
      let extra = '';
      if (enemyWeaponEnch && Math.random() < enemyWeaponEnch.chance * ENEMY_ENCHANT_MULT) {
        hitDmg = Math.round(hitDmg * 1.25);
        extra = ` [${tr(enemyWeaponEnch.name, lang)}]`;
      }
      nextPlayerHp = Math.max(0, nextPlayerHp - hitDmg);
      s.hits_taken += 1;
      s.cur_combo = 0;
      markFirst(false);
      triggerShake('player');
      addLog(`${tr(currentEnemy.name, lang)}: -${hitDmg} HP${extra}`);
    }

    if (nextWeak > 0) nextWeak -= 1;
    if (nextFrenzy > 0) nextFrenzy -= 1;

    setSuperArmor(nextArmor);
    setSyndicateHealUsed(nextHealUsed);

    const updatedStats: FightStats = {
      ...s,
      hp_pct: nextPlayerHp,
      hp: nextPlayerHp / 100,
      op_hp: nextEnemyHp / 100,
    };

    setStats(updatedStats);
    setPlayerHp(nextPlayerHp);
    setEnemyHp(nextEnemyHp);
    setMagicCharge(nextMagic);
    setRangedAmmo(nextRanged);
    setEnemyStunTurns(nextStun);
    setEnemyDot(nextDot);
    setEnemyWeak(nextWeak);
    setPlayerFrenzy(nextFrenzy);

    if (nextPlayerHp <= 0) {
      window.setTimeout(() => {
        onDefeat('loss');
      }, 320);
      return;
    }

    window.setTimeout(() => setBusy(false), 180);
  };

  const trackedQuests = [
    ...(obj.prestige ? [{ def: obj.prestige, kind: 'prestige' as const }] : []),
    ...obj.payout.map((p) => ({ def: p, kind: 'payout' as const })),
  ];

  return (
    <div
      className="relative min-h-[calc(100vh-3.5rem)] w-full p-4 sm:p-6 bg-cover bg-center flex flex-col justify-between anim-fade-in"
      style={{ backgroundImage: `url('/textures/fl_room.png')` }}
    >
      <div className="absolute inset-0 bg-gradient-to-b from-[#040708]/92 via-[#070B0C]/65 to-[#040708]/95 pointer-events-none" />

      <div className="relative z-10 max-w-6xl w-full mx-auto flex flex-col gap-5 flex-1">
        {/* Barcode Health Bars */}
        {settings.hp_bars ? (
          <div className="grid grid-cols-1 md:grid-cols-2 gap-4 items-center">
            <BarcodeHealthBar
              side="left"
              share={playerHp / 100}
              scarPct={state.player_hp_pct}
              label={pickText('YOU', 'ТЫ', lang)}
            />
            <BarcodeHealthBar
              side="right"
              share={enemyHp / 100}
              isBoss={currentEnemy.is_boss}
              label={`${tr(currentEnemy.name, lang)} (${targetIdx + 1}/${target.targets.length} • R${roundNum}/${maxRounds})`}
            />
          </div>
        ) : (
          <div className="grid grid-cols-2 gap-4 font-mono-tech text-sm">
            <div className="p-2.5 bg-black/70 border border-white/15">
              HP: <span className="font-bold text-[#5FF0D0]">{playerHp}%</span>
            </div>
            <div className="p-2.5 bg-black/70 border border-white/15 text-right">
              {tr(currentEnemy.name, lang)}: <span className="font-bold text-[#FF4A55]">{enemyHp}%</span>
            </div>
          </div>
        )}

        {/* Arena Center: Fighter vs Enemy + Live Task HUD */}
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-5 my-auto">
          <div className="lg:col-span-8 flex flex-col gap-4">
            <div className="bg-[#060B0C]/72 border border-white/15 p-6 sm:p-8 flex flex-col sm:flex-row items-center justify-between gap-6">
              {/* Player card */}
              <div
                className={`flex-1 w-full p-4 bg-[#0A1213]/85 border border-[#5FF0D0]/30 space-y-2 ${
                  shake === 'player' ? 'anim-shake border-[#FF4A55]' : ''
                }`}
              >
                <div className="text-[10px] font-mono-tech uppercase tracking-[0.18em] text-[#5FF0D0]">
                  {pickText('CONTRACTOR', 'НАЁМНИК', lang)}
                </div>
                <div className="font-display text-lg font-bold text-[#F4F7F7]">
                  {eqWeapon ? eqWeapon.name : tr('БЕЗ ОРУЖИЯ (КУЛАКИ)', lang)}
                </div>
                {playerEnch && (
                  <div className="text-xs text-[#B58CFF] flex items-center gap-1">
                    <Sparkles className="w-3.5 h-3.5" />
                    {tr(playerEnch.name, lang)}
                  </div>
                )}
                <div className="pt-1 space-y-1 text-[11px] font-mono-tech text-[#A9B8B6]">
                  <div>
                    {pickText('COMBO', 'СЕРИЯ', lang)}:{' '}
                    <span className="text-[#E9B24A] font-bold">{stats.cur_combo}</span> (max {stats.max_combo})
                  </div>
                  <div className="flex items-center gap-2">
                    <span>{pickText('MAGIC', 'МАГИЯ', lang)}:</span>
                    <div className="flex-1 h-1.5 bg-white/10 overflow-hidden">
                      <div
                        className="h-full bg-[#B58CFF] transition-all"
                        style={{ width: `${magicCharge}%` }}
                      />
                    </div>
                    <span>{magicCharge}%</span>
                  </div>
                </div>
              </div>

              <div className="font-display text-xl font-bold text-[#D7202C] tracking-[0.2em]">VS</div>

              {/* Enemy card */}
              <div
                className={`flex-1 w-full p-4 bg-[#0A1213]/85 border space-y-2 ${
                  shake === 'enemy' ? 'anim-shake border-[#5FF0D0]' : currentEnemy.is_boss ? 'border-[#E9B24A]/60' : 'border-[#D7202C]/40'
                }`}
              >
                <div className="flex items-center justify-between text-[10px] font-mono-tech uppercase tracking-[0.18em]">
                  <span style={{ color: currentEnemy.is_boss ? '#E9B24A' : '#FF4A55' }}>
                    {currentEnemy.is_boss ? tr('ГЛАВАРЬ', lang) : tr('СИНДИКАТ', lang)}
                  </span>
                  <span className="text-[#A9B8B6]">{currentEnemy.tactic}</span>
                </div>
                <div className="font-display text-lg font-bold text-[#F4F7F7]">
                  {tr(currentEnemy.name, lang)}
                </div>
                <div className="text-xs text-[#A9B8B6]">{currentEnemy.weapon.name}</div>
                {alerted && (
                  <div className="flex flex-wrap gap-1.5 pt-0.5 text-[10px] font-mono-tech">
                    <span className="px-1.5 py-0.5 bg-[#D7202C]/25 border border-[#FF4A55]/70 text-[#FF4A55] font-bold flex items-center gap-1">
                      <AlertTriangle className="w-3 h-3" />
                      {lang === 'ru' ? 'ТРЕВОГА' : 'ALERTED'}
                    </span>
                    {currentEnemy.is_boss ? (
                      <>
                        <span className="px-1.5 py-0.5 bg-[#E9B24A]/20 border border-[#E9B24A]/60 text-[#E9B24A]">
                          {lang === 'ru' ? `СУПЕРБРОНЯ: ${superArmor}` : `ARMOR: ${superArmor}`}
                        </span>
                        <span className="px-1.5 py-0.5 bg-[#5FF0D0]/15 border border-[#5FF0D0]/50 text-[#5FF0D0]">
                          1%/3s ≤30%
                        </span>
                      </>
                    ) : (
                      <span className="px-1.5 py-0.5 bg-[#5FF0D0]/15 border border-[#5FF0D0]/50 text-[#5FF0D0]">
                        {syndicateHealUsed
                          ? lang === 'ru'
                            ? '+20% ИСПОЛЬЗ.'
                            : '+20% USED'
                          : lang === 'ru'
                            ? '+20% НА 50% HP'
                            : '+20% AT 50% HP'}
                      </span>
                    )}
                  </div>
                )}
                {(enemyWeaponEnch || (currentEnemy.is_boss && currentEnemy.defense_enchant)) && (
                  <div className="text-[11px] font-mono-tech text-[#E9B24A]">
                    {enemyWeaponEnch ? `${tr(enemyWeaponEnch.name, lang)} (×0.5)` : ''}
                    {enemyWeaponEnch && currentEnemy.is_boss && currentEnemy.defense_enchant ? ' • ' : ''}
                    {currentEnemy.is_boss && currentEnemy.defense_enchant
                      ? `${tr(currentEnemy.defense_enchant.name, lang)} (×0.5)`
                      : ''}
                  </div>
                )}
              </div>
            </div>

            {/* Action Deck */}
            <div className="grid grid-cols-2 sm:grid-cols-4 gap-2.5">
              <button
                disabled={busy}
                onClick={() => executeTurn('weapon')}
                className="p-3 bg-[#121C1D] hover:bg-[#1a2b2d] border border-[#5FF0D0]/45 text-left flex flex-col gap-1 transition-all cursor-pointer disabled:opacity-50"
              >
                <div className="flex items-center gap-1.5 text-xs font-bold text-[#5FF0D0]">
                  <Swords className="w-4 h-4" />
                  <span>{pickText('STRIKE', 'УДАР', lang)}</span>
                </div>
                <span className="text-[10px] font-mono-tech text-[#A9B8B6]">
                  {eqWeapon ? pickText('Weapon hit', 'Оружием', lang) : pickText('Unarmed', 'Кулаками', lang)}
                </span>
              </button>

              <button
                disabled={busy}
                onClick={() => executeTurn('head')}
                className="p-3 bg-[#121C1D] hover:bg-[#23191b] border border-[#D7202C]/55 text-left flex flex-col gap-1 transition-all cursor-pointer disabled:opacity-50"
              >
                <div className="flex items-center gap-1.5 text-xs font-bold text-[#FF4A55]">
                  <Crosshair className="w-4 h-4" />
                  <span>{pickText('HEAD HIT', 'В ГОЛОВУ', lang)}</span>
                </div>
                <span className="text-[10px] font-mono-tech text-[#A9B8B6]">
                  {pickText('High crit', 'Крит выше', lang)}
                </span>
              </button>

              <button
                disabled={busy}
                onClick={() => executeTurn('block')}
                className="p-3 bg-[#121C1D] hover:bg-[#1a2829] border border-white/25 text-left flex flex-col gap-1 transition-all cursor-pointer disabled:opacity-50"
              >
                <div className="flex items-center gap-1.5 text-xs font-bold text-[#F4F7F7]">
                  <Shield className="w-4 h-4" />
                  <span>{pickText('BLOCK', 'БЛОК', lang)}</span>
                </div>
                <span className="text-[10px] font-mono-tech text-[#A9B8B6]">
                  {pickText('Reduce dmg', 'Защита', lang)}
                </span>
              </button>

              <button
                disabled={busy}
                onClick={() => executeTurn('dodge')}
                className="p-3 bg-[#121C1D] hover:bg-[#1a2829] border border-white/25 text-left flex flex-col gap-1 transition-all cursor-pointer disabled:opacity-50"
              >
                <div className="flex items-center gap-1.5 text-xs font-bold text-[#5FF0D0]">
                  <Wind className="w-4 h-4" />
                  <span>{pickText('DODGE', 'УКЛОНЕНИЕ', lang)}</span>
                </div>
                <span className="text-[10px] font-mono-tech text-[#A9B8B6]">
                  {pickText('Keep combo', 'Без урона', lang)}
                </span>
              </button>

              <button
                disabled={busy}
                onClick={() => executeTurn('fists')}
                className="p-2.5 bg-[#0A1213] hover:bg-white/10 border border-white/15 text-xs font-semibold text-[#F4F7F7] flex items-center justify-center gap-1.5 cursor-pointer disabled:opacity-50"
              >
                {pickText('Fists Strike', 'Кулаками', lang)}
              </button>

              <button
                disabled={busy || !eqRanged || rangedAmmo < 1}
                onClick={() => executeTurn('ranged')}
                className="p-2.5 bg-[#0A1213] hover:bg-white/10 border border-white/15 text-xs font-semibold text-[#E9B24A] flex items-center justify-center gap-1.5 cursor-pointer disabled:opacity-35"
              >
                {pickText('Ranged', 'Бросок', lang)} ({eqRanged ? rangedAmmo : 0})
              </button>

              <button
                disabled={busy || !eqMagic || magicCharge < 100}
                onClick={() => executeTurn('magic')}
                className="p-2.5 bg-[#0A1213] hover:bg-[#B58CFF]/20 border border-[#B58CFF]/45 text-xs font-semibold text-[#B58CFF] flex items-center justify-center gap-1.5 cursor-pointer disabled:opacity-35"
              >
                <Zap className="w-3.5 h-3.5" />
                {pickText('Magic', 'Магия', lang)}
              </button>

              <button
                disabled={busy}
                onClick={() => onDefeat('surrender')}
                className="p-2.5 bg-[#5A1418]/70 hover:bg-[#D7202C] border border-[#D7202C]/60 text-xs font-semibold text-white flex items-center justify-center gap-1.5 cursor-pointer disabled:opacity-50"
              >
                <Flag className="w-3.5 h-3.5" />
                {pickText('Surrender', 'Сдаться', lang)}
              </button>
            </div>

            {/* Combat Feed */}
            <div className="bg-[#060B0C]/85 border border-white/10 p-3 font-mono-tech text-xs space-y-1">
              {logs.map((line, i) => (
                <div key={i} className={i === 0 ? 'text-[#F4F7F7] font-semibold' : 'text-[#63726F]'}>
                  {line}
                </div>
              ))}
            </div>
          </div>

          {/* Live Fight HUD Objective Tracker */}
          {settings.fight_hud && (
            <div className="lg:col-span-4 bg-[#060B0C]/88 border border-white/15 p-4 flex flex-col gap-3 self-start">
              <div className="text-[11px] font-mono-tech uppercase tracking-[0.18em] text-[#5FF0D0] border-b border-white/10 pb-2">
                {tr('ЗАДАНИЯ', lang)}
              </div>
              <div className="space-y-2">
                {trackedQuests.map(({ def, kind }) => {
                  const live = liveQuestStatus(def, stats, lang);
                  const color =
                    live.status === 'done'
                      ? '#5FF0D0'
                      : live.status === 'failed'
                        ? '#FF4A55'
                        : live.status === 'risk'
                          ? '#E9B24A'
                          : kind === 'prestige'
                            ? '#B58CFF'
                            : '#F4F7F7';
                  return (
                    <div
                      key={def.id}
                      className="p-2.5 bg-white/5 border border-white/10 flex items-center justify-between gap-2 text-xs"
                    >
                      <div className="flex items-center gap-2 min-w-0">
                        <img src={`/textures/fl_ico_${def.tag}.png`} alt="" className="w-4 h-4 shrink-0 opacity-85" />
                        <span className="truncate" style={{ color }}>
                          {tr(def.title, lang)}
                        </span>
                      </div>
                      <span className="font-mono-tech text-[11px] shrink-0 font-bold" style={{ color }}>
                        {live.status === 'done'
                          ? 'OK'
                          : live.status === 'failed'
                            ? '✕'
                            : live.text || '•'}
                      </span>
                    </div>
                  );
                })}
              </div>
            </div>
          )}
        </div>
      </div>
    </div>
  );
};
