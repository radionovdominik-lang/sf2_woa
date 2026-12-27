import React, { useState } from 'react';
import { TopBar } from './components/TopBar';
import { HubScreen } from './components/HubScreen';
import { BooksScreen } from './components/BooksScreen';
import { MapScreen } from './components/MapScreen';
import { ContractScreen } from './components/ContractScreen';
import { MarketScreen } from './components/MarketScreen';
import { ArsenalScreen } from './components/ArsenalScreen';
import { LevelsScreen } from './components/LevelsScreen';
import { RouletteScreen } from './components/RouletteScreen';
import { FightScreen } from './components/FightScreen';
import { ReportScreen } from './components/ReportScreen';
import { SettingsScreen } from './components/SettingsScreen';
import {
  buildMarketStock,
  buyMarketOffer,
  choosePack,
  claimLevelReward,
  cloneState,
  equipItem,
  grantXp,
  hasMarketAt,
  leaveMarket,
  loadCampaignState,
  loadSettings,
  resetCampaignState,
  resolveDefeat,
  resolveVictory,
  saveCampaignState,
  saveSettings,
  spinRoulette,
  unequipItem,
} from './game/engine';
import { applyVoucher, assembleVoucher } from './game/vouchers';
import type { CampaignState, FightStats, GameSettings, RouletteResult, ScreenId, VoucherTierId } from './game/types';

