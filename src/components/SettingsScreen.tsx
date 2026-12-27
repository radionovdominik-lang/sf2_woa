import React, { useState } from 'react';
import { ArrowLeft, RotateCcw } from 'lucide-react';
import { tr, pickText } from '../game/lang';
import type { GameSettings, LangCode } from '../game/types';

interface SettingsScreenProps {
  settings: GameSettings;
  lang: LangCode;
  onChange: (next: GameSettings) => void;
  onResetCampaign: () => void;
  onBack: () => void;
}

export const SettingsScreen: React.FC<SettingsScreenProps> = ({
  settings,
  lang,
  onChange,
  onResetCampaign,
  onBack,
}) => {
  const [confirmReset, setConfirmReset] = useState(false);

  return (
    <div
      className="relative min-h-[calc(100vh-3.5rem)] w-full p-5 sm:p-8 flex items-start justify-center bg-cover bg-center anim-fade-in"
      style={{ backgroundImage: `url('/textures/fl_room.png')` }}
    >
      <div className="absolute inset-0 bg-[#060B0C]/88 pointer-events-none" />

      <div className="relative z-10 max-w-2xl w-full bg-[#060B0C]/92 border border-white/15 p-6 sm:p-8 space-y-6">
        <div className="flex items-center justify-between border-b border-white/15 pb-4">
          <div>
            <h1 className="font-display text-2xl font-bold text-[#F4F7F7]">{tr('НАСТРОЙКИ', lang)}</h1>
            <p className="text-xs text-[#A9B8B6] mt-1">
              {tr('Меняются сразу и хранятся вместе с сохранением.', lang)}
            </p>
          </div>
          <button
            onClick={onBack}
            className="px-4 py-2 bg-[#121C1D] hover:bg-[#19282a] border border-white/20 text-xs font-semibold uppercase tracking-[0.12em] flex items-center gap-2 cursor-pointer"
          >
            <ArrowLeft className="w-3.5 h-3.5" />
            {tr('НАЗАД', lang)}
          </button>
        </div>

        <div className="space-y-4">
          {/* Language */}
          <div className="p-4 bg-white/5 border border-white/10 flex items-center justify-between gap-4">
            <div>
              <div className="text-sm font-semibold">{tr('Язык', lang)}</div>
              <div className="text-xs text-[#A9B8B6]">{tr('Все тексты мода, имена противников и задания в бою.', lang)}</div>
            </div>
            <div className="flex gap-1.5 shrink-0">
              {(['en', 'ru'] as const).map((code) => (
                <button
                  key={code}
                  onClick={() => onChange({ ...settings, lang: code })}
                  className={`px-3 py-1.5 text-xs font-mono-tech font-bold uppercase border cursor-pointer ${
                    settings.lang === code
                      ? 'bg-[#5FF0D0] text-[#070B0C] border-[#5FF0D0]'
                      : 'bg-[#121C1D] text-[#A9B8B6] border-white/15'
                  }`}
                >
                  {code.toUpperCase()}
                </button>
              ))}
            </div>
          </div>

          {/* Music volume */}
          <div className="p-4 bg-white/5 border border-white/10 flex flex-col gap-2">
            <div className="flex items-center justify-between">
              <div className="text-sm font-semibold">{tr('Музыка меню', lang)}</div>
              <span className="font-mono-tech text-xs text-[#5FF0D0]">{settings.music}%</span>
            </div>
            <input
              type="range"
              min={0}
              max={100}
              value={settings.music}
              onChange={(e) => onChange({ ...settings, music: Number(e.target.value) })}
              className="accent-[#5FF0D0] cursor-pointer"
            />
          </div>

          {/* Toggles */}
          {[
            {
              key: 'animate' as const,
              title: tr('Анимации меню', lang),
              desc: tr('Плавное появление экранов и приближение карты.', lang),
            },
            {
              key: 'fight_hud' as const,
              title: tr('Задания в бою', lang),
              desc: tr('Список заданий в углу экрана во время боя.', lang),
            },
            {
              key: 'hp_bars' as const,
              title: tr('Полоски здоровья', lang),
              desc: tr('Штрихкод на контрактах. ВЫКЛ возвращает обычные полоски игры.', lang),
            },
          ].map((t) => {
            const on = settings[t.key];
            return (
              <div key={t.key} className="p-4 bg-white/5 border border-white/10 flex items-center justify-between gap-4">
                <div>
                  <div className="text-sm font-semibold">{t.title}</div>
                  <div className="text-xs text-[#A9B8B6]">{t.desc}</div>
                </div>
                <button
                  onClick={() => onChange({ ...settings, [t.key]: !on })}
                  className={`px-3.5 py-1.5 text-xs font-mono-tech font-bold uppercase border shrink-0 cursor-pointer ${
                    on
                      ? 'bg-[#5FF0D0]/20 text-[#5FF0D0] border-[#5FF0D0]'
                      : 'bg-white/5 text-[#63726F] border-white/15'
                  }`}
                >
                  {on ? tr('ВКЛ', lang) : tr('ВЫКЛ', lang)}
                </button>
              </div>
            );
          })}

          {/* Danger zone: reset save */}
          <div className="p-4 bg-[#5A1418]/25 border border-[#D7202C]/40 flex flex-wrap items-center justify-between gap-4 mt-4">
            <div>
              <div className="text-sm font-semibold text-[#FF4A55]">
                {pickText('Reset Campaign Save', 'Сбросить сохранение', lang)}
              </div>
              <div className="text-xs text-[#A9B8B6]">
                {pickText('Starts a fresh campaign from Stage 1.', 'Начать кампанию заново с Этапа 1.', lang)}
              </div>
            </div>
            {confirmReset ? (
              <div className="flex gap-2">
                <button
                  onClick={() => setConfirmReset(false)}
                  className="px-3 py-1.5 bg-white/10 text-xs font-semibold cursor-pointer"
                >
                  {pickText('Cancel', 'Отмена', lang)}
                </button>
                <button
                  onClick={() => {
                    setConfirmReset(false);
                    onResetCampaign();
                  }}
                  className="px-3 py-1.5 bg-[#D7202C] hover:bg-[#eb2d3a] text-white text-xs font-bold uppercase cursor-pointer"
                >
                  {pickText('Confirm Reset', 'Точно сбросить', lang)}
                </button>
              </div>
            ) : (
              <button
                onClick={() => setConfirmReset(true)}
                className="px-3.5 py-1.5 bg-[#5A1418] hover:bg-[#D7202C] border border-[#D7202C]/60 text-xs font-semibold uppercase flex items-center gap-1.5 cursor-pointer"
              >
                <RotateCcw className="w-3.5 h-3.5" />
                {pickText('Reset', 'Сброс', lang)}
              </button>
            )}
          </div>
        </div>
      </div>
    </div>
  );
};
