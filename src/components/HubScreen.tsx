import React from 'react';
import { BookOpen, Globe, Shield, ArrowRight, Swords, Sparkles } from 'lucide-react';
import { tr, pickText } from '../game/lang';
import { getContractPack } from '../game/data';
import { rarityMeta } from '../game/catalog';
import {
  contractPhase,
  currentTarget,
  equippedItem,
  hasMarketAt,
  itemPowerOf,
  ownedCount,
  totalCatalogCount,
} from '../game/engine';
import { getEnchant, totalFragments, totalVouchers } from '../game/vouchers';
import { BarcodeHealthBar } from './BarcodeHealthBar';
import type { CampaignState, LangCode, ScreenId } from '../game/types';

interface HubScreenProps {
  state: CampaignState;
  lang: LangCode;
  onNavigate: (s: ScreenId) => void;
}

export const HubScreen: React.FC<HubScreenProps> = ({ state, lang, onNavigate }) => {
  const phase = contractPhase(state);
  const pack = getContractPack(state.campaign_pack_id);
  const target = phase === 'ready' ? currentTarget(state, undefined, undefined, lang) : null;
  const totalOwned = ownedCount(state);
  const totalCat = totalCatalogCount();

  const eqWeapon = equippedItem(state, 'weapon');
  const eqRanged = equippedItem(state, 'ranged');
  const eqMagic = equippedItem(state, 'magic');

  const headline =
    phase === 'choose_pack'
      ? tr('ВЫБЕРИ КНИГУ КОНТРАКТОВ', lang)
      : phase === 'choose_territory'
        ? tr('ВЫБЕРИ КОНТРАКТ НА КАРТЕ', lang)
        : `${tr('ПОДГОТОВЬСЯ И ОТПРАВЛЯЙСЯ: ', lang)}${target?.title ?? ''}`;

  const subline =
    phase === 'choose_pack'
      ? tr('Новый этап. На столе лежат книги контрактов: открой, изучи и возьми одну.', lang)
      : phase === 'choose_territory'
        ? tr('Задания необязательны, но за них хорошо платят. Открой карту и выбери регион.', lang)
        : tr('Контракт выбран. Проверь снаряжение на стене и отправляйся с карты.', lang);

  const primaryAction =
    phase === 'choose_pack'
      ? { label: tr('КНИГИ КОНТРАКТОВ', lang), to: 'books' as ScreenId, icon: <BookOpen className="w-4 h-4" /> }
      : phase === 'choose_territory'
        ? { label: tr('КАРТА КОНТРАКТОВ', lang), to: 'map' as ScreenId, icon: <Globe className="w-4 h-4" /> }
        : { label: tr('ПОДРОБНОСТИ', lang), to: 'contract' as ScreenId, icon: <Swords className="w-4 h-4" /> };

  return (
    <div
      className="relative min-h-[calc(100vh-3.5rem)] w-full flex flex-col justify-between p-5 sm:p-8 lg:p-10 bg-cover bg-center anim-fade-in"
      style={{ backgroundImage: `url('/textures/fl_room.png')` }}
    >
      <div className="absolute inset-0 bg-gradient-to-t from-[#070B0C]/95 via-[#070B0C]/55 to-[#070B0C]/65 pointer-events-none" />

      <div className="relative z-10 max-w-6xl w-full mx-auto flex flex-col gap-6">
        {/* Status strip */}
        <div className="flex flex-wrap items-center justify-between gap-4 border-b border-white/15 pb-4">
          <div className="space-y-1">
            <div className="text-[11px] font-mono-tech tracking-[0.2em] uppercase text-[#5FF0D0]">
              {pack.id
                ? `${tr('ОПЕРАТИВНАЯ КАРТА  •  ', lang)}${tr(pack.pack_name, lang)}`
                : tr('ОПЕРАТИВНАЯ КАРТА  •  КНИГА НЕ ВЫБРАНА', lang)}
            </div>
            <h1 className="font-display text-2xl sm:text-4xl font-bold tracking-[0.06em] text-[#F4F7F7]">
              {headline}
            </h1>
            <p className="text-sm text-[#A9B8B6] max-w-2xl">{subline}</p>
            {(state.hardmode_active || state.alerted_territories.length > 0 || state.lost_story_keys.length > 0) && (
              <div className="flex flex-wrap gap-2 pt-1 text-[10px] font-mono-tech uppercase">
                {state.hardmode_active && (
                  <span className="px-2 py-0.5 bg-[#5A1418] border border-[#E9B24A]/60 text-[#E9B24A] font-bold">
                    HARDMODE • 10% LEG
                  </span>
                )}
                {state.alerted_territories.length > 0 && (
                  <span className="px-2 py-0.5 bg-[#4A1014] border border-[#FF4A55]/70 text-[#FF4A55] font-bold">
                    {lang === 'ru'
                      ? `ТРЕВОГА: ${state.alerted_territories.length}`
                      : `ALERTED: ${state.alerted_territories.length}`}
                  </span>
                )}
                {state.lost_story_keys.length > 0 && (
                  <span className="px-2 py-0.5 bg-[#25153B] border border-[#9B59F6]/70 text-[#D8C2FF]">
                    {lang === 'ru'
                      ? `УТРАЧЕНО СЮЖЕТНЫХ: ${state.lost_story_keys.length} (РЫНОК ×3)`
                      : `LOST STORY: ${state.lost_story_keys.length} (MARKET ×3)`}
                  </span>
                )}
              </div>
            )}
          </div>

          <button
            onClick={() => onNavigate(primaryAction.to)}
            className="px-6 py-3.5 bg-[#D7202C] hover:bg-[#eb2d3a] text-[#F4F7F7] font-semibold text-xs tracking-[0.16em] uppercase flex items-center gap-2.5 shadow-[0_0_28px_rgba(215,32,44,0.35)] transition-all cursor-pointer"
          >
            {primaryAction.icon}
            <span>{primaryAction.label}</span>
            <ArrowRight className="w-4 h-4" />
          </button>
        </div>

        {/* Main bento grid */}
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-5">
          {/* Active Loadout card */}
          <div className="lg:col-span-7 bg-[#060B0C]/85 border border-white/15 backdrop-blur-md p-5 flex flex-col gap-4 anim-fade-up">
            <div className="flex items-center justify-between border-b border-white/10 pb-3">
              <div className="flex items-center gap-2.5">
                <Shield className="w-4 h-4 text-[#5FF0D0]" />
                <span className="text-xs font-mono-tech uppercase tracking-[0.18em] text-[#F4F7F7]">
                  {pickText('ACTIVE LOADOUT', 'СНАРЯЖЕНИЕ НА КОНТРАКТ', lang)}
                </span>
              </div>
              <button
                onClick={() => onNavigate('arsenal')}
                className="text-[11px] font-mono-tech tracking-[0.12em] uppercase text-[#5FF0D0] hover:text-white transition-colors cursor-pointer"
              >
                {tr('АРСЕНАЛ', lang)} ({totalOwned}/{totalCat}) →
              </button>
            </div>

            <div className="grid grid-cols-1 sm:grid-cols-3 gap-3">
              {[
                { label: tr('ОРУЖИЕ', lang), item: eqWeapon, empty: tr('БЕЗ ОРУЖИЯ (КУЛАКИ)', lang), icon: 'fl_ico_weapon.png' },
                { label: tr('МЕТАТЕЛЬНОЕ', lang), item: eqRanged, empty: tr('МЕТАТЕЛЬНОГО НЕТ', lang), icon: 'fl_ico_ranged.png' },
                { label: tr('МАГИЯ', lang), item: eqMagic, empty: tr('МАГИИ НЕТ', lang), icon: 'fl_ico_magic.png' },
              ].map((slot) => {
                const rm = slot.item ? rarityMeta(slot.item.rarity) : null;
                const ench = slot.item?.enchantment_id ? getEnchant(slot.item.enchantment_id) : null;
                return (
                  <button
                    key={slot.label}
                    onClick={() => onNavigate('arsenal')}
                    className="p-3.5 text-left bg-[#0A1213]/85 border hover:border-[#5FF0D0]/60 transition-all flex flex-col gap-2 cursor-pointer"
                    style={{ borderColor: rm ? `${rm.color}55` : 'rgba(255,255,255,0.1)' }}
                  >
                    <div className="flex items-center justify-between text-[10px] font-mono-tech uppercase tracking-[0.14em] text-[#A9B8B6]">
                      <span>{slot.label}</span>
                      <img src={`/textures/${slot.icon}`} alt="" className="w-4 h-4 opacity-70" />
                    </div>
                    <div className="text-sm font-semibold truncate" style={{ color: rm ? rm.color : '#63726F' }}>
                      {slot.item ? slot.item.name : slot.empty}
                    </div>
                    {slot.item ? (
                      <div className="text-[11px] font-mono-tech text-[#A9B8B6] flex flex-wrap items-center gap-1.5">
                        <span>+{Math.round((itemPowerOf(slot.item) - 1) * 100)}%</span>
                        {ench && (
                          <span className="text-[#B58CFF] flex items-center gap-0.5">
                            <Sparkles className="w-3 h-3" />
                            {tr(ench.name, lang)}
                          </span>
                        )}
                      </div>
                    ) : (
                      <div className="text-[11px] text-[#63726F]">{pickText('Safe slot', 'Слот пуст', lang)}</div>
                    )}
                  </button>
                );
              })}
            </div>

            <div className="pt-1">
              <BarcodeHealthBar
                side="left"
                share={state.player_hp_pct / 100}
                scarPct={state.player_hp_pct}
                label={`${tr('ЗДОРОВЬЕ ', lang)}${state.player_hp_pct}%`}
              />
            </div>

            <p className="text-[12px] text-[#A9B8B6] border-l-2 border-[#D7202C] pl-3">
              {tr('При поражении всё, что взято на контракт, пропадает вместе с зачарованием.', lang)}
            </p>
          </div>

          {/* Right column: Quick Intel + Actions */}
          <div className="lg:col-span-5 flex flex-col gap-4 anim-fade-up">
            <div className="bg-[#060B0C]/85 border border-white/15 backdrop-blur-md p-5 flex flex-col gap-4 flex-1">
              <div className="flex items-center justify-between border-b border-white/10 pb-3">
                <span className="text-xs font-mono-tech uppercase tracking-[0.18em] text-[#F4F7F7]">
                  {pickText('CAMPAIGN STATUS', 'СТАТУС КАМПАНИИ', lang)}
                </span>
                <span className="text-[11px] font-mono-tech text-[#5FF0D0]">
                  W {state.fights_won} / L {state.fights_lost}
                </span>
              </div>

              <div className="grid grid-cols-2 gap-3 text-xs font-mono-tech">
                <div className="p-3 bg-white/5 border border-white/10">
                  <div className="text-[10px] text-[#A9B8B6] uppercase">{tr('ЭТАП ', lang)}</div>
                  <div className="text-lg font-bold text-[#F4F7F7] mt-0.5">{state.stage_index}</div>
                </div>
                <div className="p-3 bg-white/5 border border-white/10">
                  <div className="text-[10px] text-[#A9B8B6] uppercase">
                    {pickText('SYNDICATES', 'СИНДИКАТЫ', lang)}
                  </div>
                  <div className="text-lg font-bold text-[#F4F7F7] mt-0.5">
                    {state.boss_pending || state.final_boss_index > 0
                      ? tr('ГЛАВАРЬ', lang)
                      : `${state.syndicate_index}/${state.syndicates_in_stage}`}
                  </div>
                </div>
                <div className="p-3 bg-white/5 border border-white/10">
                  <div className="text-[10px] text-[#A9B8B6] uppercase">{tr('ВАУЧЕРЫ', lang)}</div>
                  <div className="text-lg font-bold text-[#B58CFF] mt-0.5">
                    {totalVouchers(state)}{' '}
                    <span className="text-xs text-[#A9B8B6] font-normal">
                      ({totalFragments(state)} {pickText('parts', 'част.', lang)})
                    </span>
                  </div>
                </div>
                <div className="p-3 bg-white/5 border border-white/10">
                  <div className="text-[10px] text-[#A9B8B6] uppercase">{tr('ЧЁРНЫЙ РЫНОК', lang)}</div>
                  <div className="text-sm font-bold mt-1.5" style={{ color: !state.market_used && pack.id ? '#E9B24A' : '#63726F' }}>
                    {!pack.id
                      ? '—'
                      : state.market_used
                        ? pickText('Visited', 'Посещён', lang)
                        : hasMarketAt(state, state.selected_territory_id)
                          ? pickText('Here!', 'Здесь!', lang)
                          : pickText('Active on map', 'На карте', lang)}
                  </div>
                </div>
              </div>

              {target && (
                <div className="p-3.5 bg-[#0A1422]/90 border border-[#5FF0D0]/30 space-y-1">
                  <div className="text-[10px] font-mono-tech uppercase tracking-[0.14em] text-[#5FF0D0]">
                    {target.label}
                  </div>
                  <div className="font-display text-base font-bold text-[#F4F7F7]">{target.title}</div>
                  <div className="text-xs text-[#A9B8B6]">
                    {tr(target.territory?.name ?? '', lang)} • {tr('ЦЕЛЕЙ: ', lang)}
                    {target.target_count} • +${target.reward_money}
                  </div>
                </div>
              )}

              <div className="mt-auto grid grid-cols-2 gap-2.5 pt-2">
                <button
                  onClick={() => onNavigate('books')}
                  className="py-2.5 px-3 bg-[#121C1D] hover:bg-[#19282A] border border-white/15 text-xs font-semibold tracking-[0.1em] uppercase flex items-center justify-center gap-2 transition-colors cursor-pointer"
                >
                  <BookOpen className="w-3.5 h-3.5 text-[#5FF0D0]" />
                  {tr('КНИГА', lang)}
                </button>
                <button
                  onClick={() => onNavigate(pack.id ? 'map' : 'books')}
                  className="py-2.5 px-3 bg-[#121C1D] hover:bg-[#19282A] border border-white/15 text-xs font-semibold tracking-[0.1em] uppercase flex items-center justify-center gap-2 transition-colors cursor-pointer"
                >
                  <Globe className="w-3.5 h-3.5 text-[#5FF0D0]" />
                  {pickText('WORLD MAP', 'КАРТА', lang)}
                </button>
              </div>
            </div>
          </div>
        </div>
      </div>

      {/* Footer note */}
      <div className="relative z-10 max-w-6xl w-full mx-auto pt-6 flex items-center justify-between text-[11px] font-mono-tech text-[#63726F]">
        <span>SF2: WORLD OF ASSASSINATION • v1.0.0</span>
        <span>{pickText('PROGRESS SAVED LOCALLY', 'ПРОГРЕСС СОХРАНЯЕТСЯ АВТОМАТИЧЕСКИ', lang)}</span>
      </div>
    </div>
  );
};
