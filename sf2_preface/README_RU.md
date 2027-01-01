# Shadow Fight 2: Preface — v0.2.0, полная боевая кампания

Пакет для Project Eclipse 1.2.5 (core >=2.0 <3.0). Версия `0.2.0` расширяет
принятый вертикальный срез `a1_f1`: зарегистрированы **все 12 сюжетных боёв**
(`a1_f1`…`a4_f3`) и опциональный тренировочный `a0_sparring`. Схема состояния и
инвентарь совместимы с сохранениями `0.1.0` (state version 1, те же 38 полей).

## Установка и вход

Скопировать папку `sf2_preface` в `Eclipse/Mods/` (или установить архив) и
**полностью перезапустить** Eclipse. Версия в списке Mods — `0.2.0`.

Вход — только из **оригинального Dojo**: кнопка `sf2.ui.dojo_button` с id
`preface_entry`; событие `dojo_button` открывает свиток-меню. Старая кнопка карты
убирается в `session` через `sf2.map.hide_button("preface_entry")`.

`sf2.story.start_fight` принимается только на карте. Поэтому `flow.request_fight(code)`
запоминает выбранный бой, вызывает `sf2.world.open_scene("map")`, а в
`scene_enter("map")` один раз запускает `start_fight` (паттерн
`freelancer_foundation`). Это работает одинаково для карты и для Test Build из Dojo.

## Все бои

| Шаг | Бой | Противник | Lvl | Раунды | Skeleton | Оружие врага | Награда |
|---:|---|---|---:|---:|---|---|---|
| 1 | a1_f1 | Ren | 1 | 3×300с | Skeleton | preface_katana | Ronin Katana (Tempered, 2, lvl1, qual100, DMG10) + 60 |
| 2 | a1_f2 | Daichi | 2 | 3×300с | Skeleton | preface_sabers | случайное оружие 65% Common / 35% Tempered + 90 |
| 3 | a1_f3 | Sensei | 4 | 3×300с | Skeleton | preface_staff | 3× Ruby Shard + 150 |
| 4 | a2_f1 | Hori | 5 | 3×300с | Skeleton | preface_claws | Obsidian Shard + Amber Shard + 180 |
| 5 | a2_f2 | Baku | 7 | 3×300с | Skeleton | preface_staff | Jade Shard + Moonstone Shard + 220 |
| 6 | a2_f3 | Seiran, First Fang | 9 | 3×300с | Skeleton | preface_katana | Masterwork (3 гнёзда, lvl9) + Ruby Cut + 320 |
| 7 | a3_f1 | Kuro | 11 | 3×300с | Skeleton | preface_claws | Amber Cut + Obsidian Shard + 360 |
| 8 | a3_f2 | Goro | 13 | 3×300с | Skeleton | preface_sabers | Cinnabar (4 гнезда, lvl13) + Jade Cut + 420 |
| 9 | a3_f3 | Sora, the Fractured | 15 | 3×300с | Skeleton | preface_blade | Moonstone Cut + Obsidian Cut + 520; hot-ground behavior |
| 10 | a4_f1 | Tetsuo | 17 | 3×300с | Skeleton | preface_sabers | Obsidian Cut + Ruby Cut + 600 |
| 11 | a4_f2 | Sensei | 18 | 3×300с | Skeleton | preface_katana | Relic (5 гнёзд, lvl18) + 750 |
| 12 | a4_f3 | Seiran, the Hollow | 20 | 5×300с | Skeleton | preface_claws | Flawless Ruby + 1200; unlock `preface_end` |
| — | a0_sparring | Dojo Sparring | 3 | 1×99с | Skeleton | preface_staff | нет; `fight_progress`/`last_rewarded_step` не меняет |

Все противники — `sf2.fighters.register` от `core:warrior-templates/default`, с
`items={armor_leather, helm_light, weapon}` и полным набором on_prepare
`strength/ai_add` из §8 (для `a1_f1` — live-значения ниже). Данные боя —
`scripts/data/campaign.lua`. Все 12 story + a0 имеют собственные repeatable mode
`sf2_preface_<code>_mode`; mode `on_prepare` выбирает временного игрока по
`equipped_uid` и возвращает `EncounterPlan { player = fighter_handles[arch],
round_time = ... }`. Профиль не изменяется.

### Прогресс, диалоги и награды

- `fight_progress` 0…12 — источник открытий; на Map кнопки `LOCKED / AVAILABLE /
  CLEARED`, открыт следующий шаг. Все 12 кнопок зарегистрированы.
- Каждый сюжетный бой: pre-диалог → бой → атомарная награда в `fight_end` →
  post-диалог. Все 54 реплики Appendix A уже в `data/story.lua`.
- Guard: победа засчитывается только для шага `last_rewarded_step+1`; повтор и
  поражение ничего не выдают. Награда за шаг пишет одним `sf2.state.set`
  `fight_progress`, `last_rewarded_step`, монеты, камни, `inv_weapons_str` и
  `next_uid` (если есть оружие); затем `dlg_id=<code>_post`.
- 4 акт-экрана и эпилог (`a1.screen`…`a4.screen`, `epilogue`) показываются через
  `sf2.story.play_sequence`. `a1.screen` — однократный пролог перед pre-диалогом
  первого боя; `a2.screen`/`a3.screen`/`a4.screen`/эпилог запускаются после
  post-диалога последнего боя предыдущего акта. Прерванная последовательность
  возобновляется по `dlg_id/dlg_pos`.
