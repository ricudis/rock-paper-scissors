---
name: Rock Paper Scissors Game
overview: "Add a rock-paper-scissors scene alongside the existing cucumber wash game, with a title-screen menu to pick either game. RPS runs turn-based rounds: the device picks and displays a hand, the player reports the physical opponent's choice, then win/lose/draw is shown with a running W/L score."
todos:
  - id: rps-logic
    content: Add src/game/rps.ts with Choice type, randomChoice, getOutcome, labels
    status: completed
  - id: rps-hands
    content: Add src/phaser/rpsHands.ts with procedural rock/paper/scissors hand drawing
    status: completed
  - id: rps-scene
    content: Add src/phaser/RpsScene.ts with turn state machine, score HUD, buttons, and round flow
    status: completed
  - id: title-menu
    content: Update TitleScene.ts to menu with Cucumber Wash and RPS options
    status: completed
  - id: wire-main
    content: Register RpsScene in main.ts and update index.html title
    status: completed
  - id: verify-build
    content: Run npm run build and manually smoke-test both games
    status: completed
isProject: false
---

# Rock-Paper-Scissors Game Plan

## Goal

Build a single-player referee app for offline rock-paper-scissors: the **device plays for you** (random rock/paper/scissors shown on screen), you **tap what the physical opponent played**, then the app shows **Win / Lose / Draw** and tracks **Wins** and **Losses** (draws shown but not counted). Keep the existing cucumber wash game; add a menu on the title screen to choose which game to play.

## Architecture

```mermaid
flowchart TD
  Title[TitleScene menu] -->|Cucumber Wash| Wash[WashScene]
  Title -->|Rock Paper Scissors| Rps[RpsScene]
  Wash -->|fail| Title
  Rps -->|menu| Title
  Rps --> RpsRound[startRound]
  RpsRound --> ShowMove[Show random hand]
  ShowMove --> PickOpp[Player picks opponent move]
  PickOpp --> Result[Show Win/Lose/Draw]
  Result -->|Next round| RpsRound
```

## Turn flow (RpsScene)

Each round follows a small state machine:

| State | What happens |
|-------|----------------|
| `showMove` | Pick random `rock \| paper \| scissors`, draw hand, show "You played: …" |
| `pickOpponent` | Show prompt + 3 tappable choice buttons |
| `result` | Compare moves, update W/L, show outcome text + "Next round" button |

**Outcome rules** (small pure module):

- Rock beats scissors, scissors beats paper, paper beats rock
- Same choice → **Draw** (display only; no W/L increment)

Pass cumulative `{ wins, losses }` via `scene.start('rps', { wins, losses })` when returning from title, same pattern as wash level data in [`src/phaser/WashScene.ts`](src/phaser/WashScene.ts).

## Files to add

### 1. [`src/game/rps.ts`](src/game/rps.ts) — game logic (~30 lines)

```ts
export type Choice = 'rock' | 'paper' | 'scissors'
export type Outcome = 'win' | 'lose' | 'draw'

export function randomChoice(): Choice
export function getOutcome(yours: Choice, opponent: Choice): Outcome
export function choiceLabel(c: Choice): string  // "Rock", "Paper", "Scissors"
```

No Phaser dependency — easy to reason about and test mentally.

### 2. [`src/phaser/rpsHands.ts`](src/phaser/rpsHands.ts) — procedural hand art

Reuse the skin-tone palette and rounded-rect style from `drawHand()` in [`src/phaser/WashScene.ts`](src/phaser/WashScene.ts) (lines ~294–334). Export three draw functions:

- `drawRockHand(g, w, h)` — closed fist
- `drawPaperHand(g, w, h)` — flat open palm, fingers spread
- `drawScissorsHand(g, w, h)` — index + middle extended, others curled

All drawn into a `Graphics` object inside a centered `Container`, matching the template's procedural approach (no asset loading).

### 3. [`src/phaser/RpsScene.ts`](src/phaser/RpsScene.ts) — main game scene

**Layout** (480×800 portrait, same as template):

- **Top bar:** `Wins: N   Losses: N` (persistent across rounds)
- **Center:** large hand container (~200×200)
- **Mid:** dynamic status text ("You played: Rock", "What did your opponent play?")
- **Bottom:** three choice buttons (Rock / Paper / Scissors) — built as `Container` with `Graphics` background + `Text`, `setInteractive({ useHandCursor: true })`
- **Result phase:** large colored outcome text ("You win!" green, "You lose!" red, "Draw" gray) + "Next round" button
- **Corner:** small "Menu" text → `scene.start('title')`

**Round lifecycle:**

1. `init(data)` — restore `wins` / `losses` from scene data (default 0)
2. `create()` — build static UI shell, call `startRound()`
3. `startRound()` — random choice, redraw hand, reset texts, enable opponent buttons
4. `onOpponentSelected(opponent)` — compute outcome, bump W/L if not draw, disable buttons, show result + next button
5. `onNextRound()` — call `startRound()` again

No motion input, no timer — pointer/tap only.

## Files to modify

### [`src/phaser/TitleScene.ts`](src/phaser/TitleScene.ts)

Turn into a **two-game menu**:

- Title: "Pick a Game" (or keep project branding + subtitle)
- Two tappable options with pulsing prompt style (reuse existing tween):
  - **Cucumber Wash** → `scene.start('wash', { level: 1 })` (keep motion permission flow for wash only)
  - **Rock Paper Scissors** → `scene.start('rps', { wins: 0, losses: 0 })`
- Remove global "tap anywhere to start"; each option is an explicit hit target (stacked vertically ~40% / ~55% of screen height)

### [`src/main.ts`](src/main.ts)

Register the new scene:

```ts
scene: [TitleScene, WashScene, RpsScene]
```

### [`index.html`](index.html)

Update `<title>` to something neutral (e.g. "Phaser Games").

## Files unchanged

- [`src/phaser/WashScene.ts`](src/phaser/WashScene.ts) — no changes
- [`src/input/motionInput.ts`](src/input/motionInput.ts) — still used by wash
- Build / Tauri config — no changes needed

## UI interaction details

**Choice buttons:** rounded rect backgrounds (`0x334155` default, `0x475569` on hover/press), label + small emoji or text ("Rock", "Paper", "Scissors"). Disable interaction (`disableInteractive`) during `result` state to prevent double-taps.

**Hand reveal:** optional short tween (scale 0.8→1.0, 200ms) when a new move is shown — matches the polish level of the title screen pulse without adding complexity.

**Draw handling:** show "Draw — same choice!" for ~1.5s worth of reading time; W/L counters unchanged (per your preference).

## Testing checklist

1. Title screen shows both game options; each launches correctly
2. RPS: each round shows a random hand; all three opponent buttons work
3. Win/lose/draw logic correct for all 9 matchups
4. W/L counters increment only on win/lose; persist across rounds within a session
5. "Menu" returns to title; starting RPS again resets score to 0
6. Cucumber wash still works (motion + pointer, level progression, fail → title)
7. `npm run build` passes TypeScript check

## Scope boundaries (intentionally out of scope)

- No `localStorage` persistence across app restarts
- No opponent AI (physical opponent only, player self-reports)
- No sound effects or sprite assets
- No changes to package name / Tauri app metadata
