import React, { useState } from 'react';
import { ArrowLeft, Sparkles, ShieldAlert } from 'lucide-react';
import { rarityMeta } from '../game/catalog';
import { tr } from '../game/lang';
import type { CampaignState, LangCode, RouletteResult } from '../game/types';

interface RouletteScreenProps {
  state: CampaignState;
  lang: LangCode;
  onSpin: () => RouletteResult | null;
  onBack: () => void;
}

const ODDS: Array<{ id: RouletteResult['rarity']; labelEn: string; labelRu: string; pct: number; color: string }> = [
  { id: 'nothing', labelEn: 'Nothing', labelRu: 'Пусто', pct: 30, color: '#63726F' },
  { id: 'common', labelEn: 'Common', labelRu: 'Обычное', pct: 25, color: '#9AA4B2' },
  { id: 'uncommon', labelEn: 'Uncommon', labelRu: 'Необычное', pct: 15, color: '#5AC46F' },
  { id: 'rare', labelEn: 'Rare', labelRu: 'Редкое', pct: 15, color: '#4DA3F5' },
  { id: 'epic', labelEn: 'Epic', labelRu: 'Эпическое', pct: 10, color: '#B26EF2' },
  { id: 'legendary', labelEn: 'Legendary', labelRu: 'Легендарное', pct: 5, color: '#F2A533' },
];

