import React from 'react';
import { Globe, Home, Settings, Shield, BookOpen, Skull } from 'lucide-react';
import { tr } from '../game/lang';
import { formatMoney } from '../game/rng';
import { totalFragments, totalVouchers } from '../game/vouchers';
import { hasPack } from '../game/engine';
import type { CampaignState, LangCode, ScreenId } from '../game/types';

interface TopBarProps {
  state: CampaignState;
  lang: LangCode;
  screen: ScreenId;
  onNavigate: (s: ScreenId) => void;
}

export const TopBar: React.FC<TopBarProps> = ({ state, lang, screen, onNavigate }) => {
  const vouchersCount = totalVouchers(state);
  const fragsCount = totalFragments(state);
  const packChosen = hasPack(state);

  const navItems: Array<{ id: ScreenId; label: string; icon: React.ReactNode; show: boolean }> = [
    { id: 'hub', label: tr('В УБЕЖИЩЕ', lang), icon: <Home className="w-3.5 h-3.5" />, show: true },
    { id: 'books', label: tr('КНИГИ КОНТРАКТОВ', lang), icon: <BookOpen className="w-3.5 h-3.5" />, show: true },
    { id: 'map', label: tr('КАРТА КОНТРАКТОВ', lang), icon: <Globe className="w-3.5 h-3.5" />, show: packChosen },
    { id: 'arsenal', label: tr('АРСЕНАЛ', lang), icon: <Shield className="w-3.5 h-3.5" />, show: true },
  ];

  const pipTotal = state.syndicates_in_stage;
  const pipDone = state.boss_pending || state.final_boss_index > 0 ? pipTotal : state.syndicate_index - 1;
  const unclaimedLevels = Math.max(0, state.mastery_level - state.claimed_levels.length);

  return (
    <header className="sticky top-0 z-40 h-14 bg-[#060B0C]/92 backdrop-blur-md border-b border-white/15 px-4 flex items-center justify-between gap-3">
      <div className="flex items-center gap-3 min-w-0">
        <button
          onClick={() => onNavigate('hub')}
          className="flex items-center gap-2.5 text-left group shrink-0 cursor-pointer"
        >
          <div className="w-8 h-8 rounded border border-[#5FF0D0]/40 bg-[#103A34]/70 flex items-center justify-center group-hover:border-[#5FF0D0] transition-colors">
            <Skull className="w-4 h-4 text-[#5FF0D0]" />
          </div>
          <div className="hidden sm:block leading-tight">
            <div className="font-display text-xs tracking-[0.18em] text-[#F4F7F7] font-bold">
              WORLD OF ASSASSINATION
            </div>
            <div className="text-[10px] font-mono-tech text-[#5FF0D0] tracking-[0.14em] uppercase flex items-center gap-2">
              <span>
                {state.hardmode_active ? 'HARDMODE • ' : ''}
                {tr('ЭТАП ', lang)}
                {state.stage_index}
              </span>
              <span className="inline-flex items-center gap-1">
                {Array.from({ length: pipTotal }).map((_, i) => (
                  <img
                    key={i}
                    src={i < pipDone ? '/textures/fl_pip_fill.png' : '/textures/fl_pip.png'}
                    alt=""
                    className="w-2.5 h-2.5"
                  />
                ))}
                <img
                  src="/textures/fl_pip_boss.png"
                  alt=""
                  className={`w-3 h-3 ${state.boss_pending || state.final_boss_index > 0 ? 'opacity-100 scale-110' : 'opacity-45'}`}
                />
              </span>
            </div>
          </div>
        </button>

        {screen !== 'fight' && (
          <nav className="hidden lg:flex items-center gap-1 ml-2 pl-3 border-l border-white/10">
            {navItems
              .filter((x) => x.show)
              .map((item) => {
                const active = screen === item.id;
                return (
                  <button
                    key={item.id}
                    onClick={() => onNavigate(item.id)}
                    className={`px-2.5 py-1.5 rounded text-[11px] font-semibold tracking-[0.09em] flex items-center gap-1.5 transition-all cursor-pointer ${
                      active
                        ? 'bg-[#5FF0D0]/18 text-[#5FF0D0] border border-[#5FF0D0]/45'
                        : 'text-[#A9B8B6] hover:text-[#F4F7F7] hover:bg-white/5 border border-transparent'
                    }`}
                  >
                    {item.icon}
                    <span>{item.label}</span>
                  </button>
                );
              })}
          </nav>
        )}
      </div>

      <div className="flex items-center gap-2 text-xs font-mono-tech shrink-0">
        {/* Subtle Hitman-style Mastery Level button */}
        <button
          onClick={() => onNavigate('levels')}
          className={`px-2 py-1 rounded border text-[11px] flex items-center gap-1 transition-colors cursor-pointer ${
            screen === 'levels'
              ? 'bg-white/15 border-white/40 text-white'
              : 'bg-white/5 border-white/10 text-[#A9B8B6] hover:text-white hover:border-white/25'
          }`}
          title={lang === 'ru' ? 'Уровни мастерства (1–200)' : 'Mastery Levels (1–200)'}
        >
          <span>LVL {state.mastery_level}</span>
          {unclaimedLevels > 0 && <span className="w-1.5 h-1.5 rounded-full bg-[#D7202C]" />}
        </button>

        {/* Subtle Coin 47 Roulette button */}
        <button
          onClick={() => onNavigate('roulette')}
          className={`px-2 py-1 rounded border text-[11px] flex items-center gap-1 transition-colors cursor-pointer ${
            screen === 'roulette'
              ? 'bg-[#E9B24A]/20 border-[#E9B24A] text-[#E9B24A]'
              : 'bg-white/5 border-white/10 text-[#E9B24A]/90 hover:border-[#E9B24A]/50'
          }`}
          title={lang === 'ru' ? 'Особая рулетка 47' : 'Special Roulette 47'}
        >
          <span className="w-4 h-4 rounded-full border border-[#E9B24A] text-[8px] font-bold flex items-center justify-center leading-none">
            47
          </span>
          <span>{state.assassination_tokens}</span>
        </button>

        <div className="hidden sm:flex items-center gap-1.5 px-2.5 py-1 rounded bg-white/5 border border-white/10">
          <span className="text-[#A9B8B6] text-[10px]">$</span>
          <span className="text-[#F4F7F7] font-semibold">{formatMoney(state.money)}</span>
        </div>
        <div
          className="hidden sm:flex items-center gap-1.5 px-2.5 py-1 rounded bg-[#D7202C]/12 border border-[#D7202C]/35"
          title="Blood Crystals"
        >
          <span className="w-2 h-2 rotate-45 bg-[#FF4A55] inline-block" />
          <span className="text-[#FF4A55] font-semibold">{state.blood_crystals}</span>
        </div>
        <div
          className="hidden xl:flex items-center gap-1.5 px-2.5 py-1 rounded bg-[#B58CFF]/12 border border-[#B58CFF]/35"
          title="Vouchers & Parts"
        >
          <img src="/textures/fl_ico_voucher.png" alt="" className="w-3.5 h-3.5 opacity-90" />
          <span className="text-[#B58CFF] font-semibold">
            {vouchersCount} <span className="text-[#A9B8B6] text-[10px]">({fragsCount})</span>
          </span>
        </div>
        <button
          onClick={() => onNavigate('settings')}
          className={`p-2 rounded border transition-colors cursor-pointer ${
            screen === 'settings'
              ? 'bg-[#5FF0D0]/20 border-[#5FF0D0] text-[#5FF0D0]'
              : 'bg-white/5 border-white/10 text-[#A9B8B6] hover:text-[#F4F7F7] hover:border-white/30'
          }`}
          title={tr('НАСТРОЙКИ', lang)}
        >
          <Settings className="w-4 h-4" />
        </button>
      </div>
    </header>
  );
};
