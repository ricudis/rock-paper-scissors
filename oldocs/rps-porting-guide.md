# RPS Porting Guide (Phaser → Flutter)

This repo contains a Rock–Paper–Scissors game that is intentionally **not classic simultaneous RPS**.
The core twist is: **the app chooses “your move”** (to help you win), and **you tap what the opponent played**.

This document describes the web/Phaser implementation (source of truth) and how it maps to the new Flutter app.

---

## High-level loop

1. **Setup**: Choose opponent **gender**, **mode**, and an initial **archetype guess**.
2. **Round start**: The strategy engine chooses **your move**.
3. **Player input**: You tap **what the opponent played** (Rock/Paper/Scissors).
4. **Outcome**: The app computes Win/Lose/Draw and updates:
   - scoreboard and streak
   - opponent-style beliefs (inference)
   - local opponent record (persistent stats)
5. **Micropause**: short delay (UX), then next round.
6. **Match end**: only in “First to 5” mode (wins >= 5).

---

## Source-of-truth modules (web implementation)

### Rules + types
- **File**: `src/game/rps.ts`
- **Responsibilities**:
  - `Choice`: `'rock' | 'paper' | 'scissors'`
  - `Outcome`: `'win' | 'lose' | 'draw'`
  - helpers: `beats`, `losesTo`, `getOutcome`, `choiceEmoji`, `choiceLabel`

### Opponent taxonomy
- **File**: `src/game/rpsProfiles.ts`
- **Responsibilities**:
  - `RpsMode`: `'endless' | 'firstTo5'`
  - `OpponentGender`: from `rpsStrategy.ts` (`'male' | 'female'`)
  - `OpponentArchetype`: `'aggressive' | 'copycat' | 'chaotic' | 'analyst'`
  - `OpponentStyle`: `{ gender, archetype }`
  - labels/subtitles: `ARCHETYPE_LABEL`, `ARCHETYPE_SUBTITLE`
  - serialization key: `styleKey(style) => "gender:archetype"`
  - enumeration: `allStyles()`

### Persistence (local record vs opponents)
- **File**: `src/game/rpsLocalStats.ts`
- **Storage key**: `wtc:rps:opponentStats:v1`
- **Stored shape**:
  - per `styleKey`: `{ wins, losses, rounds, bestWinStreak }`
- **API**:
  - `getOpponentStats(style)`
  - `recordRoundForOpponent(style, outcome, currentWinStreak)`

### Strategy engine (the “AI”)
- **File**: `src/game/rpsStrategy.ts`
- **Core idea**:
  - Maintain a probability distribution (“beliefs”) over opponent styles (archetypes), within the session’s chosen gender
  - Predict opponent move distribution per style
  - Mix predictions across styles using current beliefs
  - Choose the counter-move that maximizes expected win
  - After observing the opponent move, update beliefs (“Bayesian-ish” likelihood update)

Key exported pieces:
- `createStrategyState(gender, archetype)`:
  - sets **prior** beliefs with a small tilt toward the selected style
- `chooseStrategicMove(state)`:
  - **round 1**: uses a blended opening policy (varied but still advantageous)
  - later rounds: uses prediction + a few tactical rules (see below)
- `recordRound(state, record)`:
  - appends `RoundRecord`
  - updates `styleBeliefs` by multiplying each style’s prior by likelihood of observed move
- `getTopInferredStyle(state)`:
  - returns most likely style and confidence
- `getStrategyHint(state)`:
  - short hint string based on inferred archetype + last outcome

#### Strategy details (important for port parity)

**State**
- `roundHistory`: list of `{ ourChoice, opponentChoice, outcome }`
- `styleBeliefs`: map `styleKey -> probability` (sums to 1). In Flutter, this is **restricted to the chosen gender** so the in-game “Reading” never flips gender mid-match.

**Baseline weights**
- Start from base distribution approximately:
  - Rock 0.37 / Paper 0.33 / Scissors 0.30
- Adjustments:
  - `male`: rock-biased
  - `aggressive`: rock-biased
  - `chaotic`: near-uniform

