import React from 'react';
import { ArrowLeft, ArrowRight, Store, ShieldAlert, Skull, Sparkles, Check, AlertTriangle } from 'lucide-react';
import { currentTarget, getObjectives, hasMarketAt, isTerritoryAlerted, offerPrestigeQuests } from '../game/engine';
import { rarityMeta } from '../game/catalog';
import { tr, pickText } from '../game/lang';
import { FRAGMENTS_PER_VOUCHER } from '../game/vouchers';
import type { CampaignState, LangCode } from '../game/types';

interface ContractScreenProps {
  state: CampaignState;
  lang: LangCode;
  onSelectPrestige: (questId: string) => void;
  onDepart: () => void;
  onBack: () => void;
}

export const ContractScreen: React.FC<ContractScreenProps> = ({
  state,
  lang,
  onSelectPrestige,
  onDepart,
  onBack,
}) => {
  const target = currentTarget(state, undefined, undefined, lang);
  const obj = getObjectives(state);
  const prestigeOffers = offerPrestigeQuests(state);
  const marketHere = hasMarketAt(state, state.selected_territory_id);
  const alerted = isTerritoryAlerted(state, state.selected_territory_id);

  return (
    <div
      className="relative min-h-[calc(100vh-3.5rem)] w-full p-5 sm:p-8 bg-cover bg-center anim-fade-in"
      style={{ backgroundImage: `url('/textures/fl_room.png')` }}
    >
      <div className="absolute inset-0 bg-[#060B0C]/85 pointer-events-none" />

      <div className="relative z-10 max-w-6xl mx-auto flex flex-col gap-6">
        {/* Header */}
        <div className="flex flex-wrap items-center justify-between gap-4 border-b border-white/15 pb-4">
          <div>
            <div className="text-[11px] font-mono-tech uppercase tracking-[0.2em] text-[#5FF0D0]">
              {target.label} • {tr(target.territory?.name ?? '', lang)}
            </div>
            <h1 className="font-display text-2xl sm:text-4xl font-bold tracking-[0.06em] text-[#F4F7F7] mt-1 flex items-center gap-3">
              {target.is_boss && <Skull className="w-7 h-7 text-[#E9B24A]" />}
              {target.title}
            </h1>
          </div>
          <button
            onClick={onBack}
            className="px-4 py-2 bg-[#121C1D] hover:bg-[#1a2829] border border-white/20 text-xs font-semibold tracking-[0.12em] uppercase flex items-center gap-2 cursor-pointer"
          >
            <ArrowLeft className="w-3.5 h-3.5" />
            {tr('НАЗАД К КАРТЕ', lang)}
          </button>
        </div>

        {alerted && (
          <div className="bg-[#4A1014]/90 border border-[#FF4A55]/75 p-4 flex items-start gap-3 text-xs">
            <AlertTriangle className="w-5 h-5 text-[#FF4A55] shrink-0 mt-0.5" />
            <div className="space-y-1">
              <div className="font-mono-tech font-bold uppercase tracking-[0.14em] text-[#FF4A55]">
                {lang === 'ru' ? 'ВСТРЕВОЖЕННАЯ ТЕРРИТОРИЯ (ALERTED)' : 'ALERTED TERRITORY'}
              </div>
              <div className="text-[#FFD8DA]">
                {target.is_boss
                  ? lang === 'ru'
                    ? 'Босс начинает каждый раунд с 3 стаками суперброни и пассивно лечит 1% HP каждые 3 сек при HP ≤ 30%.'
                    : 'Boss starts each round with 3 Superarmor stacks and regens 1% HP every 3s when HP ≤ 30%.'
                  : lang === 'ru'
                    ? 'Все цели синдиката имеют случайное зачарование оружия и разовое лечение +20% HP при падении до 50% HP.'
                    : 'All syndicate targets carry a random weapon enchantment and a one-time +20% HP heal at 50% HP.'}
              </div>
              <div className="text-[#FF8C94] font-semibold">
                {lang === 'ru'
                  ? 'Поражение на встревоженной территории сбрасывает весь путь в самое начало (Этап 1).'
                  : 'Defeat on an alerted territory resets the run to the very beginning (Stage 1).'}
              </div>
            </div>
          </div>
        )}

        <div className="grid grid-cols-1 lg:grid-cols-12 gap-5">
          {/* Left: Target Roster & Intel */}
          <div className="lg:col-span-7 flex flex-col gap-4">
            <div className="bg-[#0A1422]/90 border border-white/15 p-5 space-y-4">
              <div className="flex items-center justify-between border-b border-white/10 pb-2.5">
                <span className="text-xs font-mono-tech uppercase tracking-[0.16em] text-[#5FF0D0]">
                  {tr('СВЕДЕНИЯ О КОНТРАКТЕ', lang)}
                </span>
                <span className="text-xs font-mono-tech text-[#A9B8B6]">
                  {tr('ЦЕЛЕЙ: ', lang)}
                  {target.target_count}
                </span>
              </div>

              {/* Targets */}
              <div className="space-y-3">
                {target.targets.map((enemy, idx) => {
                  const wMeta = rarityMeta(enemy.weapon.rarity);
                  const gear = [
                    enemy.armor ? tr(enemy.armor.label, lang) : null,
                    enemy.helm ? tr(enemy.helm.label, lang) : null,
                    enemy.ranged ? tr(enemy.ranged.label, lang) : null,
                    enemy.magic ? tr(enemy.magic.label, lang) : null,
                  ].filter(Boolean);

                  return (
                    <div
                      key={`${enemy.name}-${idx}`}
                      className="p-3.5 bg-[#060B0C]/80 border flex flex-col sm:flex-row sm:items-center justify-between gap-3"
                      style={{ borderColor: enemy.is_boss ? '#E9B24A80' : 'rgba(255,255,255,0.12)' }}
                    >
                      <div className="space-y-1">
                        <div className="flex items-center gap-2">
                          <span className="font-display font-bold text-base text-[#F4F7F7]">
                            {tr(enemy.name, lang)}
                          </span>
                          <span className="text-[10px] font-mono-tech uppercase px-1.5 py-0.5 bg-white/10 text-[#A9B8B6]">
                            {enemy.tactic}
                          </span>
                        </div>
                        <div className="text-xs text-[#A9B8B6]">
                          <span style={{ color: wMeta.color }} className="font-semibold">
                            {enemy.weapon.name}
                          </span>
                          {gear.length > 0 && <span> • {gear.join(', ')}</span>}
                        </div>
                        {enemy.is_boss && enemy.weapon_enchant && enemy.defense_enchant && (
                          <div className="text-[11px] font-mono-tech text-[#E9B24A] flex items-center gap-1.5 pt-0.5">
                            <Sparkles className="w-3 h-3" />
                            <span>
                              {tr('Оружие: ', lang)}
                              {tr(enemy.weapon_enchant.name, lang)} •{' '}
                              {enemy.defense_enchant.perk.endsWith('_helm') ? tr('Шлем', lang) : tr('Броня', lang)}:{' '}
                              {tr(enemy.defense_enchant.name, lang)}
                            </span>
                          </div>
                        )}
                      </div>
                    </div>
                  );
                })}
              </div>

              {/* Rewards grid */}
              <div className="grid grid-cols-2 sm:grid-cols-4 gap-2.5 pt-2 text-xs font-mono-tech">
                <div className="p-2.5 bg-white/5 border border-white/10">
                  <div className="text-[10px] text-[#A9B8B6] uppercase">{tr('ДЕНЬГИ', lang)}</div>
                  <div className="font-bold text-[#F4F7F7] mt-0.5">+${target.reward_money}</div>
                </div>
                <div className="p-2.5 bg-white/5 border border-white/10">
                  <div className="text-[10px] text-[#A9B8B6] uppercase">CRYSTALS</div>
                  <div className="font-bold text-[#FF4A55] mt-0.5">+{target.reward_crystals}</div>
                </div>
                <div className="p-2.5 bg-white/5 border border-white/10">
                  <div className="text-[10px] text-[#A9B8B6] uppercase">{tr('ЛЕЧЕНИЕ:', lang)}</div>
                  <div className="font-bold text-[#5FF0D0] mt-0.5">+{target.heal_pp} pp</div>
                </div>
                <div className="p-2.5 bg-white/5 border border-white/10">
                  <div className="text-[10px] text-[#A9B8B6] uppercase">{tr('ОРУЖИЕ:', lang)}</div>
                  <div className="font-bold text-[#E9B24A] mt-0.5">
                    {state.hardmode_active ? 'LEG 10%' : '50/40/30/10%'}
                  </div>
                </div>
              </div>
              <div className="text-[11px] font-mono-tech text-[#A9B8B6]">
                {lang === 'ru'
                  ? 'Максимум 1 предмет за бой • Common 50%, Uncommon 40%, Rare 30%, Epic 10%'
                  : 'Max 1 item per fight • Common 50%, Uncommon 40%, Rare 30%, Epic 10%'}
                {state.stage_index === 5 && !state.hardmode_active
                  ? lang === 'ru'
                    ? ' • Глава 5: 100% Легендарный предмет'
                    : ' • Chapter 5: 100% Legendary reward'
                  : ''}
              </div>

              {marketHere && (
                <div className="p-3 bg-[#150F1E]/95 border border-[#E9B24A]/60 flex items-center gap-3 text-xs text-[#E9B24A]">
                  <Store className="w-5 h-5 shrink-0" />
                  <div>
                    <div className="font-bold uppercase tracking-[0.12em]">{tr('ЧЁРНЫЙ РЫНОК', lang)}</div>
                    <div className="text-[#ECEEF0]/80">{tr('Откроется перед боем, один раз', lang)}</div>
                  </div>
                </div>
              )}
            </div>

            {/* Paid Money Tasks */}
            <div className="bg-[#0A1422]/90 border border-white/15 p-5 space-y-3">
              <div className="text-xs font-mono-tech uppercase tracking-[0.16em] text-[#5FF0D0] border-b border-white/10 pb-2">
                {tr('ОПЛАЧИВАЕМЫЕ ЗАДАНИЯ', lang)}
              </div>
              <div className="grid grid-cols-1 gap-2">
                {obj.payout.map((q) => (
                  <div
                    key={q.id}
                    className="p-3 bg-[#060B0C]/75 border border-white/10 flex items-center justify-between gap-3"
                  >
                    <div className="flex items-center gap-3 min-w-0">
                      <img src={`/textures/fl_ico_${q.tag}.png`} alt="" className="w-5 h-5 opacity-85 shrink-0" />
                      <span className="text-sm text-[#F4F7F7] truncate">{tr(q.title, lang)}</span>
                    </div>
                    <span className="text-xs font-mono-tech font-bold text-[#E9B24A] shrink-0">+${q.money}</span>
                  </div>
                ))}
              </div>
            </div>
          </div>

          {/* Right: Prestige Objectives + Depart */}
          <div className="lg:col-span-5 flex flex-col gap-4">
            <div className="bg-[#0A1422]/90 border border-[#B58CFF]/35 p-5 space-y-3 flex-1">
              <div className="border-b border-white/10 pb-2">
                <div className="text-xs font-mono-tech uppercase tracking-[0.16em] text-[#B58CFF] font-bold">
                  {tr('ПРЕСТИЖ-ЗАДАНИЯ (GUILDED QUESTS)', lang)}
                </div>
                <div className="text-[11px] text-[#A9B8B6] mt-0.5">
                  {lang === 'ru'
                    ? `ЛЮБОЙ КВЕСТ: +1 ЭПИЧ. ЧАСТЬ • +$1,000–2,000 (${FRAGMENTS_PER_VOUCHER} = ВАУЧЕР)`
                    : `ANY QUEST: +1 EPIC PART • +$1,000–2,000 (${FRAGMENTS_PER_VOUCHER} = VOUCHER)`}
                </div>
              </div>

              <div className="space-y-2.5">
                {prestigeOffers.map((q) => {
                  const chosen = state.prestige_selected === q.id;
                  const hc = Boolean(q.is_hardcore);
                  return (
                    <button
                      key={q.id}
                      onClick={() => onSelectPrestige(chosen ? '' : q.id)}
                      className={`w-full p-3.5 text-left border transition-all cursor-pointer ${
                        chosen
                          ? hc
                            ? 'bg-[#D7202C]/22 border-[#E9B24A] shadow-[0_0_20px_rgba(233,178,74,0.25)]'
                            : 'bg-[#B58CFF]/20 border-[#B58CFF] shadow-[0_0_20px_rgba(181,140,255,0.2)]'
                          : hc
                            ? 'bg-[#260E11]/85 border-[#E9B24A]/55 hover:border-[#E9B24A]'
                            : 'bg-[#060B0C]/75 border-white/12 hover:border-[#B58CFF]/50'
                      }`}
                    >
                      <div className="flex items-start justify-between gap-2">
                        <div className="flex items-center gap-2 flex-wrap">
                          <img src={`/textures/fl_ico_${q.tag}.png`} alt="" className="w-4 h-4 opacity-90" />
                          <span className="text-xs font-bold uppercase tracking-[0.08em] text-[#F4F7F7]">
                            {tr(q.title, lang)}
                          </span>
                          {hc && (
                            <span className="px-1.5 py-0.5 text-[9px] font-mono-tech font-bold uppercase bg-[#E03C46] text-white">
                              HARDCORE
                            </span>
                          )}
                        </div>
                        <span
                          className="text-[11px] font-mono-tech font-bold shrink-0"
                          style={{ color: hc ? '#E9B24A' : '#B58CFF' }}
                        >
                          +{q.fragments} {pickText('pt', 'ч.', lang)}
                          {hc ? ' + 47' : ''}
                        </span>
                      </div>
                      <div className="text-xs text-[#A9B8B6] mt-1.5 leading-relaxed">
                        {q.lines.map((l) => tr(l, lang)).join(' ')}
                        {hc && (
                          <span className="block text-[11px] text-[#E9B24A] mt-1">
                            {lang === 'ru'
                              ? '2× части ваучера + 1 токен «47» для рулетки.'
                              : '2× voucher parts + 1 Token "47" for roulette.'}
                          </span>
                        )}
                      </div>
                      {chosen && (
                        <div className="mt-2 text-[10px] font-mono-tech uppercase text-[#B58CFF] flex items-center gap-1">
                          <Check className="w-3 h-3" />
                          {tr('ВЫБРАНО', lang)}
                        </div>
                      )}
                    </button>
                  );
                })}
              </div>
            </div>

            <div className="bg-[#060B0C]/92 border border-[#D7202C]/45 p-5 space-y-3">
              <div className="flex items-start gap-2.5 text-xs text-[#FF4A55]">
                <ShieldAlert className="w-4 h-4 shrink-0 mt-0.5" />
                <span>
                  {tr('При поражении всё, что взято на контракт, пропадает вместе с зачарованием.', lang)}
                </span>
              </div>
              <button
                onClick={onDepart}
                className="w-full py-3.5 bg-[#D7202C] hover:bg-[#eb2d3a] text-white font-bold text-xs tracking-[0.18em] uppercase flex items-center justify-center gap-2.5 shadow-[0_0_28px_rgba(215,32,44,0.35)] transition-all cursor-pointer"
              >
                <span>{marketHere ? tr('ЧЁРНЫЙ РЫНОК', lang) : tr('ОТПРАВИТЬСЯ НА КОНТРАКТ', lang)}</span>
                <ArrowRight className="w-4 h-4" />
              </button>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
};
