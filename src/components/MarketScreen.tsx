import React, { useState } from 'react';
import { ArrowRight, Heart, Sparkles, Swords } from 'lucide-react';
import { BLACK_MARKET_PHRASES, BLACK_MARKET_SELLER } from '../game/data';
import { getMarketOffers } from '../game/engine';
import { formatMoney } from '../game/rng';
import { tr } from '../game/lang';
import type { CampaignState, LangCode } from '../game/types';

interface MarketScreenProps {
  state: CampaignState;
  lang: LangCode;
  onBuy: (index: number) => { ok: boolean; error?: string };
  onLeave: () => void;
}

export const MarketScreen: React.FC<MarketScreenProps> = ({ state, lang, onBuy, onLeave }) => {
  const [notice, setNotice] = useState<{ ok: boolean; text: string } | null>(null);
  const offers = getMarketOffers(state, lang);
  const phraseIdx = Math.max(0, Math.min(BLACK_MARKET_PHRASES.length - 1, (state.market_phrase || 1) - 1));
  const phrase = tr(BLACK_MARKET_PHRASES[phraseIdx], lang);

  return (
    <div
      className="relative min-h-[calc(100vh-3.5rem)] w-full p-5 sm:p-8 bg-cover bg-center anim-fade-in"
      style={{ backgroundImage: `url('/textures/fl_market.png')` }}
    >
      <div className="absolute inset-0 bg-gradient-to-t from-[#0E0A14]/95 via-[#0E0A14]/65 to-[#0E0A14]/75 pointer-events-none" />

      <div className="relative z-10 max-w-5xl mx-auto flex flex-col gap-6">
        {/* Header */}
        <div className="bg-[#0E0A14]/88 border border-[#E9B24A]/40 p-5 flex flex-col sm:flex-row sm:items-center justify-between gap-4">
          <div className="space-y-1.5">
            <div className="text-[11px] font-mono-tech uppercase tracking-[0.22em] text-[#E9B24A]">
              {tr('ЧЁРНЫЙ РЫНОК', lang)} • {tr(BLACK_MARKET_SELLER.title, lang)}
            </div>
            <h1 className="font-display text-2xl sm:text-3xl font-bold text-[#F4F7F7]">
              {tr(BLACK_MARKET_SELLER.name, lang)}
            </h1>
            <p className="text-sm text-[#ECEEF0]/85 italic max-w-2xl">“{phrase}”</p>
          </div>
          <div className="shrink-0 bg-[#150F1E]/95 border border-[#E9B24A]/35 p-3.5 font-mono-tech text-xs space-y-1">
            <div className="text-[10px] text-[#E9B24A] uppercase">{tr('ТВОИ СРЕДСТВА', lang)}</div>
            <div className="text-[#F4F7F7] font-bold">${formatMoney(state.money)}</div>
            <div className="text-[#FF4A55] font-bold">{state.blood_crystals} BC</div>
            <div className="text-[#5FF0D0]">{tr('ЗДОРОВЬЕ ', lang)}{state.player_hp_pct}%</div>
          </div>
        </div>

        {notice && (
          <div
            className={`px-4 py-2.5 text-xs font-mono-tech border ${
              notice.ok
                ? 'bg-[#103A34]/90 border-[#5FF0D0]/60 text-[#5FF0D0]'
                : 'bg-[#5A1418]/90 border-[#FF4A55]/60 text-[#FF4A55]'
            }`}
          >
            {notice.text}
          </div>
        )}

        {/* Offers grid */}
        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
          {offers.map((offer) => {
            const disabled = offer.sold || Boolean(offer.blocked) || !offer.affordable;
            const isContraband = offer.rarity === 'contraband' || offer.icon === 'token';
            const isStory = offer.rarity === 'story';
            return (
              <div
                key={`${offer.kind}-${offer.id}-${offer.index}`}
                className={`p-4 flex flex-col justify-between gap-4 border transition-all ${
                  offer.sold
                    ? 'bg-[#2A2433]/65 border-white/10 opacity-55'
                    : isContraband
                      ? 'border-[#E03C46]/70 shadow-[0_0_24px_rgba(224,60,70,0.22)] hover:border-[#FF4A55]'
                      : isStory
                        ? 'bg-[#1D112B]/95 border-[#9B59F6]/70 shadow-[0_0_22px_rgba(155,89,246,0.2)] hover:border-[#B58CFF]'
                        : 'bg-[#150F1E]/92 border-[#E9B24A]/30 hover:border-[#E9B24A]/70'
                }`}
                style={
                  !offer.sold && isContraband
                    ? { background: 'linear-gradient(135deg, #121212 0%, #4A1014 100%)' }
                    : undefined
                }
              >
                <div className="space-y-2">
                  <div className="flex items-start justify-between gap-2">
                    <div
                      className={`w-9 h-9 border flex items-center justify-center ${
                        offer.icon === 'token' ? 'rounded-full' : 'rounded'
                      }`}
                      style={
                        offer.icon === 'token'
                          ? {
                              background:
                                'radial-gradient(circle at 35% 30%, #FDE29B 0%, #E9B24A 45%, #8F641B 95%)',
                              borderColor: '#E9B24A',
                            }
                          : { borderColor: `${offer.color}66`, backgroundColor: `${offer.color}18` }
                      }
                    >
                      {offer.icon === 'token' ? (
                        <span className="font-display text-xs font-extrabold text-[#2A1905] leading-none">
                          47
                        </span>
                      ) : offer.icon === 'heal' ? (
                        <Heart className="w-4 h-4 text-[#5FF0D0]" />
                      ) : offer.icon === 'fragment' ? (
                        <Sparkles className="w-4 h-4" style={{ color: offer.color }} />
                      ) : (
                        <Swords className="w-4 h-4" style={{ color: offer.color }} />
                      )}
                    </div>
                    <div className="flex items-center gap-1.5">
                      {isContraband && (
                        <span className="text-[9px] font-mono-tech uppercase font-bold px-1.5 py-0.5 bg-black/60 border border-[#E03C46]/60 text-[#E03C46]">
                          {lang === 'ru' ? 'КОНТРАБАНДА' : 'CONTRABAND'}
                        </span>
                      )}
                      {isStory && (
                        <span className="text-[9px] font-mono-tech uppercase font-bold px-1.5 py-0.5 bg-[#9B59F6]/20 border border-[#9B59F6]/70 text-[#D8C2FF]">
                          {lang === 'ru' ? 'СЮЖЕТ ×3' : 'STORY ×3'}
                        </span>
                      )}
                      <span
                        className="text-xs font-mono-tech font-bold px-2 py-0.5 border"
                        style={{
                          color: offer.currency === 'money' ? '#E9B24A' : '#FF4A55',
                          borderColor: offer.currency === 'money' ? '#E9B24A55' : '#FF4A5555',
                        }}
                      >
                        {offer.currency === 'money' ? `$${formatMoney(offer.price)}` : `${offer.price} BC`}
                      </span>
                    </div>
                  </div>
                  <div className="font-semibold text-sm" style={{ color: offer.color }}>
                    {offer.title}
                  </div>
                  <div className="text-xs text-[#A9B8B6]">{offer.sub}</div>
                </div>

                <button
                  disabled={disabled}
                  onClick={() => {
                    const res = onBuy(offer.index);
                    if (res.ok) setNotice({ ok: true, text: tr('Сделка состоялась. Товар твой.', lang) });
                    else if (res.error) setNotice({ ok: false, text: res.error });
                  }}
                  className={`w-full py-2.5 text-xs font-semibold uppercase tracking-[0.14em] transition-colors ${
                    offer.sold
                      ? 'bg-white/5 text-[#63726F] cursor-not-allowed'
                      : disabled
                        ? 'bg-white/5 text-[#A9B8B6] cursor-not-allowed'
                        : isContraband
                          ? 'bg-[#E03C46] hover:bg-[#f04b55] text-white cursor-pointer'
                          : isStory
                            ? 'bg-[#9B59F6] hover:bg-[#b076ff] text-white cursor-pointer'
                            : 'bg-[#E9B24A] hover:bg-[#f4c05d] text-[#141518] cursor-pointer'
                  }`}
                >
                  {offer.sold
                    ? tr('ПРОДАНО', lang)
                    : offer.blocked
                      ? offer.blocked
                      : !offer.affordable
                        ? offer.currency === 'money'
                          ? tr('Не хватает денег', lang)
                          : tr('Не хватает Blood Crystals', lang)
                        : tr('КУПИТЬ', lang)}
                </button>
              </div>
            );
          })}
        </div>

        {/* Leave footer */}
        <div className="bg-[#0E0A14]/92 border border-white/15 p-4 flex flex-col sm:flex-row sm:items-center justify-between gap-4">
          <p className="text-xs text-[#A9B8B6]">
            {tr('Рынок закроется до следующей книги, как только ты уйдёшь. Дальше - бой.', lang)}{' '}
            <span className="text-[#B58CFF]">
              {lang === 'ru'
                ? 'Эпические части ваучеров — только за Guilded Quests.'
                : 'Epic voucher parts come only from Guilded Quests.'}
            </span>
          </p>
          <button
            onClick={onLeave}
            className="px-6 py-3 bg-[#D7202C] hover:bg-[#eb2d3a] text-white font-semibold text-xs tracking-[0.16em] uppercase flex items-center justify-center gap-2 shrink-0 cursor-pointer"
          >
            <span>{tr('К БОЮ', lang)}</span>
            <ArrowRight className="w-4 h-4" />
          </button>
        </div>
      </div>
    </div>
  );
};