- Камни: Shard=`_t1`, Cut=`_t2`, Flawless=`_t4`. Награды всех шагов — в таблице.
- Случайный `a1_f2`: `loot.roll_weapon(2,{65,35,0,0,0},next_uid)` (архетип 1..5,
  lvl2, qual95..105, слоты/аффиксы по редкости, уникальные аффиксы, MGC закрыт до
  progress6). При 12/12 случайный дроп **авто-продаётся** с зачислением salvage.
- Фиксированные сюжетные `a2_f3` Masterwork×3, `a3_f2` Cinnabar×4, `a4_f2`
  Relic×5 используют `loot.roll_story_weapon(level,rar,slots,uid)`: случайны
  архетип/качество/аффиксы, фиксированы редкость/слоты/уровень. При 12/12 такие
  гарантированные награды (как и `a1_f1`) открывают экран замены; выбор
  защищённого (`equipped`, `locked`, последний) запрещён, обмен и salvage
  записываются одним set.
- `a0_sparring`: собственная mode/награда—нет; победа не меняет state. Test Build
  в Dojo открывает challenge → бой.
- Достижения: `achievements.refresh_progress()` ставит биты 2/5/8 при progress≥3/6/12;
  бит0 — при награде `a1_f1`; `first_weapon` — при EQUIP; combo bits — в combat_hooks;
  merge bit — в forge. CLAIM остаётся единственным способом получить награду
  достижения; `mark_of_preface` ставит только CLAIM бита8.

## Баланс — временные live-отступления

В профиле пользователя активен **DE128 Very Hard**: его on_prepare даёт
strength≈2.904/minimum_ratio1.35, AI multipliers×1.5 + add. Без компенсации
первый бой оказался непроходим. Чтобы вся кампания была играбельной для проверки:

- `round_time=300` у всех 12 story-боёв (вместо 99); a0 — 99.
- `a1_f1`: strength .35, ai_add `{block=-.30,quick_attack=-.40,counter_attack=-.40,dodge=-.40}`
  (вместо §14 .85/...). Остальные — strength/ai_add из §8.
- **Campaign assist** в `combat_hooks` действует, пока `fight_progress<12`:
  без надетого earned-оружия исходящий ×3.00, входящий ×0.50;
  с оружием к обычному `total_bonus` добавляется исходящий ×2.00, входящий ×0.60.
  Заблокированные исходящие удары игрока снимаются с блока через
  `set_hit_blocked(false)`. Отдельное поведение `target="opponent"` держит ИИ
  240 тиков (~4с) в начале каждого раунда. После 12-й награды assist полностью
  выключается. DE128 и его файлы не изменяются. Это **provisional tuning**, не
  финальный баланс ТЗ; константы `MERCY_*` в combat_hooks.

## Исправленные боевые дефекты (важно для 0.2.0)

- `on_damage_dealing` получает `event.target=nil`, kind-flags (`weapon/unarmed`)
  часто nil; старые проверки полностью пропускали обычные melee-удары. Теперь
  отклоняются только явные `target=="self"` и `ranged/magic`.
- В live-callbacks `event.frame` часто nil. Все таймеры паттернов теперь берут
  `event.frame` при наличии, иначе собственные активные кадры из `on_tick`
  (`self.state.now`). `bleed_next`, `weakness_until`, кулдауны/шок работают от
  этого числового clock; состояние по-прежнему только round-state.
- `a3_f3` hot ground: `sora_hot_ground_behavior` on player, round-state `carry`,
  airborne Jump/ThrowFall/PhysicalFall сбрасывает carry; каждые 60 активных
  кадров −0.02 HP напрямую (без Jade/MGC).
- Ranged/Magic gating остаётся динамическим (`progress<5`/`<6` в
  `on_round_begin`), Amber/MGC charge — только при progress≥6.

## Что пока НЕ входит

- **Free Mode, пять тиров, pity, покупки тиров** — не подключены; Map прямо пишет,
  что Free Mode не входит. Соответственно `relic_hunter` бит7 не получается в
  обычной кампании (публичной выдачи Relic в Free Mode нет).
- Полная полировка арта (PNG — процедурные заглушки); WAV-файлы есть, но вызовы
  звука из кода не включены.
- `DEBUG_GRANTS=false` (release). 38 state-полей, version1 без изменений.

## Проверка

Офлайн (Fengari Lua 5.3, мок sf2): **21 группа PASS** —
`evidence/offline_logic_tests.txt`. Покрыты: state/codec/inventory/combat math/
patterns/forge/achievements; все 12 наград по порядку (coins 4870, 5 оружий,
камни, фиксированные редкости/слоты, биты достижений); pre/post всех 12 боёв и
акт-экраны; Map 12 кнопок; Test Build enabled; вход Act I → pre → start; locked
refuse; 12/12 auto-sale случайного дропа и атомарная замена Relic; новый
`roll_story_weapon`; combat hooks с nil frame/target и assist-множителями.

**Живого прогона версии 0.2.0 ещё не было.** В 0.1.0 живыми подтверждены:
загрузка, оригинальное Dojo, mode temporary player, победа в `a1_f1`, награда,
post-диалог, EQUIP. Последующие изменения (все 12 боёв, act screens, frame
fallback, расширенный assist) требуют полного перезапуска и проверки в Eclipse.
