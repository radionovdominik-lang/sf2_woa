import React from 'react';
import { Check, X, ArrowRight, ShieldAlert, Sparkles } from 'lucide-react';
import { getCatalogItem, rarityMeta } from '../game/catalog';
import { getVoucherTier } from '../game/vouchers';
import { tr, pickText } from '../game/lang';
import type { ContractReport, LangCode } from '../game/types';

interface ReportScreenProps {
  report: ContractReport;
  lang: LangCode;
  onContinue: () => void;
  onArsenal: () => void;
}

export const ReportScreen: React.FC<ReportScreenProps> = ({ report, lang, onContinue, onArsenal }) => {
  const isWin = report.outcome === 'win';

  return (
    <div
      className="relative min-h-[calc(100vh-3.5rem)] w-full p-5 sm:p-8 flex items-center justify-center bg-cover bg-center anim-fade-in"
      style={{ backgroundImage: `url('/textures/fl_room.png')` }}
    >
      <div className="absolute inset-0 bg-[#040708]/88 pointer-events-none" />

      <div className="relative z-10 max-w-3xl w-full bg-[#060B0C]/95 border border-white/20 p-6 sm:p-8 space-y-6 shadow-2xl anim-zoom-in">
        <div className="border-b border-white/15 pb-4 space-y-1">
          <div
            className="text-xs font-mono-tech uppercase tracking-[0.22em] font-bold"
            style={{ color: isWin ? '#5FF0D0' : '#FF4A55' }}
          >
            {isWin ? tr('КОНТРАКТ ВЫПОЛНЕН', lang) : tr('КОНТРАКТ ПРОВАЛЕН', lang)}
          </div>
          <h1 className="font-display text-2xl sm:text-3xl font-bold text-[#F4F7F7]">
            {report.target_title}
          </h1>
          <div className="text-xs text-[#A9B8B6]">
            {report.pack_name} • {report.location_label}
          </div>
        </div>

        {/* Rewards or Losses */}
        {isWin ? (
          <div className="space-y-4">
            <div className="grid grid-cols-2 sm:grid-cols-4 gap-3 font-mono-tech text-xs">
              <div className="p-3 bg-white/5 border border-white/10">
                <div className="text-[10px] text-[#A9B8B6] uppercase">{tr('ДЕНЬГИ', lang)}</div>
                <div className="text-base font-bold text-[#E9B24A] mt-0.5">
                  +${report.reward_money + report.task_money}
                </div>
              </div>
              <div className="p-3 bg-white/5 border border-white/10">
                <div className="text-[10px] text-[#A9B8B6] uppercase">CRYSTALS</div>
                <div className="text-base font-bold text-[#FF4A55] mt-0.5">+{report.reward_crystals}</div>
              </div>
              <div className="p-3 bg-white/5 border border-white/10">
                <div className="text-[10px] text-[#A9B8B6] uppercase">{tr('ЗДОРОВЬЕ ', lang)}</div>
                <div className="text-base font-bold text-[#5FF0D0] mt-0.5">
                  {report.hp_before}% → {report.hp_after}%
                </div>
              </div>
              <div className="p-3 bg-white/5 border border-white/10">
                <div className="text-[10px] text-[#A9B8B6] uppercase">{tr('ВАУЧЕРЫ', lang)}</div>
                <div className="text-base font-bold text-[#B58CFF] mt-0.5">
                  +{report.reward_fragments + (report.epic_fragments || 0) + (report.fragment_drop ? 1 : 0)}{' '}
                  <span className="text-[10px] font-normal">{pickText('pt', 'ч.', lang)}</span>
                </div>
              </div>
            </div>

            <div className="flex flex-wrap gap-2 font-mono-tech text-xs">
              {report.xp_earned > 0 && (
                <span className="px-2.5 py-1 bg-white/5 border border-white/15 text-[#F4F7F7]">
                  +{report.xp_earned} XP
                  {report.levels_gained > 0 ? ` (+${report.levels_gained} LVL!)` : ''}
                </span>
              )}
              {(report.epic_fragments || 0) > 0 && (
                <span className="px-2.5 py-1 bg-[#B26EF2]/20 border border-[#B26EF2]/60 text-[#D8B4FE]">
                  +{report.epic_fragments} {lang === 'ru' ? 'ЭПИЧ. ЧАСТЬ' : 'EPIC PART'}
                </span>
              )}
              {(report.tokens_earned || 0) > 0 && (
                <span
                  className="px-2.5 py-1 border border-[#E9B24A]/70 text-[#E9B24A] font-bold"
                  style={{ background: 'linear-gradient(135deg, #121212 0%, #4A1014 100%)' }}
                >
                  +{report.tokens_earned} {lang === 'ru' ? 'ТОКЕН «47»' : 'TOKEN "47"'}
                </span>
              )}
              {report.was_alerted && (
                <span className="px-2.5 py-1 bg-[#D7202C]/25 border border-[#FF4A55]/70 text-[#FF4A55] font-bold">
                  {lang === 'ru' ? 'ТРЕВОГА СНЯТА' : 'ALERT CLEARED'}
                </span>
              )}
            </div>

            {/* Dropped gear */}
            <div className="p-4 bg-[#0A1213] border border-[#5FF0D0]/25 space-y-2">
              <div className="text-[11px] font-mono-tech uppercase tracking-[0.16em] text-[#5FF0D0]">
                {tr('ПОЛУЧЕНО', lang)}
              </div>
              {report.drops.length > 0 ? (
                <div className="flex flex-wrap gap-2">
                  {report.drops.map((key) => {
                    const tpl = getCatalogItem(key);
                    if (!tpl) return null;
                    const rm = rarityMeta(tpl.rarity);
                    return (
                      <div
                        key={key}
                        className="px-3 py-2 border text-xs flex items-center gap-2"
                        style={{ borderColor: `${rm.color}70`, backgroundColor: `${rm.color}18`, color: rm.color }}
                      >
                        <Sparkles className="w-3.5 h-3.5" />
                        <span className="font-bold">{tpl.name}</span>
                        <span className="text-[10px] opacity-80">({tr(rm.short, lang)})</span>
                      </div>
                    );
                  })}
                </div>
              ) : (
                <div className="text-xs text-[#A9B8B6]">{tr('В этот раз снаряжение не выпало.', lang)}</div>
              )}
              {report.fragment_drop && (
                <div className="text-xs text-[#B58CFF]">
                  +1 {tr('ЧАСТЬ ВАУЧЕРА', lang)} ({tr(getVoucherTier(report.fragment_drop)?.label ?? '', lang)})
                </div>
              )}
              {report.voucher_drop && (
                <div className="text-xs text-[#E9B24A] font-bold">
                  +1 {tr(getVoucherTier(report.voucher_drop)?.label ?? '', lang)}
                </div>
              )}
              {report.legendary_drop && (
                <div className="text-xs font-bold text-[#F2A533]">
                  {lang === 'ru' ? 'ЛЕГЕНДАРНАЯ НАГРАДА: ' : 'LEGENDARY DROP: '}
                  {getCatalogItem(report.legendary_drop)?.name ?? report.legendary_drop}
                </div>
              )}
              {report.drop_note && <div className="text-xs text-[#E9B24A]">{report.drop_note}</div>}
            </div>
          </div>
        ) : (
          <div className="p-4 bg-[#5A1418]/45 border border-[#FF4A55]/50 space-y-2 text-sm">
            <div className="flex items-center gap-2 font-bold text-[#FF4A55] uppercase text-xs font-mono-tech">
              <ShieldAlert className="w-4 h-4" />
              {tr('ПОТЕРИ', lang)}
            </div>
            <div>
              {report.lost_items > 0
                ? `${tr('Потеряно: ', lang)}${report.lost_name}${
                    report.lost_enchant ? `${tr('\nВместе с зачарованием: ', lang)}${report.lost_enchant}` : ''
                  }`
                : tr('На контракт ничего не бралось', lang)}
            </div>
            {report.newly_alerted && (
              <div className="p-2.5 bg-[#D7202C]/25 border border-[#FF4A55]/60 text-xs text-[#FFD0D3]">
                {lang === 'ru'
                  ? `ВСТРЕВОЖЕНА ТЕРРИТОРИЯ: ${report.newly_alerted}`
                  : `TERRITORY ALERTED: ${report.newly_alerted}`}
              </div>
            )}
            {report.run_reset && (
              <div className="p-2.5 bg-[#121212]/90 border border-[#FF4A55] text-xs font-bold text-[#FF4A55]">
                {lang === 'ru'
                  ? 'ПОРАЖЕНИЕ НА ВСТРЕВОЖЕННОЙ ЛОКАЦИИ — ПУТЬ СБРОШЕН НА ЭТАП 1!'
                  : 'DEFEAT ON ALERTED TERRITORY — RUN RESET TO STAGE 1!'}
              </div>
            )}
            <div className="text-xs text-[#A9B8B6]">{tr('Здоровье восстановлено до 100%.\n', lang)}{tr('Деньги, кристаллы и ваучеры не тронуты.', lang)}</div>
          </div>
        )}

        {/* Objectives checklist */}
        {report.objectives.length > 0 && (
          <div className="space-y-2">
            <div className="text-[11px] font-mono-tech uppercase tracking-[0.16em] text-[#A9B8B6]">
              {tr('ЗАДАНИЯ', lang)}
            </div>
            {report.objectives.map((row, idx) => (
              <div
                key={idx}
                className="p-2.5 bg-white/5 border border-white/10 flex items-center justify-between gap-3 text-xs"
              >
                <div className="flex items-center gap-2">
                  {row.done ? (
                    <Check className="w-4 h-4 text-[#5FF0D0] shrink-0" />
                  ) : (
                    <X className="w-4 h-4 text-[#FF4A55] shrink-0" />
                  )}
                  <span className={row.done ? 'text-[#F4F7F7]' : 'text-[#63726F]'}>{row.title}</span>
                </div>
                <span className={`font-mono-tech shrink-0 ${row.done ? 'text-[#5FF0D0]' : 'text-[#63726F]'}`}>
                  {row.reward}
                </span>
              </div>
            ))}
          </div>
        )}

        <p className="text-sm text-[#ECEEF0] border-l-2 border-[#5FF0D0] pl-3">{report.progress_text}</p>

        <div className="flex flex-col sm:flex-row gap-3 pt-2">
          <button
            onClick={onArsenal}
            className="flex-1 py-3 bg-[#121C1D] hover:bg-[#1a2829] border border-white/20 text-xs font-semibold uppercase tracking-[0.14em] cursor-pointer"
          >
            {tr('В АРСЕНАЛ', lang)}
          </button>
          <button
            onClick={onContinue}
            className="flex-1 py-3 bg-[#D7202C] hover:bg-[#eb2d3a] text-white text-xs font-bold uppercase tracking-[0.14em] flex items-center justify-center gap-2 cursor-pointer"
          >
            <span>{tr('В УБЕЖИЩЕ', lang)}</span>
            <ArrowRight className="w-4 h-4" />
          </button>
        </div>
      </div>
    </div>
  );
};
