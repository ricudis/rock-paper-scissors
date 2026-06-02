# Game overview

The app is **not classic simultaneous rock–paper–scissors**. The twist:

- The **strategy engine chooses your move** (to maximize expected win under the current prediction).
- You **tap what the opponent played** (rock, paper, or scissors).

The meta-game is **reading people and patterns**: the device is your strategist; you report what the physical opponent did.

---

## Design principles

- **Help the player win** — predictions are first-class: surface them, use them for move choice, and refine them by inferring opponent style over time.
- **Do not replace the hook** with vanilla simultaneous RPS; extensions should deepen pattern-reading, not swap the core loop.

---

## Rules (`lib/rps/rps.dart`)

| Your move | Beats |
|-----------|--------|
| Rock | Scissors |
| Scissors | Paper |
| Paper | Rock |

Same choice → **draw**. `getOutcome(yours, opponent)` returns win / lose / draw from **your** perspective.

Helpers: `beats(c)`, `losesTo(c)`, `choiceLabel`, `choiceEmoji` (✊ ✋ ✌️).

---

## Core loop

```mermaid
flowchart LR
  Setup[Setup: gender, mode, opponent] --> Round[Engine picks YOUR move]
  Round --> Guess[You tap opponent move]
  Guess --> Outcome[Win / Lose / Draw]
  Outcome --> Learn[Update beliefs and stats]
  Learn --> Round
```

### Round sequence

1. **Setup** — See [Setup](#setup) below.
2. **Round start** — `chooseStrategicMove(state, rng)` picks **your move**; UI shows the large hand emoji + “Play this: …” (hidden together when privacy toggle is off).
3. **Player input** — Tap opponent move; buttons **lock** immediately (no double-tap).
4. **Outcome** — Score, streak, `recordRound`, stats, optional named-opponent save.
5. **Micropause** — **650ms** with colored WIN / LOSE / DRAW text, then next round.
6. **Tournament end** — **First to 5** only: ends at **5 wins or 5 losses**; dialog offers **New tournament** (reset in-match score, stay on game) or **Back to setup**.

**Match reset** (app bar): clears score and rebuilds strategy state; re-applies seed rounds/beliefs for saved opponents.

### Privacy (shoulder-surfing)

App bar **visibility** icon hides the recommended move from shoulder-surfers: the center shows **❓** instead of ✊/✋/✌️ and the **“Play this: …”** label is omitted so rock/paper/scissors cannot be read at a glance. Reading and hints stay visible for you. Toggle works during the micropause; state is per match (not persisted).

---

## Scoring

| Result | Wins | Losses | Win streak |
|--------|------|--------|------------|
| Win | +1 | — | +1 |
| Lose | — | +1 | reset to 0 |
| Draw | — | — | unchanged |

Draws are visible but **do not** change win/loss counters.

**First to 5:** ends when **wins ≥ 5** (you win the tournament) or **losses ≥ 5** (opponent wins). Lifetime tournament totals for named opponents are persisted once per completed run.

---

## Modes

| Mode | App bar title | Behavior |
|------|---------------|----------|
| **Endless** | Endless | No match end |
| **First to 5** | First to 5 | Score shows `Wins: N/5`; ends at 5 wins or 5 losses |

Mode is picked in a dialog during setup. Last choice restored via `RpsSettingsV2` ([development](../development.md#storage-keys-shared_preferences)).

---

## Setup

**Shipped flow:** native splash (brief) → full-screen splash (~2.2s) → **`SetupFlowPage`** → **`GamePage`**.

### `SetupFlowPage` — opponent-first

- Lists **saved opponents** (recent names, up to 12) with `Games: W–L–D · Matches: you–them · Last read: Archetype` and delete.
- **New opponent** — name dialog; if name already exists, loads saved profile (locked gender, seeds).
- **Anonymous** — gender + mode dialogs only; no named profile.

Dialogs: opponent gender (new/anonymous), mode (Endless / First to 5).

### `SetupPage` — archetype-first (alternate)

Single screen: optional name + recent chips (8), gender/mode toggles, four **archetype cards**. Each card shows subtitle + **`Record: W–L`** for the selected gender (`RpsLocalStats`). Tapping a card starts with that archetype as **`archetypeGuess`** (prior tilt, not a lock). Not used by `main.dart` today; see [development](../development.md#architecture).

### What `GamePage` receives

`gender`, `mode`, `opponentName` (empty if anonymous), optional `archetypeGuess`, `seedRounds`, `seedBeliefs`.

---

## Opponent model

### Gender

Fixed per session. Saved opponents: gender **locked** from profile. Drives baseline rock bias and which four styles are in the belief vector.

### Archetypes

| Archetype | Subtitle |
|-----------|----------|
| **Aggressive** | Presses rock and repeats after wins |
| **Copycat** | Likes to mirror what worked |
| **Chaotic** | Hard to read — more random |
| **Analyst** | Adjusts based on your streak |

The engine **infers** archetype during play over the four `gender:archetype` candidates. Setup/saved data only sets a **weak prior** (×1.75 on guessed archetype). The **Reading** line shows `gender, Archetype (NN%)`. Archetype change → SnackBar (~1.4s).

**Stats attribution:** each round updates `RpsLocalStats` for the **inferred** style at round end (analyst fallback if missing). Named opponents also store `lastKnownStyle`, up to **20** recent rounds, and full `styleBeliefs`.

### Hints

Shown when **`losses >= 2`** OR **`winStreak == 0`**. Generated from `strategyHint` — explains expected opponent behavior, **not** their actual next move.

Examples:

- “Openings often start with rock — we counter that.”
- “They may mirror what worked — we counter the mirror.”
- “If they repeat, this counters it.” (via tactical play, not always literal hint text)
- “They may avoid the losing move — we counter the adjustment.”

Future: optional Hint button, show top-2 archetypes, mixture inspector, session histogram ([ideas](ideas.md)).

---

## Persistence

| Layer | File | Notes |
|-------|------|--------|
| Per-style stats | `local_stats.dart` | Key `wtc:rps:opponentStats:v1` |
| Named opponents | `named_opponents.dart` | Lifetime round W–L–D, tournament W–L (both sides), recent list |
| Settings | `settings.dart` | v1 legacy + v2 flow state |

Full key list: [development](../development.md#storage-keys-shared_preferences).

**API highlights:**

- `RpsLocalStats.getOpponentStats(style)` / `recordRoundForOpponent(...)`
- `RpsNamedOpponents.getNamedOpponent(name)` / `recordRoundForNamedOpponent(...)` / `recordMatchResult(...)` / `deleteOpponent(name)`

---

## Code layout

| Area | File | Responsibility |
|------|------|----------------|
| Rules | `lib/rps/rps.dart` | Choices, outcomes, beats graph |
| Profiles | `lib/rps/profiles.dart` | Modes, genders, archetypes, labels |
| Strategy | `lib/rps/strategy.dart` | Prediction, move choice, learning |
| Local stats | `lib/rps/local_stats.dart` | Per-style W/L |
| Named opponents | `lib/rps/named_opponents.dart` | Profiles + continuity |
| Settings | `lib/rps/settings.dart` | Restore setup preferences |
| Splash | `flutter_native_splash`, `lib/ui/splash_page.dart` | Branding |
| Setup flow | `lib/ui/setup_flow_page.dart` | Primary setup |
| Setup (alt) | `lib/ui/setup_page.dart` | Archetype cards + records |
| Game | `lib/ui/game_page.dart` | Round loop, UI |

Algorithm details: [prediction](../algorithm/prediction.md). Tests: [development](../development.md).
