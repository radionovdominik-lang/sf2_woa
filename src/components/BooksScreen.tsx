import React, { useState } from 'react';
import { X, Check, ArrowLeft, MapPin } from 'lucide-react';
import { CONTRACT_PACKS, getContractPack, getTerritory, regionsForPack } from '../game/data';
import { hasPack } from '../game/engine';
import { tr, pickText } from '../game/lang';
import type { CampaignState, ContractPackDef, LangCode } from '../game/types';

interface BooksScreenProps {
  state: CampaignState;
  lang: LangCode;
  onChoosePack: (packId: string) => void;
  onBack: () => void;
}

export const BooksScreen: React.FC<BooksScreenProps> = ({ state, lang, onChoosePack, onBack }) => {
  const [inspectPack, setInspectPack] = useState<ContractPackDef | null>(null);
  const alreadyChosen = hasPack(state);
  const currentPack = getContractPack(state.campaign_pack_id);

  return (
    <div
      className="relative min-h-[calc(100vh-3.5rem)] w-full p-5 sm:p-8 bg-cover bg-center anim-fade-in"
      style={{ backgroundImage: `url('/textures/fl_desk.png')` }}
    >
      <div className="absolute inset-0 bg-[#0A0C0E]/55 pointer-events-none" />

      <div className="relative z-10 max-w-6xl mx-auto flex flex-col gap-6">
        <div className="flex flex-wrap items-end justify-between gap-4 border-b border-white/20 pb-4">
          <div>
            <div className="text-[11px] font-mono-tech tracking-[0.2em] uppercase text-[#F4F7F7]/80">
              {tr('ПРОГРЕСС ЭТАПА ', lang)}
              {state.stage_index} • {state.syndicates_in_stage} {pickText('syndicates', 'синдик.', lang)}
            </div>
            <h1 className="font-display text-2xl sm:text-3xl font-bold tracking-[0.06em] text-[#F4F7F7] mt-1">
              {tr('КНИГИ КОНТРАКТОВ', lang)}
            </h1>
            <p className="text-sm text-[#ECEEF0]/80 mt-1">
              {alreadyChosen
                ? `${pickText('Current book for this stage:', 'Текущая книга этапа:', lang)} ${tr(currentPack.pack_name, lang)}`
                : tr('Новый этап. На столе лежат книги контрактов: открой, изучи и возьми одну.', lang)}
            </p>
          </div>
          <button
            onClick={onBack}
            className="px-4 py-2 bg-[#141518]/90 hover:bg-[#1E2025] border border-white/25 text-xs font-semibold tracking-[0.12em] uppercase flex items-center gap-2 cursor-pointer"
          >
            <ArrowLeft className="w-3.5 h-3.5" />
            {tr('НАЗАД', lang)}
          </button>
        </div>

        {/* 8 black leather contract books */}
        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-5">
          {CONTRACT_PACKS.map((pack) => {
            const isActive = state.campaign_pack_id === pack.id;
            return (
              <button
                key={pack.id}
                onClick={() => setInspectPack(pack)}
                className={`group relative aspect-[3/4] text-left p-5 flex flex-col justify-between transition-all duration-200 hover:-translate-y-1 cursor-pointer overflow-hidden shadow-[0_14px_30px_rgba(0,0,0,0.55)] ${
                  isActive ? 'ring-2 ring-[#B01E26]' : 'hover:ring-1 hover:ring-white/60'
                }`}
                style={{
                  backgroundImage: `url('/textures/fl_book.png')`,
                  backgroundSize: 'cover',
                  backgroundPosition: 'center',
                  backgroundColor: '#141414',
                }}
              >
                <div className="flex items-start justify-between gap-2">
                  <span className="text-[10px] font-mono-tech uppercase tracking-[0.18em] text-[#ECEEF0]/60">
                    {tr('СИНДИКАТ', lang)}
                  </span>
                  {isActive && (
                    <span className="px-2 py-0.5 bg-[#B01E26] text-[9px] font-mono-tech uppercase tracking-[0.12em] text-white font-bold flex items-center gap-1">
                      <Check className="w-3 h-3" />
                      {pickText('ACTIVE', 'ВЗЯТА', lang)}
                    </span>
                  )}
                </div>

                <div className="flex-1 flex items-center justify-center my-3">
                  <img
                    src={`/textures/${pack.emblem}.png`}
                    alt={tr(pack.pack_name, lang)}
                    className="w-28 h-28 object-contain opacity-90 group-hover:scale-105 group-hover:opacity-100 transition-all drop-shadow-[0_4px_12px_rgba(0,0,0,0.6)]"
                  />
                </div>

                <div className="space-y-1.5 border-t border-white/15 pt-3">
                  <div className="font-display text-base font-bold text-[#F4F7F7] leading-snug">
                    {tr(pack.pack_name, lang)}
                  </div>
                  <div className="text-[11px] text-[#A9B8B6]">{tr(pack.motto, lang)}</div>
                  <div className="text-[11px] font-mono-tech text-[#E9B24A] pt-0.5">
                    {tr(pack.bonus_label, lang)}
                  </div>
                </div>
              </button>
            );
          })}
        </div>
      </div>

      {/* Open book dossier modal (paper & black ink aesthetic) */}
      {inspectPack && (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/75 backdrop-blur-sm anim-fade-in"
          onClick={() => setInspectPack(null)}
        >
          <div
            className="relative max-w-4xl w-full bg-[#ECEEF0] text-[#141518] shadow-[0_30px_80px_rgba(0,0,0,0.85)] border-[8px] border-[#141414] grid grid-cols-1 md:grid-cols-2 overflow-hidden anim-zoom-in"
            onClick={(e) => e.stopPropagation()}
          >
            <button
              onClick={() => setInspectPack(null)}
              className="absolute top-3 right-3 z-20 p-1.5 bg-[#141518]/10 hover:bg-[#141518]/20 text-[#141518] transition-colors cursor-pointer"
            >
              <X className="w-5 h-5" />
            </button>

            {/* Left page */}
            <div className="p-7 sm:p-9 border-b md:border-b-0 md:border-r border-[#141518]/20 flex flex-col justify-between gap-6">
              <div>
                <div className="text-[10px] font-mono-tech uppercase tracking-[0.2em] text-[#B01E26] font-bold">
                  {tr('СИНДИКАТ', lang)}
                </div>
                <h2 className="font-display text-2xl sm:text-3xl font-bold mt-1 text-[#141518]">
                  {tr(inspectPack.pack_name, lang)}
                </h2>
                <div className="text-sm font-semibold text-[#5C6068] mt-1">{tr(inspectPack.motto, lang)}</div>
                <div className="my-5 flex items-center justify-center py-4 bg-[#141518]/5 border border-[#141518]/10">
                  <img
                    src={`/textures/${inspectPack.emblem}.png`}
                    alt=""
                    className="w-28 h-28 object-contain invert opacity-85"
                  />
                </div>
                <p className="text-sm leading-relaxed text-[#141518]/90">{tr(inspectPack.about, lang)}</p>
              </div>
              <div className="text-[11px] font-mono-tech text-[#5C6068] border-t border-[#141518]/15 pt-3">
                {tr('ПОЧЕРК', lang)}: <span className="text-[#141518] font-semibold">{inspectPack.task_tags.join(', ').toUpperCase()}</span>
              </div>
            </div>

            {/* Right page */}
            <div className="p-7 sm:p-9 flex flex-col justify-between gap-6">
              <div className="space-y-5">
                <div>
                  <div className="text-[10px] font-mono-tech uppercase tracking-[0.2em] text-[#5C6068] font-bold border-b border-[#141518]/15 pb-1.5 mb-2.5">
                    {tr('ЧТО ДАЁТ ЭТА КНИГА', lang)}
                  </div>
                  <ul className="space-y-1.5 text-sm">
                    {inspectPack.lines.map((line, i) => (
                      <li key={i} className="flex items-start gap-2">
                        <span className="w-1.5 h-1.5 bg-[#B01E26] mt-2 shrink-0" />
                        <span>{tr(line, lang)}</span>
                      </li>
                    ))}
                  </ul>
                  <div className="mt-3 p-3 bg-[#B01E26]/10 border border-[#B01E26]/30 text-xs font-mono-tech font-bold text-[#B01E26]">
                    {tr(inspectPack.bonus_label, lang)}
                  </div>
                </div>

                <div>
                  <div className="text-[10px] font-mono-tech uppercase tracking-[0.2em] text-[#5C6068] font-bold border-b border-[#141518]/15 pb-1.5 mb-2.5">
                    {tr('РЕГИОНЫ', lang)} ({regionsForPack(inspectPack, state.syndicates_in_stage).length})
                  </div>
                  <div className="flex flex-wrap gap-2">
                    {regionsForPack(inspectPack, state.syndicates_in_stage).map((rid) => {
                      const [terr] = getTerritory(rid);
                      const done = state.campaign_pack_id === inspectPack.id && state.visited.includes(rid);
                      return (
                        <span
                          key={rid}
                          className={`px-2.5 py-1 text-xs font-medium border flex items-center gap-1 ${
                            done
                              ? 'bg-[#141518]/10 text-[#5C6068] border-[#141518]/15 line-through'
                              : 'bg-white/70 text-[#141518] border-[#141518]/20'
                          }`}
                        >
                          <MapPin className="w-3 h-3 text-[#B01E26]" />
                          {terr ? tr(terr.name, lang) : rid}
                        </span>
                      );
                    })}
                  </div>
                </div>
              </div>

              <div className="flex flex-col gap-2 pt-3 border-t border-[#141518]/15">
                {!alreadyChosen ? (
                  <button
                    onClick={() => {
                      onChoosePack(inspectPack.id);
                      setInspectPack(null);
                    }}
                    className="w-full py-3 bg-[#B01E26] hover:bg-[#93171e] text-white font-semibold text-xs tracking-[0.16em] uppercase transition-colors cursor-pointer"
                  >
                    {tr('ВЗЯТЬ ЭТУ КНИГУ', lang)}
                  </button>
                ) : (
                  <button
                    onClick={() => setInspectPack(null)}
                    className="w-full py-3 bg-[#141518] text-white font-semibold text-xs tracking-[0.16em] uppercase cursor-pointer"
                  >
                    {tr('К КАРТЕ КОНТРАКТОВ', lang)}
                  </button>
                )}
              </div>
            </div>
          </div>
        </div>
      )}
    </div>
  );
};
