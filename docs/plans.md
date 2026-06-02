# Plans & todos

Imported from Cursor plan files (see `oldocs/*.plan.md`). Phaser, cucumber-wash, and porting-only items are omitted. Statuses are reconciled with the current Flutter app (`lib/`, `test/`).

Status legend: **completed** · **pending** · **cancelled** (not applicable to this codebase)

---

## RPS core game

**Overview:** Offline reverse-RPS referee — the app shows your move; you report the opponent’s; track wins/losses.

| ID | Task | Status |
|----|------|--------|
| `rps-logic` | Add `lib/rps/rps.dart` with `Choice`, `Outcome`, `getOutcome`, `beats`/`losesTo`, labels | completed |
| `rps-scene` | Add `lib/ui/game_page.dart` — round loop, score HUD, opponent buttons, outcome feedback | completed |
| `wire-main` | Register app shell in `lib/main.dart` (splash → setup → game) | completed |
| `verify-build` | `flutter analyze` + `flutter test` + manual RPS smoke test | completed |
| `rps-hands` | Procedural hand drawing (web-only art path) | cancelled |

---

## Strategy algorithm

**Overview:** Replace random moves with a strategy engine (Rempton-style population rules + round history); gender at setup; adapt each round.

| ID | Task | Status |
|----|------|--------|
| `rps-helpers` | Add `beats` / `losesTo` to `lib/rps/rps.dart` | completed |
| `strategy-module` | Add `lib/rps/strategy.dart` — gender-biased baselines, history rules, `chooseStrategicMove` | completed |
| `setup-scene` | Setup UI for opponent gender (`SetupFlowPage` / `SetupPage`) | completed |
| `wire-scenes` | Connect setup → `GamePage` with `RpsStrategyState` | completed |
| `verify-build` | `flutter analyze` + full RPS flow smoke test | completed |

---

## App polish & architecture

**Overview:** Tactical move parity, readable results, testable pure logic, Android-first packaging (macOS kept).

| ID | Task | Status |
|----|------|--------|
| `strategy-parity` | `chooseStrategicMove`: repeat-twice, win/lose tactical branches, else mixture argmax | completed |
| `result-moment` | Win/Lose/Draw text during micropause; buttons disabled while locked | completed |
| `setup-stats-cache` | Preload/cache per-style stats on setup where practical | completed |
| `logic-tests` | Unit tests: `getOutcome`, tactical branches, belief normalization | completed |
| `packaging-android-first` | Package `dev.ricudis.rps`, app name/icons, macOS build OK | completed |
| `named-opponents` | Named opponent profiles + recent list + session seeding | completed |
| `play-again-cta` | Match-end “Play again” resets without leaving navigation stack | completed |

---

## Conditional-response (CR) cycling

**Overview:** Wang–Xu–Zhou (2014) stay/shift model blended into archetype mixture ([prediction](algorithm/prediction.md)).

| ID | Task | Status |
|----|------|--------|
| `cr-mapping` | `_shiftClockwise` / `_shiftCounterClockwise` + CR constants | completed |
| `cr-predictor` | `_predictOpponentMoveCR(state)` from last outcome + opponent move | completed |
| `cr-blend` | Blend CR into `predictOpponentMoveMixture` (`_crBlend = 0.2`) | completed |
| `tests` | `test/strategy_cr_test.dart` — mapping, normalization, mass ordering | completed |
| `validate` | `flutter analyze` + `flutter test` + manual cycling sanity check | completed |

---

## Game ideas & product direction

**Overview:** Expand reverse-RPS with modes, archetypes, hints, persistence — without replacing the core hook.

| ID | Task | Status |
|----|------|--------|
| `first-to-5` | First-to-5 mode + match-end screen | completed |
| `micropause` | Short delay after result with readable feedback | completed |
| `named-opponents-history` | Named opponents + per-style local history | completed |
| `hints` | `strategyHint` line under loss/streak conditions | completed |
| `archetypes-optional` | Archetype baselines + belief inference in `strategy.dart` | completed |
| `scope-feature` | Scope and ship First-to-5 + setup/game flow | completed |
| `pick-direction` | Pick next priority: timeline, extra modes, pass-and-play, or polish | pending |

See [game/ideas.md](game/ideas.md) for the backlog behind `pick-direction`.

---

## Suggested order (from design notes)

Completed iteration that matched the original “refined scope”:

1. ~~First to 5~~ (endless unchanged)
2. ~~Micropause on round result~~
3. ~~Named opponents + local history~~
4. ~~Hints~~

Next implementation order ([ideas](game/ideas.md#suggested-priority)):

1. Round timeline + optional hint control
2. Extra match modes (Survival / Best of 7)
3. Presentation juice (sound, reveal beat)
4. Quick rematch + match recap share (approved Jun 2026)
5. Mixture inspector + session histogram
6. Stats dashboard + backup & restore
7. Training lab + opponent notes

---

## Cursor plan source map

| `oldocs` file | Imported as |
|---------------|-------------|
| `rock_paper_scissors_game_b4f58537.plan.md` | **RPS core game** (RPS rows only) |
| `rps_strategy_algorithm_48350ab7.plan.md` | **Strategy algorithm** |
| `flutter_rps_port_e30f379f.plan.md` | **App polish & architecture** |
| `incorporate_cr_cycling_daedd9cb.plan.md` | **CR cycling** |
| `cr_integration_retry_af66bad4.plan.md` | Merged into **CR cycling** (empty `todos` in source) |
| `rps_game_ideas_f6c2526b.plan.md` | **Game ideas & product direction** |
| `rps-game-ideas-working-copy.md` | **Suggested order** + completed scope items |
| `rps-porting-guide.md` | Not imported |
| `rps-prediction-algorithm.md` | Content in [algorithm/prediction.md](algorithm/prediction.md) |
