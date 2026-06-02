# Game design ideas

The core hook is **reading people / patterns**: the app is your strategist; you report what the opponent played. Ideas below extend that meta-game—not vanilla simultaneous RPS.

**Design constraint:** help the player win. Surface predictions, use them for decision-making, and improve inference over time ([overview](overview.md), [algorithm](../algorithm/prediction.md)).

---

## Implemented

- Reverse-RPS loop (engine picks your move; you guess opponent)
- Gender priors + **live archetype inference** (Aggressive, Copycat, Chaotic, Analyst)
- **Endless** and **First to 5**; tournament ends at 5 wins or 5 losses; **New tournament** / **Back to setup** dialog
- Reading line + SnackBar on read change; **conditional hints** (`losses ≥ 2` or `winStreak == 0`)
- Micropause with WIN/LOSE/DRAW feedback (~650ms); locked buttons during pause
- **Hide move (❓)** for shoulder-surfing — app bar visibility hides hand emoji and “Play this” label
- Per-style stats (`Record: W–L` on archetype setup cards)
- **Named opponents** with lifetime **Games W–L–D**, **Matches you–them**, last read, seeded rounds (≤20) and beliefs
- Bayesian beliefs + adaptive prior mix + **CR blend** in predictions
- Saved-opponent delete; recent-name chips

---

## Match modes (future)

| Mode | Goal | Fit |
|------|------|-----|
| **Best of 7** | First to 4 wins | Duel-shaped session |
| **Survival** | 3 losses and out | Short high-stakes runs |
| **Streak challenge** | Beat personal best win streak | Replay hook |

Mostly `GamePage` state + end overlay; strategy unchanged.

---

## Inference and teaching UI

### Top-2 Reading

Show primary and runner-up archetype with confidence (e.g. “Copycat 62% · Analyst 21%”).

### Optional Hint control

Keep current auto-hints; add tap-to-show or “?” so players request teachable moments after any streak of losses.

### Archetype lock

Player override when they know the opponent; today only a soft prior via saved `lastKnownStyle`.

### Calibration display

“Model was right N/last 10 rounds” for the current opponent.

### Mixture inspector (teaching)

Optional expandable panel for the current round: predicted rock / paper / scissors %, top-2 archetypes with confidence, and how much the CR blend contributes. Surfaces `predictOpponentMoveMixture` without changing move choice — for players who want to learn the model, not a cheat sheet for the next tap.

### Session move histogram

In-match bar or strip of **reported** opponent moves (this session only). Quick visual for rock-heavy runs or shifts mid-match; complements Reading text and a future round timeline.

---

## Gameplay depth

### Training lab

Setup path that **locks a single simulated archetype** (Aggressive, Copycat, etc.) so players drill one style. Does not write to named-opponent beliefs or pollute saved profiles — distinct from soft `archetypeGuess` prior and from player “archetype lock” on a real person.

### Confidence / speed bonus

Faster correct reporting → streak multiplier; wrong guess breaks it.

### Round timeline

Last 5–8 rounds: your move, opponent move, outcome.

### Draws matter more

Neutral-round streak rules; copy like “They matched you — unpredictable.” Strategy already ×0.7 dampening after draws.

### Difficulty ramp

Slightly harder weights after long win streaks in endless; ease after losses.

### Opening book variety

Stochastic openings stay; add labels (“Opening: cautious”) without changing math.

---

## Presentation and juice

### Countdown reveal

Brief pause before showing auto-picked move.

### Opponent feedback

Shake/bounce on win vs loss when reporting opponent move.

### Micropause polish

Background flash or emoji pulse during outcome (delay already exists).

### Sound

Button tick, win/lose/draw tones.

---

## Social and setup

### Pass-and-play hot seat

Hidden move → handoff → guess; no network.

### “Describe your friend” wizard

Quiz → archetype priors (“overthink?” → Analyst, etc.).

### Opponent notes

Free-text note on saved opponents (e.g. “tilts to rock when losing”), shown on the setup list card and editable from profile. Persisted with `named_opponents` JSON — human memory on top of model beliefs.

### Quick rematch

From match-end dialog or app bar: restart **same** opponent, gender, and mode without returning to the setup list. Distinct from **New tournament** (score reset, stay in match) and **Back to setup** (full navigation).

### Match recap share

After First to 5 or on demand: copy/share a short text recap — score, final Reading, last N rounds, tournament you–them vs named opponent. Uses local state only; no backend.

---

## Meta / collection

### Stats dashboard

Single screen aggregating existing prefs: lifetime round W–L–D, best streaks, per-archetype `Record` from `RpsLocalStats`, named-opponent leaderboard (games + matches). Read-only over current storage keys; no new analytics pipeline.

### Backup & restore

Export/import one JSON file (or clipboard) for opponent stats, named profiles, and settings — device migration and peace of mind before uninstall.

### Achievements

Win 10 in a row; beat all four archetypes; 50% read accuracy over 20 rounds; flawless best-of-7.

### Daily challenge

Fixed seed per day; local streak compare.

### Unlockables

Button themes, badges.

---

## Larger extensions

### Classic RPS mode

You pick; opponent simulated—inverted UX, same engine.

### Rock Paper Scissors Lizard Spock

Five choices; extend `beats` and weights.

### Tournament bracket

Sequential archetype matches.

### Motion / gesture input

Shake/tilt to confirm guess.

---

## Suggested priority

1. **Round timeline + optional hint control** — teaches patterns cheaply.
2. **Survival / Best of 7** — session closure without algorithm changes.
3. **Sound + reveal beat** — feel pass on existing loop.

**Also approved (Jun 2026)** — good next docs/implementation batch:

4. **Quick rematch + match recap share** — low friction replay and bragging; UI + string formatting only.
5. **Mixture inspector + session histogram** — teaching UI; reuses prediction output and round history.
6. **Stats dashboard + backup & restore** — trust and continuity; reads/writes existing prefs.
7. **Training lab + opponent notes** — learning loop and human context on saved names.

Tracked todos: [plans.md](../plans.md) (`pick-direction` and completed milestones).

---

## Out of scope (for now)

- Online multiplayer
- Store leaderboards without a backend
- **Mis-tap undo** — rejected Jun 2026 (stats/belief integrity vs. honesty tradeoff)
- **Blitz timer** — rejected Jun 2026 (pressure without clear tie to core reading hook)
