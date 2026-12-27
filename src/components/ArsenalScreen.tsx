import React, { useMemo, useState } from 'react';
import { ArrowLeft, Check, Lock, Search, Sparkles, Swords } from 'lucide-react';
import { CATEGORIES, RARITIES, itemsOfCategory, rarityMeta } from '../game/catalog';
import { itemPowerOf, ownedCount, whereIsKey } from '../game/engine';
import { isStoryMilestoneKey } from '../game/levels';
import { tr, pickText } from '../game/lang';
import {
  FRAGMENTS_PER_VOUCHER,
  VOUCHER_TIERS,
  canAssembleVoucher,
  getEnchant,
  getEnchantOptions,
} from '../game/vouchers';
import type { CampaignState, CatalogItem, GearCategory, LangCode, VoucherTierId } from '../game/types';

interface ArsenalScreenProps {
  state: CampaignState;
  lang: LangCode;
  onEquip: (instanceId: string) => void;
  onUnequip: (instanceId: string) => void;
  onAssembleVoucher: (tierId: VoucherTierId) => void;
  onApplyVoucher: (instanceId: string, tierId: VoucherTierId, enchantId: string) => void;
  onBack: () => void;
}

export const ArsenalScreen: React.FC<ArsenalScreenProps> = ({
  state,
  lang,
  onEquip,
  onUnequip,
  onAssembleVoucher,
  onApplyVoucher,
  onBack,
}) => {
  const [category, setCategory] = useState<GearCategory>('weapon');
  const [rarityFilter, setRarityFilter] = useState<string>('all');
  const [onlyOwned, setOnlyOwned] = useState(false);
  const [query, setQuery] = useState('');
  const [selectedKey, setSelectedKey] = useState<string | null>(null);
  const [voucherTab, setVoucherTab] = useState<VoucherTierId | null>(null);
  const [notice, setNotice] = useState<string | null>(null);

  const list = useMemo(() => {
    const q = query.trim().toLowerCase();
    return itemsOfCategory(category).filter((tpl) => {
      if (rarityFilter !== 'all' && tpl.rarity !== rarityFilter) return false;
      if (onlyOwned && !whereIsKey(state, tpl.key)) return false;
      if (q && !tpl.name.toLowerCase().includes(q) && !tpl.subtype.toLowerCase().includes(q)) return false;
      return true;
    });
  }, [category, rarityFilter, onlyOwned, query, state]);

  const selectedTpl: CatalogItem | null = useMemo(() => {
    if (!selectedKey) return null;
    return itemsOfCategory(category).find((x) => x.key === selectedKey) ?? null;
  }, [selectedKey, category]);

  const selectedOwned = selectedTpl ? whereIsKey(state, selectedTpl.key) : null;
  const catTotal = itemsOfCategory(category).length;
  const catOwned = ownedCount(state, category);

  return (
    <div
      className="relative min-h-[calc(100vh-3.5rem)] w-full p-5 sm:p-8 bg-cover bg-center anim-fade-in"
      style={{ backgroundImage: `url('/textures/fl_arsenal.png')` }}
    >
      <div className="absolute inset-0 bg-[#060B0C]/82 pointer-events-none" />

      <div className="relative z-10 max-w-7xl mx-auto flex flex-col gap-5">
        {/* Top bar */}
        <div className="flex flex-wrap items-center justify-between gap-4 border-b border-[#5FF0D0]/25 pb-4">
          <div>
            <div className="text-[11px] font-mono-tech uppercase tracking-[0.2em] text-[#5FF0D0]">
              {tr('АРСЕНАЛ', lang)}
              {tr(': НАЙДЕНО ', lang)}
              {catOwned} / {catTotal}
              {tr('  •  ВСЁ, ЧТО ВИСИТ НА СТЕНДАХ, В БЕЗОПАСНОСТИ', lang)}
            </div>
            <h1 className="font-display text-2xl sm:text-3xl font-bold text-[#F4F7F7] mt-1">
              {pickText('TEAL GLASS WALL', 'ОРУЖЕЙНАЯ СТЕНА', lang)}
            </h1>
          </div>
          <button
            onClick={onBack}
            className="px-4 py-2 bg-[#121C1D] hover:bg-[#19282a] border border-white/20 text-xs font-semibold tracking-[0.12em] uppercase flex items-center gap-2 cursor-pointer"
          >
            <ArrowLeft className="w-3.5 h-3.5" />
            {tr('НАЗАД', lang)}
          </button>
        </div>

        {/* Vouchers Crafting Bar */}
        <div className="bg-[#060B0C]/88 border border-[#B58CFF]/35 p-4 flex flex-col gap-3">
          <div className="flex flex-wrap items-center justify-between gap-2">
            <div className="text-xs font-mono-tech uppercase tracking-[0.16em] text-[#B58CFF] font-bold flex items-center gap-2">
              <img src="/textures/fl_ico_voucher.png" alt="" className="w-4 h-4" />
              {tr('ВАУЧЕРЫ', lang)} — {tr('ИЗ ', lang)}
              {FRAGMENTS_PER_VOUCHER}
              {tr(' ЧАСТЕЙ ОДНОЙ РЕДКОСТИ', lang)}
            </div>
            {notice && <span className="text-xs font-mono-tech text-[#5FF0D0]">{notice}</span>}
          </div>
          <div className="grid grid-cols-2 lg:grid-cols-4 gap-2.5">
            {VOUCHER_TIERS.map((tier) => {
              const frags = state.fragments[tier.id] || 0;
              const count = state.vouchers[tier.id] || 0;
              const canMake = canAssembleVoucher(state, tier.id);
              return (
                <div
                  key={tier.id}
                  className="p-3 bg-[#0A1213]/90 border flex items-center justify-between gap-2"
                  style={{ borderColor: `${tier.color}50` }}
                >
                  <div className="min-w-0">
                    <div className="text-xs font-bold truncate" style={{ color: tier.color }}>
                      {tr(tier.short, lang)}
                    </div>
                    <div className="text-[11px] font-mono-tech text-[#A9B8B6]">
                      V:{count} • P:{frags}/{FRAGMENTS_PER_VOUCHER}
                    </div>
                  </div>
                  <button
                    disabled={!canMake}
                    onClick={() => {
                      onAssembleVoucher(tier.id);
                      setNotice(`${tr('СОБРАН ', lang)}${tr(tier.label, lang)}`);
                    }}
                    className={`px-2.5 py-1.5 text-[10px] font-mono-tech font-bold uppercase transition-colors shrink-0 ${
                      canMake
                        ? 'bg-[#B58CFF] hover:bg-[#c5a4ff] text-[#141518] cursor-pointer'
                        : 'bg-white/5 text-[#63726F] cursor-not-allowed'
                    }`}
                  >
                    {tr('СОБРАТЬ', lang)}
                  </button>
                </div>
              );
            })}
          </div>
        </div>

        {/* Category Tabs + Filters */}
        <div className="flex flex-wrap items-center justify-between gap-3">
          <div className="flex items-center gap-1.5">
            {CATEGORIES.map((c) => {
              const active = category === c.id;
              return (
                <button
                  key={c.id}
                  onClick={() => {
                    setCategory(c.id);
                    setSelectedKey(null);
                    setVoucherTab(null);
                  }}
                  className={`px-4 py-2 text-xs font-semibold tracking-[0.12em] uppercase border transition-all cursor-pointer ${
                    active
                      ? 'bg-[#1FA88E]/25 border-[#5FF0D0] text-[#5FF0D0]'
                      : 'bg-[#060B0C]/80 border-white/15 text-[#A9B8B6] hover:text-white'
                  }`}
                >
                  {tr(c.label, lang)} ({ownedCount(state, c.id)}/{itemsOfCategory(c.id).length})
                </button>
              );
            })}
          </div>

          <div className="flex flex-wrap items-center gap-2">
            <div className="relative">
              <Search className="w-3.5 h-3.5 text-[#63726F] absolute left-2.5 top-1/2 -translate-y-1/2" />
              <input
                value={query}
                onChange={(e) => setQuery(e.target.value)}
                placeholder={pickText('Search gear...', 'Поиск...', lang)}
                className="pl-8 pr-3 py-1.5 bg-[#060B0C]/90 border border-white/15 text-xs text-[#F4F7F7] placeholder:text-[#63726F] focus:outline-none focus:border-[#5FF0D0]"
              />
            </div>
            <select
              value={rarityFilter}
              onChange={(e) => setRarityFilter(e.target.value)}
              className="px-2.5 py-1.5 bg-[#060B0C]/90 border border-white/15 text-xs text-[#F4F7F7] focus:outline-none focus:border-[#5FF0D0]"
            >
              <option value="all">{pickText('All rarities', 'Все редкости', lang)}</option>
              {RARITIES.map((r) => (
                <option key={r.id} value={r.id}>
                  {tr(r.label, lang)}
                </option>
              ))}
            </select>
            <button
              onClick={() => setOnlyOwned((v) => !v)}
              className={`px-3 py-1.5 text-xs font-mono-tech uppercase border cursor-pointer ${
                onlyOwned
                  ? 'bg-[#5FF0D0]/20 border-[#5FF0D0] text-[#5FF0D0]'
                  : 'bg-[#060B0C]/90 border-white/15 text-[#A9B8B6]'
              }`}
            >
              {pickText('Owned', 'Найденные', lang)}
            </button>
          </div>
        </div>

        {/* Main Grid + Detail Inspector */}
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-5 items-start">
          {/* Wall Grid */}
          <div className="lg:col-span-8 max-h-[540px] overflow-y-auto pr-1 grid grid-cols-2 sm:grid-cols-3 md:grid-cols-4 gap-2.5">
            {list.map((tpl) => {
              const own = whereIsKey(state, tpl.key);
              const isStory = own ? own.item.rarity === 'story' : isStoryMilestoneKey(tpl.key);
              const rm = rarityMeta(isStory ? 'story' : tpl.rarity);
              const selected = selectedKey === tpl.key;
              return (
                <button
                  key={tpl.key}
                  onClick={() => {
                    setSelectedKey(tpl.key);
                    setVoucherTab(null);
                  }}
                  className={`p-3 text-left border transition-all flex flex-col justify-between gap-2 min-h-[86px] cursor-pointer ${
                    selected
                      ? 'bg-[#5FF0D0]/18 border-[#5FF0D0]'
                      : own
                        ? 'bg-[#103A34]/65 border-[#5FF0D0]/35 hover:border-[#5FF0D0]/80'
                        : 'bg-[#06201C]/45 border-white/8 opacity-55 hover:opacity-85'
                  }`}
                >
                  <div className="flex items-center justify-between gap-1">
                    <span
                      className="w-2 h-2 rounded-full shrink-0"
                      style={{ backgroundColor: rm.color }}
                    />
                    {own?.where === 'loadout' ? (
                      <span className="text-[9px] font-mono-tech uppercase px-1.5 py-0.5 bg-[#D7202C] text-white font-bold">
                        {pickText('EQUIP', 'В БОЮ', lang)}
                      </span>
                    ) : own ? (
                      <Check className="w-3 h-3 text-[#5FF0D0]" />
                    ) : (
                      <Lock className="w-3 h-3 text-[#63726F]" />
                    )}
                  </div>
                  <div>
                    <div
                      className="text-xs font-semibold leading-tight line-clamp-2"
                      style={{ color: own ? rm.color : '#879895' }}
                    >
                      {tpl.name}
                    </div>
                    {own?.item.enchantment_id && (
                      <div className="text-[10px] text-[#B58CFF] flex items-center gap-0.5 mt-0.5 truncate">
                        <Sparkles className="w-2.5 h-2.5 shrink-0" />
                        {tr(getEnchant(own.item.enchantment_id)?.name ?? '', lang)}
                      </div>
                    )}
                  </div>
                </button>
              );
            })}
            {list.length === 0 && (
              <div className="col-span-full py-12 text-center text-sm text-[#A9B8B6] bg-[#060B0C]/60 border border-white/10">
                {pickText('No items match your filters.', 'Нет предметов по фильтру.', lang)}
              </div>
            )}
          </div>

          {/* Detail Inspector */}
          <div className="lg:col-span-4 bg-[#060B0C]/92 border border-white/15 p-5 space-y-4">
            {selectedTpl ? (
              <>
                <div className="border-b border-white/10 pb-3 space-y-1">
                  {(() => {
                    const isStory = selectedOwned
                      ? selectedOwned.item.rarity === 'story'
                      : isStoryMilestoneKey(selectedTpl.key);
                    const rm = rarityMeta(isStory ? 'story' : selectedTpl.rarity);
                    return (
                      <div className="text-[10px] font-mono-tech uppercase tracking-[0.16em]" style={{ color: rm.color }}>
                        {tr(rm.label, lang)} • {selectedTpl.subtype}
                        {isStory && (
                          <span className="ml-1.5 text-[#D8C2FF]">
                            ({lang === 'ru' ? 'база' : 'base'}: {tr(rarityMeta(selectedTpl.rarity).short, lang)})
                          </span>
                        )}
                      </div>
                    );
                  })()}
                  <h2 className="font-display text-xl font-bold text-[#F4F7F7]">{selectedTpl.name}</h2>
                  <p className="text-xs text-[#A9B8B6]">{tr(selectedTpl.note, lang)}</p>
                </div>

                <div className="grid grid-cols-2 gap-2 text-xs font-mono-tech">
                  <div className="p-2.5 bg-white/5 border border-white/10">
                    <div className="text-[10px] text-[#A9B8B6] uppercase">{pickText('POWER', 'СИЛА', lang)}</div>
                    <div className="font-bold text-[#5FF0D0]">
                      +{Math.round(((selectedOwned ? itemPowerOf(selectedOwned.item) : selectedTpl.power) - 1) * 100)}%
                    </div>
                  </div>
                  <div className="p-2.5 bg-white/5 border border-white/10">
                    <div className="text-[10px] text-[#A9B8B6] uppercase">{pickText('STATUS', 'СТАТУС', lang)}</div>
                    <div className="font-bold text-[#F4F7F7]">
                      {selectedOwned
                        ? selectedOwned.where === 'loadout'
                          ? pickText('Equipped', 'Взято', lang)
                          : pickText('On stand', 'На стенде', lang)
                        : tr('ЕЩЁ НЕ НАЙДЕНО', lang)}
                    </div>
                  </div>
                </div>

                {selectedOwned ? (
                  <div className="space-y-3">
                    {selectedOwned.where === 'loadout' ? (
                      <button
                        onClick={() => onUnequip(selectedOwned.item.instance_id)}
                        className="w-full py-2.5 bg-white/10 hover:bg-white/20 border border-white/20 text-xs font-semibold uppercase tracking-[0.14em] cursor-pointer"
                      >
                        {tr('СНЯТЬ', lang)}
                      </button>
                    ) : (
                      <button
                        onClick={() => onEquip(selectedOwned.item.instance_id)}
                        className="w-full py-2.5 bg-[#5FF0D0] hover:bg-[#7af5db] text-[#070B0C] text-xs font-bold uppercase tracking-[0.14em] flex items-center justify-center gap-2 cursor-pointer"
                      >
                        <Swords className="w-4 h-4" />
                        {tr('ВЗЯТЬ НА КОНТРАКТ', lang)}
                      </button>
                    )}

                    {/* Enchanting section for weapons */}
                    {selectedTpl.category === 'weapon' ? (
                      <div className="border-t border-white/10 pt-3 space-y-2.5">
                        <div className="text-[10px] font-mono-tech uppercase tracking-[0.14em] text-[#B58CFF] font-bold">
                          {selectedOwned.item.enchantment_id
                            ? tr('ЗАМЕНИТЬ ЗАЧАРОВАНИЕ ВАУЧЕРОМ:', lang)
                            : tr('ЗАЧАРОВАТЬ ВАУЧЕРОМ:', lang)}
                        </div>
                        {selectedOwned.item.enchantment_id && (
                          <div className="p-2.5 bg-[#B58CFF]/15 border border-[#B58CFF]/40 text-xs">
                            <div className="font-bold text-[#B58CFF]">
                              {tr(getEnchant(selectedOwned.item.enchantment_id)?.name ?? '', lang)}
                            </div>
                            <div className="text-[#A9B8B6] text-[11px] mt-0.5">
                              {tr(getEnchant(selectedOwned.item.enchantment_id)?.desc ?? '', lang)}
                            </div>
                          </div>
                        )}
                        <div className="grid grid-cols-2 gap-1.5">
                          {VOUCHER_TIERS.map((tier) => {
                            const has = (state.vouchers[tier.id] || 0) > 0;
                            const active = voucherTab === tier.id;
                            return (
                              <button
                                key={tier.id}
                                disabled={!has}
                                onClick={() => setVoucherTab(active ? null : tier.id)}
                                className={`px-2 py-1.5 text-[10px] font-mono-tech uppercase border transition-colors ${
                                  active
                                    ? 'bg-[#B58CFF]/25 border-[#B58CFF] text-white cursor-pointer'
                                    : has
                                      ? 'bg-white/5 border-white/20 text-[#F4F7F7] hover:border-[#B58CFF] cursor-pointer'
                                      : 'bg-white/5 border-white/5 text-[#63726F] cursor-not-allowed'
                                }`}
                              >
                                {tr(tier.short, lang)} ({state.vouchers[tier.id] || 0})
                              </button>
                            );
                          })}
                        </div>
                        {voucherTab && (
                          <div className="space-y-1.5 pt-1">
                            {getEnchantOptions(voucherTab).map((ench) => (
                              <button
                                key={ench.id}
                                disabled={selectedOwned.item.enchantment_id === ench.id}
                                onClick={() => {
                                  onApplyVoucher(selectedOwned.item.instance_id, voucherTab, ench.id);
                                  setNotice(`${tr('ЗАЧАРОВАНО: ', lang)}${tr(ench.name, lang)}`);
                                  setVoucherTab(null);
                                }}
                                className="w-full p-2.5 text-left bg-[#0A1213] hover:bg-[#19282a] border border-white/15 disabled:opacity-40 cursor-pointer"
                              >
                                <div className="text-xs font-bold text-[#F4F7F7] flex justify-between">
                                  <span>{tr(ench.name, lang)}</span>
                                  <span className="font-mono-tech text-[#B58CFF]">{Math.round(ench.chance * 100)}%</span>
                                </div>
                                <div className="text-[11px] text-[#A9B8B6] mt-0.5">{tr(ench.desc, lang)}</div>
                              </button>
                            ))}
                          </div>
                        )}
                      </div>
                    ) : (
                      <div className="text-[11px] text-[#63726F] border-t border-white/10 pt-2">
                        {tr('Ваучеры зачаровывают только оружие.', lang)}
                      </div>
                    )}
                  </div>
                ) : (
                  <div className="p-3 bg-white/5 border border-white/10 text-xs text-[#A9B8B6] leading-relaxed">
                    {isStoryMilestoneKey(selectedTpl.key)
                      ? lang === 'ru'
                        ? 'Сюжетный предмет (шкала уровней 1–200). При потере возвращается ТОЛЬКО через Чёрный рынок втридорога (×3).'
                        : 'Story gear (Mastery Track 1–200). If lost, recoverable ONLY via the Black Market at 3× price.'
                      : selectedTpl.rarity === 'legendary'
                        ? lang === 'ru'
                          ? '100% за завершение Главы 5, далее 10% с каждого боя в Hardmode или через рулетку «47» (5%).'
                          : '100% on Chapter 5 completion, then 10% per Hardmode fight or Roulette "47" (5%).'
                        : lang === 'ru'
                          ? 'Один предмет за бой: Common 50% / Uncommon 40% / Rare 30% / Epic 10%. Бывает на Чёрном рынке и в рулетке «47».'
                          : 'One drop per fight: Common 50% / Uncommon 40% / Rare 30% / Epic 10%. Also on Black Market and Roulette "47".'}
                  </div>
                )}
              </>
            ) : (
              <div className="py-12 text-center text-sm text-[#A9B8B6]">
                {pickText('Select any slot on the wall to inspect, equip, or enchant.', 'Выбери предмет на стене, чтобы осмотреть, взять или зачаровать.', lang)}
              </div>
            )}
          </div>
        </div>
      </div>
    </div>
  );
};
