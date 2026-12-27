import React, { useState } from 'react';
import { ArrowRight, Check, Lock, Store, ArrowLeft, Skull, AlertTriangle } from 'lucide-react';
import { TERRITORIES, getContractPack } from '../game/data';
import { currentTarget, hasMarketAt, isBossContract, isTerritoryAlerted, territoryStatus } from '../game/engine';
import { tr, pickText } from '../game/lang';
import type { CampaignState, LangCode } from '../game/types';

interface MapScreenProps {
  state: CampaignState;
  lang: LangCode;
  onSelectTerritory: (territoryId: string) => void;
  onOpenContract: () => void;
  onBack: () => void;
}

export const MapScreen: React.FC<MapScreenProps> = ({
  state,
  lang,
  onSelectTerritory,
  onOpenContract,
  onBack,
}) => {
  const [hoverMapMode, setHoverMapMode] = useState<'relief' | 'tactical'>('relief');
  const pack = getContractPack(state.campaign_pack_id);
  const selectedId = state.selected_territory_id;
  const selectedTarget = selectedId ? currentTarget(state, selectedId, undefined, lang) : null;
  const bossMode = isBossContract(state);

  return (
    <div className="relative min-h-[calc(100vh-3.5rem)] w-full bg-[#070B0C] flex flex-col anim-fade-in">
      {/* Map canvas */}
      <div className="relative flex-1 flex items-center justify-center p-4 sm:p-6 overflow-hidden">
        <div className="relative w-full max-w-[1280px] aspect-[16/9] border border-white/15 bg-[#050A0E] shadow-[0_24px_70px_rgba(0,0,0,0.85)] overflow-hidden">
          <img
            src={hoverMapMode === 'relief' ? '/textures/fl_world.png' : '/textures/fl_map.png'}
            alt="World Map"
            className="w-full h-full object-cover select-none transition-opacity duration-300"
          />

          {/* Top overlay bar inside map */}
          <div className="absolute top-3 left-3 right-3 z-20 flex flex-wrap items-center justify-between gap-2 pointer-events-none">
            <div className="pointer-events-auto flex items-center gap-2 bg-[#0A1422]/92 border border-white/15 px-3.5 py-2 backdrop-blur-md">
              <button
                onClick={onBack}
                className="text-[#A9B8B6] hover:text-white transition-colors mr-1 cursor-pointer"
                title={tr('НАЗАД', lang)}
              >
                <ArrowLeft className="w-4 h-4" />
              </button>
              <span className="font-display text-xs sm:text-sm font-bold tracking-[0.14em] text-[#F4F7F7]">
                {tr(pack.pack_name, lang)}
              </span>
              {state.hardmode_active && (
                <span className="ml-1 px-2 py-0.5 bg-[#5A1418] border border-[#E9B24A]/60 text-[10px] font-mono-tech uppercase tracking-[0.12em] font-bold text-[#E9B24A]">
                  HARDMODE
                </span>
              )}
              {bossMode && (
                <span className="ml-1 px-2 py-0.5 bg-[#D7202C] text-[10px] font-mono-tech uppercase tracking-[0.12em] font-bold text-white flex items-center gap-1">
                  <Skull className="w-3 h-3" />
                  {tr('ГЛАВАРЬ', lang)}
                </span>
              )}
            </div>

            <div className="pointer-events-auto flex items-center gap-1 bg-[#0A1422]/92 border border-white/15 p-1 backdrop-blur-md">
              <button
                onClick={() => setHoverMapMode('relief')}
                className={`px-2.5 py-1 text-[10px] font-mono-tech uppercase tracking-[0.1em] cursor-pointer ${
                  hoverMapMode === 'relief' ? 'bg-[#5FF0D0]/20 text-[#5FF0D0]' : 'text-[#A9B8B6] hover:text-white'
                }`}
              >
                {pickText('RELIEF', 'РЕЛЬЕФ', lang)}
              </button>
              <button
                onClick={() => setHoverMapMode('tactical')}
                className={`px-2.5 py-1 text-[10px] font-mono-tech uppercase tracking-[0.1em] cursor-pointer ${
                  hoverMapMode === 'tactical' ? 'bg-[#5FF0D0]/20 text-[#5FF0D0]' : 'text-[#A9B8B6] hover:text-white'
                }`}
              >
                {pickText('TACTICAL', 'СЕТКА', lang)}
              </button>
            </div>
          </div>

          {/* Territory Pins using exact map_x / 1280 and map_y / 720 */}
          {TERRITORIES.map((terr) => {
            const status = territoryStatus(state, terr.id);
            if (status === 'absent') return null;
            const isSelected = selectedId === terr.id;
            const hasMarket = hasMarketAt(state, terr.id);
            const alerted = isTerritoryAlerted(state, terr.id);
            const tInfo = status === 'open' ? currentTarget(state, terr.id, undefined, lang) : null;

            return (
              <button
                key={terr.id}
                onClick={() => {
                  if (status !== 'open') return;
                  if (isSelected) onOpenContract();
                  else onSelectTerritory(terr.id);
                }}
                disabled={status !== 'open'}
                style={{
                  left: `${(terr.map_x / 1280) * 100}%`,
                  top: `${(terr.map_y / 720) * 100}%`,
                }}
                className={`absolute -translate-x-1/2 -translate-y-1/2 z-10 group flex flex-col items-center transition-transform ${
                  status === 'open' ? 'cursor-pointer hover:scale-110' : 'cursor-not-allowed opacity-60'
                }`}
              >
                <div className="relative flex items-center justify-center">
                  {status === 'open' && (isSelected || bossMode || alerted) && (
                    <span
                      className="absolute w-11 h-11 rounded-full anim-pulse-ring border-2"
                      style={{ borderColor: alerted || bossMode ? '#FF4A55' : '#5FF0D0' }}
                    />
                  )}
                  <div
                    className={`w-8 h-8 rounded-full flex items-center justify-center border-2 transition-all shadow-lg ${
                      status === 'done'
                        ? 'bg-[#141518]/90 border-[#63726F] text-[#63726F]'
                        : status === 'locked'
                          ? 'bg-[#141518]/90 border-[#5A1418] text-[#A9B8B6]'
                          : isSelected
                            ? 'bg-[#D7202C] border-white text-white scale-110'
                            : alerted
                              ? 'bg-[#4A1014] border-[#FF4A55] text-[#FF4A55]'
                              : bossMode
                                ? 'bg-[#5A1418] border-[#FF4A55] text-[#FF4A55]'
                                : 'bg-[#0A1422]/95 border-[#5FF0D0] text-[#5FF0D0]'
                    }`}
                  >
                    {status === 'done' ? (
                      <Check className="w-4 h-4" />
                    ) : status === 'locked' ? (
                      <Lock className="w-3.5 h-3.5" />
                    ) : alerted ? (
                      <AlertTriangle className="w-4 h-4" />
                    ) : bossMode ? (
                      <Skull className="w-4 h-4" />
                    ) : (
                      <span className="w-2.5 h-2.5 rounded-full bg-current" />
                    )}
                  </div>

                  {hasMarket && status === 'open' && (
                    <span
                      className="absolute -top-2.5 -right-2.5 w-5 h-5 rounded-full bg-[#150F1E] border border-[#E9B24A] flex items-center justify-center shadow"
                      title={tr('ЧЁРНЫЙ РЫНОК ДОСТУПЕН', lang)}
                    >
                      <Store className="w-3 h-3 text-[#E9B24A]" />
                    </span>
                  )}
                </div>

                <div
                  className={`mt-1.5 px-2 py-0.5 text-[10px] sm:text-[11px] font-semibold whitespace-nowrap border backdrop-blur-sm ${
                    isSelected
                      ? 'bg-[#D7202C] border-white/40 text-white'
                      : alerted
                        ? 'bg-[#4A1014]/95 border-[#FF4A55]/70 text-[#FFD0D3]'
                        : 'bg-[#0A1422]/90 border-white/15 text-[#F4F7F7]'
                  }`}
                >
                  {tr(terr.name, lang)}
                  {tInfo && status === 'open' && (
                    <span className="ml-1.5 font-mono-tech text-[9px] opacity-80">
                      ({tInfo.target_count})
                    </span>
                  )}
                </div>
              </button>
            );
          })}

          {/* Selected region drawer */}
          <div className="absolute bottom-3 left-3 right-3 z-20 flex flex-col sm:flex-row items-stretch sm:items-center justify-between gap-3 bg-[#0A1422]/95 border border-white/15 p-4 backdrop-blur-md">
            {selectedTarget ? (
              <>
                <div className="space-y-1">
                  <div className="flex flex-wrap items-center gap-2">
                    <span className="text-[10px] font-mono-tech uppercase tracking-[0.16em] text-[#5FF0D0]">
                      {selectedTarget.label}
                    </span>
                    {isTerritoryAlerted(state, selectedId) && (
                      <span className="px-2 py-0.5 bg-[#D7202C]/25 border border-[#FF4A55]/70 text-[#FF4A55] text-[10px] font-mono-tech font-bold uppercase flex items-center gap-1">
                        <AlertTriangle className="w-3 h-3" />
                        {lang === 'ru' ? 'ВСТРЕВОЖЕНО' : 'ALERTED'}
                      </span>
                    )}
                    {hasMarketAt(state, selectedId) && (
                      <span className="px-2 py-0.5 bg-[#E9B24A]/20 border border-[#E9B24A]/50 text-[#E9B24A] text-[10px] font-mono-tech font-bold uppercase flex items-center gap-1">
                        <Store className="w-3 h-3" />
                        {tr('ЧЁРНЫЙ РЫНОК ДОСТУПЕН', lang)}
                      </span>
                    )}
                  </div>
                  <div className="font-display text-lg font-bold text-[#F4F7F7]">
                    {selectedTarget.title} — {tr(selectedTarget.territory?.name ?? '', lang)}
                  </div>
                  <div className="text-xs font-mono-tech text-[#A9B8B6]">
                    {tr('ЦЕЛЕЙ: ', lang)}
                    {selectedTarget.target_count} • +${selectedTarget.reward_money} • +{selectedTarget.reward_crystals} BC
                  </div>
                </div>

                <button
                  onClick={onOpenContract}
                  className="px-6 py-3 bg-[#D7202C] hover:bg-[#eb2d3a] text-white font-semibold text-xs tracking-[0.16em] uppercase flex items-center justify-center gap-2 shrink-0 cursor-pointer"
                >
                  <span>{tr('ПОДРОБНОСТИ', lang)}</span>
                  <ArrowRight className="w-4 h-4" />
                </button>
              </>
            ) : (
              <div className="text-sm text-[#A9B8B6]">
                {tr('Нажми на отмеченный регион, чтобы выбрать контракт.', lang)}
              </div>
            )}
          </div>
        </div>
      </div>
    </div>
  );
};
