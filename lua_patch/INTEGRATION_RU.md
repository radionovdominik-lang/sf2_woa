# Интеграция обновлений в мод `sf2_woa` (Project Eclipse 1.2.5 / Luau 0.749)

Все готовые модули устанавливаются в `scripts/` скриптом `apply_changes.py` и написаны **без `pcall`** (под песочницу Luau 0.749).

Скрипт `apply_changes.py` теперь работает как **компактный идемпотентный патчер по якорям** с автоматическими бэкапами `.bak` и флагом `--rollback`:
- `scripts/foundation.lua` — автоматически поднимает `SCHEMA_VERSION` до **`9`** (исправляет `STATE003: Saved state schema 8 is newer than supported schema 6`).
- `scripts/main.lua` — автоматически добавляет 8 плоских полей в `fields = { ... }`, миграции **`[6]`**, **`[7]`**, **`[8]`** в `sf2.state.register` и вызов `require("alerted").register_perks()`.
- `scripts/levels.lua`, `scripts/roulette.lua`, `scripts/alerted.lua`, `scripts/woa_rework_config.lua` — устанавливаются целиком.
- `scripts/vouchers.lua` — если якоря совпадают, подставляет нерф `0.10` / `0.15` (иначе выводит `[MANUAL]` без порчи файла).

> **Важно:** Строки `sf2.state` ограничены 2048 символами, поэтому списки (`claimed_levels`, `lost_story_keys`, `alerted_territories`) хранятся как CSV (`Config.list_to_csv` / `Config.csv_to_list`).

---

## Оставшиеся точечные подключения (после проверки запуска в игре)

### 1. `scripts/weapon_catalog.lua` (Сюжетная редкость)
- Подключите `local Config = require("woa_rework_config")` и `local Levels = require("levels")`.
- Добавьте редкости `Config.RARITIES.story` (`#9B59F6`) и `Config.RARITIES.contraband` (`#E03C46`).
- При выдаче сюжетного предмета из `Levels.claim(...)` сохраняйте `original_rarity` и `power_override` (`Levels.story_power_of`), чтобы смена цвета/редкости на `story` не меняла урон.
- При потере сюжетного предмета вызывайте `Levels.mark_story_lost(state, item.key)`.

### 2. `scripts/vouchers.lua` (Нерф чар и частей ваучеров)
- Для редких (`bleeding`, `time_bomb`, `stun`) и эпических (`frenzy`, `lifesteal`, `magic_recharge`) ваучеров: шанс **`0.10` (10%)**.
- Для `lifesteal`: восстановление **`0.15` (15%)** от урона удара.
- В `MARKET_FRAGMENT_DROP` оставьте **только** `common` (50%), `uncommon` (30%), `rare` (20%).
- Для всех вражеских/боссовых зачарований умножайте шанс срабатывания на `Config.ENEMY_ENCHANT_MULT` (`0.5`).

### 3. `scripts/inventory_poc.lua` (1 предмет за бой + Глава 5 + Hardmode)
- Замените ролл дропа на `Config.roll_single_fight_drop(rng_next, state.hardmode_active)` (`epic 10%`, `rare 30%`, `uncommon 40%`, `common 50%`, максимум 1 предмет; в Hardmode `10%` на `legendary`).
- При завершении **5-й завершающей главы** (до Hardmode): выдайте 100% неполученный `legendary` (weapon / ranged / magic) и поставьте `state.hardmode_active = true`.

### 4. `scripts/black_market.lua` (Экономика ×3 + Токен «47»)
- Считайте цену оружия через `Config.compute_weapon_price(base_rarity, extra_pct, is_story)` (от 2,000, +20%…+35% за тир).
- Потерянные сюжетные предметы из `lost_story_csv` выставляйте по цене **×3** с редкостью `story` (`#9B59F6`).
- Уберите продажу `epic` частей ваучеров.
- Добавьте оффер **Assassination Token «47»** (`Config.RARITIES.contraband`, **100 Blood Crystals**).

### 5. `scripts/quests.lua` (Guilded Quests + Hardcore Quests)
- Помечайте Hardcore с шансом `Config.roll_is_hardcore(rng_next)` (25%).
- Награда за любой Guilded Quest: `Config.roll_guilded_reward(rng_next, q.is_hardcore)` (+1 эпич. часть и круглые 1,000–2,000 монет; для Hardcore — 2× частей и +1 токен «47»).
- За выполнение **всех дополнительных заданий** контракта: +1 токен «47».

### 6. `scripts/contract_flow.lua` (Alerted Territory)
- Поражение от синдикатов: если `Alerted.is_alerted` → `Alerted.reset_run(state)`; иначе → потеря снаряжения + `Alerted.alert_random(state, open_ids, rng_next)`.
- Поражение от босса на встревоженной локации → `Alerted.reset_run(state)`.
- Победа на встревоженной локации → `Alerted.clear(state, territory_id)`.
- Перед боем на встревоженной локации вешайте перки:
  - синдикат: случайное чары оружия (×0.5) + `woa_alerted_syndicate_heal`;
  - босс: `woa_alerted_boss` (3 суперброни + 1% HP / 3 сек при HP ≤ 30%).

### 7. `scripts/ui_hub.lua` (Строгий стиль Hitman)
- Добавьте в верхнюю панель сдержанные кнопки без неона (палитра `Config.THEME_HITMAN`):
  - `LVL <mastery_level>` (открывает шкалу 1–200 из `scripts/levels.lua`),
  - `47 <assassination_tokens>` (открывает рулетку из `scripts/roulette.lua`).
- На карте встревоженные территории выделяйте тонкой красной рамкой и коротким предупреждением о сбросе забега.

---

## Быстрая проверка после запуска `apply_changes.py`
1. Запустите `python3 apply_changes.py --dry-run` и проверьте вывод.
2. Запустите `python3 apply_changes.py` в корне `sf2_woa`.
3. Войдите в игру и в Dojo — убедитесь, что `STATE003` и ошибки `scripts/main.lua:202` исчезли.
4. При необходимости отката запустите `python3 apply_changes.py --rollback`.