export const RouletteScreen: React.FC<RouletteScreenProps> = ({ state, lang, onSpin, onBack }) => {
  const [spinning, setSpinning] = useState(false);
  const [lastResult, setLastResult] = useState<RouletteResult | null>(state.last_roulette);

  const handleSpin = () => {
    if (spinning || state.assassination_tokens < 1) return;
    setSpinning(true);
    window.setTimeout(() => {
      const res = onSpin();
      setLastResult(res);
      setSpinning(false);
    }, 950);
  };

  const resultColor =
    lastResult && lastResult.rarity !== 'nothing' ? rarityMeta(lastResult.rarity).color : '#A9B8B6';

  return (
    <div
      className="relative min-h-[calc(100vh-3.5rem)] w-full p-5 sm:p-8 flex items-center justify-center bg-cover bg-center anim-fade-in"
      style={{ backgroundImage: `url('/textures/fl_market.png')` }}
    >
      <div className="absolute inset-0 bg-gradient-to-b from-[#0A080C]/92 via-[#0A060A]/86 to-[#050406]/95 pointer-events-none" />

      <div className="relative z-10 max-w-4xl w-full bg-[#0C090E]/92 border border-[#E9B24A]/35 p-6 sm:p-8 space-y-6 shadow-2xl">
        {/* Header */}
        <div className="flex flex-wrap items-center justify-between gap-4 border-b border-white/12 pb-4">
          <div>
            <div className="text-[10px] font-mono-tech uppercase tracking-[0.24em] text-[#E9B24A]">
              {lang === 'ru' ? 'КОНТРАБАНДНАЯ РУЛЕТКА' : 'SYNDICATE ROULETTE'}
            </div>
            <h1 className="font-display text-2xl sm:text-3xl font-bold text-[#F4F7F7] mt-1">
              {lang === 'ru' ? 'ОСОБАЯ РУЛЕТКА «47»' : 'SPECIAL ROULETTE "47"'}
            </h1>
          </div>

          <button
            onClick={onBack}
            className="px-4 py-2 bg-[#121C1D] hover:bg-[#19282a] border border-white/20 text-xs font-semibold uppercase tracking-[0.12em] flex items-center gap-2 cursor-pointer"
          >
            <ArrowLeft className="w-3.5 h-3.5" />
            {tr('НАЗАД', lang)}
          </button>
        </div>

        {/* Center Gold Coin "47" & Odds */}
        <div className="grid grid-cols-1 md:grid-cols-12 gap-6 items-center">
          <div className="md:col-span-6 flex flex-col items-center justify-center gap-5 p-6 bg-gradient-to-br from-[#190B0E] via-[#0E0A0D] to-[#1D1207] border border-white/12">
            {/* Gold Engraved "47" Assassination Coin */}
            <div
              className={`relative w-40 h-40 rounded-full flex items-center justify-center shadow-[0_0_50px_rgba(233,178,74,0.35)] border-[4px] border-[#E9B24A] transition-transform duration-700 ${
                spinning ? 'animate-spin scale-105' : 'hover:scale-105'
              }`}
              style={{
                background:
                  'radial-gradient(circle at 35% 30%, #FDE29B 0%, #E9B24A 38%, #8F641B 82%, #472E0A 100%)',
              }}
            >
              <div className="w-32 h-32 rounded-full border-2 border-[#472E0A]/55 flex flex-col items-center justify-center">
                <span className="font-display text-5xl font-extrabold text-[#2A1905] drop-shadow-[0_1px_0_rgba(255,235,170,0.65)] tracking-tight">
                  47
                </span>
                <span className="text-[8px] font-mono-tech font-bold uppercase tracking-[0.26em] text-[#2A1905]/80">
                  ASSASSINATION
                </span>
              </div>
            </div>

            <div className="flex items-center gap-2 px-4 py-1.5 border border-[#D7202C]/55 text-xs font-mono-tech" style={{ background: 'linear-gradient(135deg, #121212 0%, #4A1014 100%)' }}>
              <span className="text-[#E03C46] font-bold uppercase tracking-[0.12em]">
                {lang === 'ru' ? 'КОНТРАБАНДА' : 'CONTRABAND'}
              </span>
              <span className="text-[#F4F7F7]">• {state.assassination_tokens}</span>
            </div>

            <button
              disabled={spinning || state.assassination_tokens < 1}
              onClick={handleSpin}
              className="w-full py-3.5 bg-[#E9B24A] hover:bg-[#f4c15e] disabled:bg-white/10 disabled:text-[#63726F] text-[#141518] font-bold text-xs uppercase tracking-[0.18em] transition-all cursor-pointer disabled:cursor-not-allowed shadow-[0_0_25px_rgba(233,178,74,0.28)]"
            >
              {spinning
                ? lang === 'ru'
                  ? 'КРУТИТСЯ...'
                  : 'SPINNING...'
                : lang === 'ru'
                  ? 'КРУТИТЬ ЗА 1 ТОКЕН 47'
                  : 'SPIN FOR 1 TOKEN 47'}
            </button>
          </div>

          <div className="md:col-span-6 space-y-4">
            {/* Result banner */}
            {lastResult && (
              <div
                className="p-4 border flex items-start gap-3 anim-zoom-in"
                style={{ borderColor: `${resultColor}75`, backgroundColor: `${resultColor}15` }}
              >
                <Sparkles className="w-5 h-5 shrink-0 mt-0.5" style={{ color: resultColor }} />
                <div>
                  <div className="text-[10px] font-mono-tech uppercase tracking-[0.16em]" style={{ color: resultColor }}>
                    {lastResult.rarity === 'nothing'
                      ? lang === 'ru'
                        ? 'РЕЗУЛЬТАТ'
                        : 'RESULT'
                      : `${tr(rarityMeta(lastResult.rarity).label, lang)} • ${lastResult.reward_kind.toUpperCase()}`}
                  </div>
                  <div className="font-display text-lg font-bold text-[#F4F7F7] mt-0.5">{lastResult.label}</div>
                </div>
              </div>
            )}

            {/* Exact Odds Breakdown */}
            <div className="bg-[#060B0C]/80 border border-white/12 p-4 space-y-2.5">
              <div className="text-[10px] font-mono-tech uppercase tracking-[0.18em] text-[#A9B8B6]">
                {lang === 'ru' ? 'ШАНСЫ ВЫПАДЕНИЯ' : 'DROP ODDS'}
              </div>
              <div className="space-y-1.5">
                {ODDS.map((o) => (
                  <div key={o.id} className="flex items-center gap-3 text-xs font-mono-tech">
                    <span className="w-24 truncate" style={{ color: o.color }}>
                      {lang === 'ru' ? o.labelRu : o.labelEn}
                    </span>
                    <div className="flex-1 h-2 bg-white/8 overflow-hidden">
                      <div className="h-full" style={{ width: `${o.pct * 3}%`, backgroundColor: o.color }} />
                    </div>
                    <span className="w-9 text-right text-[#F4F7F7]">{o.pct}%</span>
                  </div>
                ))}
              </div>
              <div className="pt-2 border-t border-white/10 text-[11px] text-[#A9B8B6] leading-relaxed flex items-start gap-2">
                <ShieldAlert className="w-3.5 h-3.5 text-[#E9B24A] shrink-0 mt-0.5" />
                <span>
                  {lang === 'ru'
                    ? 'Части ваучеров всегда выпадают по 2 шт. (легендарных ваучеров не существует). Токены дают за все доп. задания, Hardcore-квесты (25% шанс в Guilded Quests) или на Чёрном рынке за 100 BC.'
                    : 'Voucher parts always drop ×2 (legendary vouchers do not exist). Tokens come from finishing all optional tasks, Hardcore Quests (25% chance in Guilded Quests), or the Black Market for 100 BC.'}
                </span>
              </div>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
};