**Per-style prediction rules** (`predictOpponentMoveForStyle`)
- On first round, apply an opener boost (especially for aggressive).
- On later rounds, modify weights based on:
  - copycat: boosts probability of repeating `ourLast`
  - repeat behavior: if opponent repeated last move, penalize repeating again and boost alternatives
  - outcome-conditioned behavior: different responses after win/lose/draw

**Choosing our move**
- Round 1: compute best counter weights from the mixture prediction, then blend with uniform
  - this avoids always opening with the same move (less predictable) while keeping an advantage
- Later rounds:
  - If opponent repeated same move twice, choose `losesTo(lastOpp)` (counter the expected switch)
  - If we won last: choose `beats(ourLast)` (anticipate their adjustment)
  - If we lost last: choose `beats(opponentLast)` (counter their press)
  - Else: choose counter to mixture argmax

---

## UI + flow (web/Phaser)

### Setup screen
- **File**: `src/phaser/RpsSetupScene.ts`
- **Inputs**:
  - Opponent gender toggle (male/female)
  - Mode toggle (endless / first-to-5)
  - Archetype cards (Aggressive/Copycat/Chaotic/Analyst)
- **Record display**:
  - Each archetype card displays stored record for that style key
  - Note: record is computed using current selected gender + archetype
- **Start**:
  - starts `RpsScene` with `{ gender, archetype, mode, wins: 0, losses: 0 }`

### Gameplay screen
- **File**: `src/phaser/RpsScene.ts`
- **State**:
  - `wins`, `losses`, `winStreak`
  - `yourChoice` (chosen by strategy)
  - `strategyState`
  - `mode`
  - `opponentStyle` (selected at setup)
- **Displayed**:
  - Score + mode label
  - “Reading” line (top inferred style + confidence)
  - Hint line (strategy hint; shown based on conditions)
  - Large emoji of `yourChoice`
  - Buttons for opponent move input (Rock/Paper/Scissors)
- **Micropause**:
  - after input/outcome update, delay before next round so results are readable
- **First-to-5**:
  - when wins >= 5, show match-end overlay and return to setup

---

## Flutter mapping (what we’ve implemented so far)

Flutter lives in `flutter_rps/` and keeps only **Android + macOS** targets.

### Core logic (ported)
- `flutter_rps/lib/rps/rps.dart` ↔ `src/game/rps.ts`
- `flutter_rps/lib/rps/profiles.dart` ↔ `src/game/rpsProfiles.ts`
- `flutter_rps/lib/rps/strategy.dart` ↔ `src/game/rpsStrategy.ts`
- `flutter_rps/lib/rps/local_stats.dart` ↔ `src/game/rpsLocalStats.ts`
  - uses `shared_preferences` instead of `localStorage`
  - keeps the same storage key: `wtc:rps:opponentStats:v1`

### Screens
- Setup: `flutter_rps/lib/ui/setup_page.dart`
- Game: `flutter_rps/lib/ui/game_page.dart`

### What’s intentionally simplified right now
- Styling is “close enough” to prove the loop; Phaser’s fancier button rendering/hover states aren’t replicated 1:1 yet.
- “Reading” + hint display are present, but can be tuned to match the exact web conditions/word-wrap behavior.

---

## Porting checklist (if you want strict parity)

- **Rules parity**: `getOutcome`, `beats`, `losesTo` and choice ordering (must match).
- **Randomness**:
  - Web uses `Math.random()`; Flutter uses `Random()`.
  - If you want deterministic tests, inject a seeded RNG.
- **Opening move variation**:
  - Keep the same “strategic blend” so the first move is varied but still advantaged.
- **Belief update**:
  - Ensure the likelihood floor remains (web uses `max(0.03, ...)`) so styles don’t collapse to zero permanently.
- **Persistence**:
  - Keep the same key semantics: stats indexed by `gender:archetype`.
- **Mode behavior**:
  - First-to-5 ends at wins >= 5, not rounds.
- **Micropause**:
  - Keep a short delay after result before starting next round (web is ~320ms).

