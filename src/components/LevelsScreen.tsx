import React, { useMemo, useState } from 'react';
import { ArrowLeft, Check, Lock, Sparkles, Swords, Zap } from 'lucide-react';
import { getCatalogItem, rarityMeta } from '../game/catalog';
import { MAX_MASTERY_LEVEL, XP_PER_LEVEL, getAllLevelRewards } from '../game/levels';
import { formatMoney } from '../game/rng';
import { getVoucherTier } from '../game/vouchers';
import { tr } from '../game/lang';
import type { CampaignState, LangCode } from '../game/types';

interface LevelsScreenProps {
  state: CampaignState;
  lang: LangCode;
  onClaimLevel: (level: number) => void;
  onTestGrantXp: (xp: number) => void;
  onBack: () => void;
}

export const LevelsScreen: React.FC<LevelsScreenProps> = ({
  state,
  lang,
  onClaimLevel,
  onTestGrantXp,
  onBack,
}) => {
  const [filter, setFilter] = useState<'all' | 'story' | 'vouchers' | 'unclaimed'>('all');
  const [page, setPage] = useState(() => Math.floor((state.mastery_level - 1) / 20));
  const [notice, setNotice] = useState<string | null>(null);

  const allRewards = useMemo(() => getAllLevelRewards(), []);

  const filtered = useMemo(() => {
    return allRewards.filter((r) => {
      if (filter === 'story') return r.kind === 'item';
      if (filter === 'vouchers') return r.kind === 'vouchers';
      if (filter === 'unclaimed') return r.level <= state.mastery_level && !state.claimed_levels.includes(r.level);
      return true;
    });
  }, [allRewards, filter, state.mastery_level, state.claimed_levels]);

  const pageSize = 20;
  const maxPage = Math.max(0, Math.ceil(filtered.length / pageSize) - 1);
  const safePage = Math.min(page, maxPage);
  const visible = filtered.slice(safePage * pageSize, (safePage + 1) * pageSize);

  const curXpInLevel = state.mastery_xp % XP_PER_LEVEL;
  const progressPct = state.mastery_level >= MAX_MASTERY_LEVEL ? 100 : Math.round((curXpInLevel / XP_PER_LEVEL) * 100);
  const unclaimedCount = allRewards.filter(
    (r) => r.level <= state.mastery_level && !state.claimed_levels.includes(r.level)
  ).length;

  return (
    <div
      className="relative min-h-[calc(100vh-3.5rem)] w-full p-5 sm:p-8 bg-cover bg-center anim-fade-in"
      style={{ backgroundImage: `url('/textures/fl_room.png')` }}
    >
      <div className="absolute inset-0 bg-gradient-to-b from-[#06090C]/92 via-[#070B0E]/88 to-[#040608]/95 pointer-events-none" />

      <div className="relative z-10 max-w-7xl mx-auto flex flex-col gap-6">
        {/* Hitman-style Mastery Header */}
        <div className="bg-[#0A0F13]/92 border border-white/15 p-5 sm:p-6 flex flex-col md:flex-row md:items-center justify-between gap-5">
          <div className="flex items-center gap-5">
            <div className="relative w-16 h-16 bg-[#11181E] border border-white/25 flex flex-col items-center justify-center shrink-0">
              <span className="text-[9px] font-mono-tech tracking-[0.2em] text-[#A9B8B6] uppercase">LVL</span>
              <span className="font-display text-2xl font-bold text-[#F4F7F7] leading-none">
                {state.mastery_level}
              </span>
              <span className="text-[9px] font-mono-tech text-[#5FF0D0]">/{MAX_MASTERY_LEVEL}</span>
            </div>

            <div className="space-y-1.5 min-w-0">
              <div className="text-[10px] font-mono-tech uppercase tracking-[0.22em] text-[#A9B8B6]">
                {lang === 'ru' ? 'МАСТЕРСТВО ФРИЛАНСЕРА' : 'FREELANCER MASTERY'}
              </div>
              <h1 className="font-display text-xl sm:text-2xl font-bold tracking-[0.06em] text-[#F4F7F7]">
                {lang === 'ru' ? 'ШКАЛА УРОВНЕЙ (1–200)' : 'MASTERY TRACK (1–200)'}
              </h1>
              <div className="w-60 sm:w-80 flex items-center gap-3">
                <div className="flex-1 h-1.5 bg-white/10 overflow-hidden">
                  <div
                    className="h-full bg-[#D7202C] transition-all duration-300"
                    style={{ width: `${progressPct}%` }}
                  />
                </div>
                <span className="text-[10px] font-mono-tech text-[#A9B8B6] shrink-0">
                  {curXpInLevel}/{XP_PER_LEVEL} XP
                </span>
              </div>
            </div>
          </div>

          <div className="flex flex-wrap items-center gap-2">
            <button
              onClick={() => {
                onTestGrantXp(1000);
                setNotice(lang === 'ru' ? '+1000 XP добавлено для проверки шкалы' : '+1000 XP granted for preview');
              }}
              className="px-3 py-2 bg-white/5 hover:bg-white/12 border border-white/15 text-[11px] font-mono-tech text-[#A9B8B6] hover:text-white cursor-pointer"
              title="Preview XP"
            >
              +1 LVL (Preview)
            </button>
            <button
              onClick={() => {
                onTestGrantXp(10000);
                setNotice(lang === 'ru' ? '+10 уровней для проверки визуала' : '+10 levels for visual preview');
              }}
              className="px-3 py-2 bg-white/5 hover:bg-white/12 border border-white/15 text-[11px] font-mono-tech text-[#A9B8B6] hover:text-white cursor-pointer"
            >
              +10 LVL
            </button>
            <button
              onClick={onBack}
              className="px-4 py-2 bg-[#121C1D] hover:bg-[#19282a] border border-white/20 text-xs font-semibold uppercase tracking-[0.12em] flex items-center gap-2 cursor-pointer"
            >
              <ArrowLeft className="w-3.5 h-3.5" />
              {tr('НАЗАД', lang)}
            </button>
          </div>
        </div>

        {/* Info strip: Story rarity rules */}
        <div className="bg-[#25153B]/55 border border-[#9B59F6]/40 px-4 py-2.5 flex flex-wrap items-center justify-between gap-2 text-xs">
          <div className="flex items-center gap-2 text-[#D8C2FF]">
            <Sparkles className="w-4 h-4 text-[#9B59F6] shrink-0" />
            <span>
              {lang === 'ru'
                ? 'Сюжетная редкость (фиолетовый): сохраняет исходный бонус урона. При потере возвращается ТОЛЬКО через Чёрный рынок втридорога (×3).'
                : 'Story rarity (purple): preserves original hit power bonus. If lost, recoverable ONLY on the Black Market at 3× price.'}
            </span>
          </div>
          {notice && <span className="font-mono-tech text-[#5FF0D0]">{notice}</span>}
        </div>

        {/* Filter bar + Range Pagination */}
        <div className="flex flex-wrap items-center justify-between gap-3">
          <div className="flex flex-wrap items-center gap-1.5">
            {[
              { id: 'all' as const, label: lang === 'ru' ? 'Все (200)' : 'All (200)' },
              { id: 'story' as const, label: lang === 'ru' ? 'Сюжетное (30)' : 'Story Gear (30)' },
              { id: 'vouchers' as const, label: lang === 'ru' ? 'Ваучеры (15)' : 'Vouchers (15)' },
              {
                id: 'unclaimed' as const,
                label: `${lang === 'ru' ? 'Забрать' : 'Unclaimed'} (${unclaimedCount})`,
              },
            ].map((tab) => (
              <button
                key={tab.id}
                onClick={() => {
                  setFilter(tab.id);
                  setPage(0);
                }}
                className={`px-3 py-1.5 text-[11px] font-mono-tech uppercase tracking-[0.1em] border cursor-pointer ${
                  filter === tab.id
                    ? 'bg-[#D7202C] border-[#FF4A55] text-white'
                    : 'bg-[#0A0F13]/90 border-white/15 text-[#A9B8B6] hover:text-white'
                }`}
              >
                {tab.label}
              </button>
            ))}
          </div>

          {maxPage > 0 && (
            <div className="flex items-center gap-1.5 font-mono-tech text-xs">
              <button
                disabled={safePage === 0}
                onClick={() => setPage((p) => Math.max(0, p - 1))}
                className="px-2.5 py-1 bg-[#0A0F13] border border-white/15 disabled:opacity-35 cursor-pointer"
              >
                ←
              </button>
              <span className="px-2 text-[#A9B8B6]">
                {safePage + 1}/{maxPage + 1}
              </span>
              <button
                disabled={safePage >= maxPage}
                onClick={() => setPage((p) => Math.min(maxPage, p + 1))}
                className="px-2.5 py-1 bg-[#0A0F13] border border-white/15 disabled:opacity-35 cursor-pointer"
              >
                →
              </button>
            </div>
          )}
        </div>

        {/* Horizontal Hitman-style Track Grid */}
        <div className="grid grid-cols-2 sm:grid-cols-4 lg:grid-cols-5 gap-3">
          {visible.map((r) => {
            const unlocked = r.level <= state.mastery_level;
            const claimed = state.claimed_levels.includes(r.level);
            const tpl = r.item_key ? getCatalogItem(r.item_key) : undefined;
            const origPowerPct = tpl ? Math.round((rarityMeta(tpl.rarity).power - 1) * 100) : 0;
            const vTier = r.voucher_tier ? getVoucherTier(r.voucher_tier) : undefined;

            const borderColor =
              r.kind === 'item'
                ? '#9B59F6'
                : r.kind === 'vouchers'
                  ? vTier?.color ?? '#B58CFF'
                  : r.crystals > 0
                    ? '#D7202C'
                    : 'rgba(255,255,255,0.14)';

            return (
              <div
                key={r.level}
                className={`relative p-3.5 border flex flex-col justify-between gap-3 min-h-[146px] transition-all ${
                  claimed
                    ? 'bg-[#090D10]/70 opacity-65'
                    : unlocked
                      ? 'bg-[#10161B]/95 shadow-[0_0_18px_rgba(255,255,255,0.06)]'
                      : 'bg-[#070B0E]/82'
                }`}
                style={{ borderColor: unlocked ? borderColor : 'rgba(255,255,255,0.12)' }}
              >
                {/* Level badge row */}
                <div className="flex items-center justify-between">
                  <span
                    className="px-2 py-0.5 font-mono-tech text-xs font-bold"
                    style={{
                      backgroundColor: unlocked ? borderColor : 'rgba(255,255,255,0.08)',
                      color: unlocked && (r.kind === 'currency' && r.crystals === 0) ? '#F4F7F7' : unlocked ? '#0D0E12' : '#A9B8B6',
                    }}
                  >
                    {r.level}
                  </span>
                  {claimed ? (
                    <Check className="w-4 h-4 text-[#5FF0D0]" />
                  ) : !unlocked ? (
                    <Lock className="w-3.5 h-3.5 text-[#63726F]" />
                  ) : (
                    <span className="text-[9px] font-mono-tech uppercase text-[#5FF0D0] font-bold">
                      {lang === 'ru' ? 'ОТКРЫТО' : 'READY'}
                    </span>
                  )}
                </div>

                {/* Reward body */}
                {r.kind === 'item' && tpl ? (
                  <div className="space-y-1">
                    <div className="flex items-center gap-1 text-[10px] font-mono-tech uppercase text-[#9B59F6] font-bold">
                      {tpl.category === 'magic' ? <Zap className="w-3 h-3" /> : <Swords className="w-3 h-3" />}
                      <span>{lang === 'ru' ? 'СЮЖЕТНОЕ' : 'STORY'}</span>
                    </div>
                    <div className="text-sm font-bold text-[#F4F7F7] leading-tight">{tpl.name}</div>
                    <div className="text-[10px] font-mono-tech text-[#A9B8B6]">
                      {tpl.category === 'magic' ? tr('Магия', lang) : tr('Оружие', lang)} • +{origPowerPct}% hit power
                    </div>
                  </div>
                ) : r.kind === 'vouchers' && vTier ? (
                  <div className="space-y-1">
                    <div className="text-[10px] font-mono-tech uppercase" style={{ color: vTier.color }}>
                      {lang === 'ru' ? 'ЧАСТИ ВАУЧЕРОВ' : 'VOUCHER PARTS'}
                    </div>
                    <div className="text-lg font-mono-tech font-bold text-[#F4F7F7]">
                      +{r.voucher_count}
                    </div>
                    <div className="text-[11px]" style={{ color: vTier.color }}>
                      {tr(vTier.label, lang)}
                    </div>
                  </div>
                ) : (
                  <div className="space-y-1 font-mono-tech">
                    <div className="text-[10px] uppercase text-[#A9B8B6]">
                      {lang === 'ru' ? 'НАГРАДА' : 'REWARD'}
                    </div>
                    <div className="text-base font-bold text-[#E9B24A]">+${formatMoney(r.money)}</div>
                    {r.crystals > 0 && (
                      <div className="text-xs font-bold text-[#FF4A55]">+{r.crystals} BC</div>
                    )}
                  </div>
                )}

                {/* Claim CTA */}
                <button
                  disabled={!unlocked || claimed}
                  onClick={() => onClaimLevel(r.level)}
                  className={`w-full py-1.5 text-[10px] font-mono-tech font-bold uppercase tracking-[0.12em] transition-colors ${
                    claimed
                      ? 'bg-white/5 text-[#63726F] cursor-default'
                      : unlocked
                        ? 'bg-[#D7202C] hover:bg-[#eb2d3a] text-white cursor-pointer'
                        : 'bg-white/5 text-[#63726F] cursor-not-allowed'
                  }`}
                >
                  {claimed
                    ? lang === 'ru'
                      ? 'ПОЛУЧЕНО'
                      : 'CLAIMED'
                    : unlocked
                      ? lang === 'ru'
                        ? 'ЗАБРАТЬ'
                        : 'CLAIM'
                      : lang === 'ru'
                        ? 'ЗАКРЫТО'
                        : 'LOCKED'}
                </button>
              </div>
            );
          })}
        </div>
      </div>
    </div>
  );
};
