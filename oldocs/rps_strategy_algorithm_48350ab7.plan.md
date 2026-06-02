---
name: RPS Strategy Algorithm
overview: Replace random move selection with a strategy engine based on the Rempton Games article, add a dedicated setup scene to ask opponent gender before the first round, and track round history to adapt predictions after each throw.
todos:
  - id: rps-helpers
    content: Add beats/losesTo helpers to src/game/rps.ts
    status: completed
  - id: strategy-module
    content: Create src/game/rpsStrategy.ts with gender-biased prediction and round-history rules
    status: completed
  - id: setup-scene
    content: Create src/phaser/RpsSetupScene.ts with Male/Female selection UI
    status: completed
  - id: wire-scenes
    content: Update TitleScene, main.ts, and RpsScene to use setup + strategy engine
    status: completed
  - id: verify-build
    content: Run npm run build and smoke-test full RPS flow
    status: completed
isProject: false
---

# RPS Strategy Algorithm Plan

## Goal

The device currently picks a random move in [`src/phaser/RpsScene.ts`](src/phaser/RpsScene.ts). Replace that with a **strategic chooser** derived from [the Rempton Games article](https://remptongames.com/2024/08/24/how-to-win-rock-paper-scissors-and-why-it-matters-more-than-you-think/), and add a **dedicated setup screen** (user preference) that asks whether the physical opponent is male or female before round 1.

Game flow stays the same after setup: device shows its move, player reports opponent's move, win/lose/draw is scored.

## Article rules to encode

| Situation | Predicted opponent behavior | Our counter-move |
|-----------|----------------------------|------------------|
| **Opening throw** | Rock is most common (>35%); extra likely for **male** players | Play **Paper** |
| **Opening vs experienced** (optional fallback after several rounds) | Won't lead rock; may lead paper | Play **Scissors** (article's level-2 opening) |
| **We won last round** | Opponent avoids repeating their losing sign; often switches to **what beat them** (our last sign) | Play sign that **beats our last sign** (e.g. we played Paper → play Scissors) |
| **We lost last round** | Opponent likely **repeats** their winning sign | Play sign that **beats opponent's last sign** |
| **Opponent played same sign 2x in a row** | Very likely to **switch** next | Play sign that **loses to** the repeated sign (worst case is a tie if they switch) |
| **Baseline (no strong signal)** | Population skew: rock > paper > scissors | Weight predictions accordingly; pick move beating highest-weight sign |

```mermaid
flowchart TD
  Setup[RpsSetupScene gender pick] --> Game[RpsScene]
  Game --> Predict[predictOpponentMove]
  Predict --> Choose[chooseCounterMove]
  Choose --> Show[Show emoji move]
  Show --> Report[Player reports opponent]
  Report --> Record[Append round history]
  Record --> Next[Next round]
  Next --> Predict
  Game -->|Menu| Title[TitleScene]
```

## New / modified files

### 1. [`src/game/rpsStrategy.ts`](src/game/rpsStrategy.ts) (new)

Pure strategy module — no Phaser dependency.

**Types:**
```ts
export type OpponentGender = 'male' | 'female'
export type RoundRecord = { ourChoice: Choice; opponentChoice: Choice; outcome: Outcome }

export type RpsStrategyState = {
  gender: OpponentGender
  roundHistory: RoundRecord[]
}
```

**Helpers** (extend [`src/game/rps.ts`](src/game/rps.ts) minimally):
- `beats(c: Choice): Choice` — rock→scissors, scissors→paper, paper→rock
- `losesTo(c: Choice): Choice` — inverse of beats

**Core functions:**

- `createStrategyState(gender)` — empty history
- `predictOpponentMove(state): Record<Choice, number>` — weighted probabilities, normalized to 1.0
  - Baseline weights from article: rock 0.37, paper 0.33, scissors 0.30
  - Male modifier: +0.08 rock, −0.04 paper, −0.04 scissors (keeps sum = 1)
  - Round 0: boost rock weight further (opening bias), then pick counter via `chooseCounterMove`
  - Apply outcome rules from last round (win/lose/draw) on top of baseline
  - Apply double-repeat rule when last two opponent picks match
- `chooseStrategicMove(state): Choice` — returns `beats(argmax(predictOpponentMove))`
  - Tie-break among equal weights: prefer paper on round 0 (article's beginner opening)

**Rule priority** (later rules multiply/adjust weights on top of baseline):
1. Double-repeat opponent sign → suppress that sign heavily, favor switch
2. Last outcome win → down-weight opponent's last sign, up-weight our last sign
3. Last outcome lose → up-weight opponent's last sign
4. Draw → slight down-weight of both repeated signs

Round 0 with no history: skip history rules; use gender-biased baseline only → counter highest predicted sign (expect paper for male/female).

### 2. [`src/phaser/RpsSetupScene.ts`](src/phaser/RpsSetupScene.ts) (new)

Portrait screen matching existing UI style (dark bg, rounded buttons):

- Title: "Who are you playing?"
- Subtitle: "This helps pick a smarter opening move"
- Two tappable cards: **Male** / **Female**
- Small back link → `title`
- On pick → `scene.start('rps', { gender, wins: 0, losses: 0 })`

Reuse button/card styling patterns from [`src/phaser/TitleScene.ts`](src/phaser/TitleScene.ts) `createMenuOption`.

### 3. [`src/phaser/RpsScene.ts`](src/phaser/RpsScene.ts) (modify)

- Extend `RpsData`: `{ gender: OpponentGender; wins?; losses? }`
- Require `gender` in `init()`; if missing, redirect to `rps-setup` (safety)
- Replace `randomChoice()` with strategy engine:
  - Keep `strategyState` as private field, rebuilt from `gender` + accumulated `roundHistory`
  - `startRound()` → `yourChoice = chooseStrategicMove(strategyState)`
  - `onOpponentSelected()` → push `{ ourChoice, opponentChoice, outcome }` to history before next round
- Optional small hint line under score (non-intrusive): `"Strategy mode"` so player knows moves aren't random

### 4. [`src/phaser/TitleScene.ts`](src/phaser/TitleScene.ts) (modify)

- RPS menu option → `scene.start('rps-setup')` instead of launching `rps` directly
- Update RPS subtitle to mention strategic play

### 5. [`src/main.ts`](src/main.ts) (modify)

Register new scene:
```ts
scene: [TitleScene, WashScene, RpsSetupScene, RpsScene]
```

### 6. [`src/game/rps.ts`](src/game/rps.ts) (modify)

Add `beats()` / `losesTo()` exports used by strategy module. Keep `randomChoice()` unused by RPS scene (can remain for tests/fallback).

## Example strategy behavior

**Round 1, male opponent:**
- Predict ~45% rock → play **Paper**

**Round 2, we won with Paper vs their Rock:**
- Opponent unlikely to repeat rock; likely switches to paper → predict paper ↑ → play **Scissors**

**Round 3, opponent played Scissors twice:**
- Predict switch away from scissors → we play **Scissors** (loses to scissors; tie worst case)

## Testing checklist

1. Title → RPS → setup screen appears with Male/Female
2. Picking gender starts game; Menu → title → RPS resets through setup
3. Round 1 is deterministic given gender (not random)
4. After reporting opponent moves, subsequent device moves change based on history
5. Win/lose/draw scoring unchanged
6. `npm run build` passes

## Scope boundaries

- No "experienced opponent" toggle UI (article's scissors opening only emerges via adaptive history after a few rounds if signals conflict — round-0 always uses gender-biased paper counter)
- No strategy explanation tooltip (can add later)
- No persistence across app restarts
