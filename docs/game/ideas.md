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

---

## Gameplay depth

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

---

## Meta / collection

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

Tracked todos: [plans.md](../plans.md) (`pick-direction` and completed milestones).

---

## Out of scope (for now)

- Online multiplayer
- Store leaderboards without a backend