export default function App() {
  const [state, setState] = useState<CampaignState>(() => loadCampaignState());
  const [settings, setSettings] = useState<GameSettings>(() => loadSettings());
  const [screen, setScreen] = useState<ScreenId>(() => {
    const initial = loadCampaignState();
    return initial.pending_report ? 'report' : 'hub';
  });

  const lang = settings.lang;

  const commit = (mutator: (draft: CampaignState) => void) => {
    setState((prev) => {
      const next = cloneState(prev);
      mutator(next);
      saveCampaignState(next);
      return next;
    });
  };

  const handleSettingsChange = (next: GameSettings) => {
    setSettings(next);
    saveSettings(next);
  };

  const handleChoosePack = (packId: string) => {
    commit((draft) => {
      choosePack(draft, packId);
    });
    setScreen('map');
  };

  const handleSelectTerritory = (territoryId: string) => {
    commit((draft) => {
      draft.selected_territory_id = territoryId;
    });
  };

  const handleSelectPrestige = (questId: string) => {
    commit((draft) => {
      draft.prestige_selected = questId;
    });
  };

  const handleDepart = () => {
    const marketOpen = hasMarketAt(state, state.selected_territory_id);
    if (marketOpen) {
      commit((draft) => {
        draft.awaiting_fight = true;
        if (!draft.market_pending) {
          draft.market_pending = true;
          buildMarketStock(draft);
        }
      });
      setScreen('market');
      return;
    }
    commit((draft) => {
      draft.awaiting_fight = true;
    });
    setScreen('fight');
  };

  const handleMarketBuy = (index: number): { ok: boolean; error?: string } => {
    let result: { ok: boolean; error?: string } = { ok: false };
    setState((prev) => {
      const next = cloneState(prev);
      result = buyMarketOffer(next, index, lang);
      if (result.ok) saveCampaignState(next);
      return next;
    });
    return result;
  };

  const handleMarketLeave = () => {
    commit((draft) => {
      leaveMarket(draft);
    });
    setScreen('fight');
  };

  const handleVictory = (stats: FightStats) => {
    commit((draft) => {
      resolveVictory(draft, stats, lang);
    });
    setScreen('report');
  };

  const handleDefeat = (result: 'loss' | 'surrender') => {
    commit((draft) => {
      resolveDefeat(draft, result, lang);
    });
    setScreen('report');
  };

  const handleClearReport = (goTo: ScreenId) => {
    commit((draft) => {
      draft.pending_report = null;
    });
    setScreen(goTo);
  };

  const handleEquip = (instanceId: string) => {
    commit((draft) => equipItem(draft, instanceId));
  };

  const handleUnequip = (instanceId: string) => {
    commit((draft) => unequipItem(draft, instanceId));
  };

  const handleAssembleVoucher = (tierId: VoucherTierId) => {
    commit((draft) => {
      assembleVoucher(draft, tierId);
    });
  };

  const handleApplyVoucher = (instanceId: string, tierId: VoucherTierId, enchantId: string) => {
    commit((draft) => {
      const item = [...draft.stash, ...draft.loadout].find((i) => i.instance_id === instanceId);
      if (item) applyVoucher(draft, item, tierId, enchantId);
    });
  };

  const handleClaimLevel = (level: number) => {
    commit((draft) => {
      claimLevelReward(draft, level);
    });
  };

  const handleTestGrantXp = (xp: number) => {
    commit((draft) => {
      grantXp(draft, xp);
    });
  };

  const handleSpin = (): RouletteResult | null => {
    let result: RouletteResult | null = null;
    setState((prev) => {
      const next = cloneState(prev);
      result = spinRoulette(next, lang);
      if (result) saveCampaignState(next);
      return next;
    });
    return result;
  };

  const handleReset = () => {
    const fresh = resetCampaignState();
    setState(fresh);
    setScreen('hub');
  };

  return (
    <div className={`min-h-screen flex flex-col bg-[#070B0C] text-[#F4F7F7] ${settings.animate ? '' : 'no-anim'}`}>
      <TopBar state={state} lang={lang} screen={screen} onNavigate={setScreen} />

      <main className="flex-1">
        {screen === 'hub' && <HubScreen state={state} lang={lang} onNavigate={setScreen} />}
        {screen === 'books' && (
          <BooksScreen
            state={state}
            lang={lang}
            onChoosePack={handleChoosePack}
            onBack={() => setScreen('hub')}
          />
        )}
        {screen === 'map' && (
          <MapScreen
            state={state}
            lang={lang}
            onSelectTerritory={handleSelectTerritory}
            onOpenContract={() => setScreen('contract')}
            onBack={() => setScreen('hub')}
          />
        )}
        {screen === 'contract' && (
          <ContractScreen
            state={state}
            lang={lang}
            onSelectPrestige={handleSelectPrestige}
            onDepart={handleDepart}
            onBack={() => setScreen('map')}
          />
        )}
        {screen === 'market' && (
          <MarketScreen
            state={state}
            lang={lang}
            onBuy={handleMarketBuy}
            onLeave={handleMarketLeave}
          />
        )}
        {screen === 'arsenal' && (
          <ArsenalScreen
            state={state}
            lang={lang}
            onEquip={handleEquip}
            onUnequip={handleUnequip}
            onAssembleVoucher={handleAssembleVoucher}
            onApplyVoucher={handleApplyVoucher}
            onBack={() => setScreen('hub')}
          />
        )}
        {screen === 'levels' && (
          <LevelsScreen
            state={state}
            lang={lang}
            onClaimLevel={handleClaimLevel}
            onTestGrantXp={handleTestGrantXp}
            onBack={() => setScreen('hub')}
          />
        )}
        {screen === 'roulette' && (
          <RouletteScreen
            state={state}
            lang={lang}
            onSpin={handleSpin}
            onBack={() => setScreen('hub')}
          />
        )}
        {screen === 'fight' && (
          <FightScreen
            state={state}
            settings={settings}
            lang={lang}
            onVictory={handleVictory}
            onDefeat={handleDefeat}
          />
        )}
        {screen === 'report' && state.pending_report && (
          <ReportScreen
            report={state.pending_report}
            lang={lang}
            onContinue={() => handleClearReport('hub')}
            onArsenal={() => handleClearReport('arsenal')}
          />
        )}
        {screen === 'settings' && (
          <SettingsScreen
            settings={settings}
            lang={lang}
            onChange={handleSettingsChange}
            onResetCampaign={handleReset}
            onBack={() => setScreen('hub')}
          />
        )}
      </main>
    </div>
  );
}
