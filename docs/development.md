# Development

## Architecture

Game logic lives in **`lib/rps/`** as pure Dart (no Flutter imports). UI in **`lib/ui/`** calls into strategy, stats, and settings. This keeps unit tests fast and independent of widgets.

```
lib/
  rps/          # rules, profiles, strategy, persistence
  ui/           # splash, setup flow, game screen
test/           # unit + widget smoke tests
```

**Entry:** `lib/main.dart` → splash (~1.2s, tap to skip) → `SetupFlowPage` → `GamePage`.

**Alternate UI:** `lib/ui/setup_page.dart` offers a single-screen setup (gender, mode, optional name, pick archetype card with per-style record). The shipped app uses `SetupFlowPage` instead; `SetupPage` remains for experiments or future flows.

---

## Storage keys (`shared_preferences`)

| Key | Module | Contents |
|-----|--------|----------|
| `wtc:rps:opponentStats:v1` | `local_stats.dart` | Per `gender:archetype` → wins, losses, rounds, bestWinStreak |
| `wtc:rps:namedOpponentStats:v2` | `named_opponents.dart` | Per opponent name → stats, lastKnownStyle, recentRounds (≤20), styleBeliefs |
| `wtc:rps:namedOpponents:recent:v1` | `named_opponents.dart` | Recent opponent names (≤12) |
| `wtc:rps:settings:*:v1` | `settings.dart` | Legacy setup snapshot (gender, mode, archetype, name) |
| `wtc:rps:settings:*:v2` | `settings.dart` | Selection type, saved name, gender/mode hints |

---

## Running tests

```bash
flutter analyze
flutter test
```

### Test files

| File | Covers |
|------|--------|
| `test/rps_logic_test.dart` | `getOutcome`, tactical branches, belief sum ≈ 1, likelihood floor |
| `test/strategy_cr_test.dart` | CR shifts, mass ordering after win/lose, mixture normalization |
| `test/strategy_adaptive_test.dart` | Confidence stays &lt; 0.97 after habit shift |
| `test/named_opponents_test.dart` | Save/load named profiles and rounds |
| `test/settings_test.dart` | Settings v2 round-trip |
| `test/widget_test.dart` | App launches (splash shell) |

**Seeded RNG:** pass a fixed `Random` to `chooseStrategicMove(state, rng)` to reproduce opening samples.

---

## Manual smoke checklist

1. Splash → setup → start a match (saved, new named, and anonymous paths).
2. Each round: “Play this” updates; opponent buttons work; WIN/LOSE/DRAW shows during micropause; buttons stay disabled until next round.
3. All nine matchups score correctly; draws do not change W/L.
4. Reading updates; SnackBar on archetype change; hints after 2+ losses or zero streak.
5. First to 5 ends at 5 wins; Play again resets match; Back to setup returns.
6. Named opponent: re-open same name → gender locked, seeded beliefs/rounds; delete removes history.
7. Setup archetype cards (if using `SetupPage`) show `Record: W-L` for current gender.

---

## Strategy module surface (`lib/rps/strategy.dart`)

| Symbol | Role |
|--------|------|
| `RoundRecord` | One round’s moves + outcome |
| `RpsStrategyState` | gender, archetypeGuess, roundHistory, styleBeliefs |
| `createStrategyState` | Initial beliefs (optional archetype tilt ×1.75) |
| `normalizeSeedBeliefsForGender` | Sanitize saved beliefs for session gender |
| `predictOpponentMoveMixture` | Style mixture + CR blend (public for tests/debug) |
| `chooseStrategicMove(state, rng)` | Your move for this round |
| `recordRound` | Bayesian update + adaptive prior mix; append history |
| `topInferredStyle` | Best style + confidence |
| `strategyHint` | UI hint string |
| `roundRecordFromJson` | Deserialize saved rounds |
| `crShiftClockwise` / `crShiftCounterClockwise` / `crPredictOpponentMove` | Test helpers for CR |
