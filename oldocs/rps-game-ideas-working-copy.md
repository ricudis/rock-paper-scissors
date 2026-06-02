# RPS Game Ideas (Working Copy)

This is a **refinable copy** of the RPS ideas plan. The original plan file remains unchanged.

---

## What you have today

The game is **not classic RPS**. The flow in [`RpsScene.ts`](src/phaser/RpsScene.ts) is:

```mermaid
flowchart LR
  Setup[Gender setup] --> Round[AI picks YOUR move]
  Round --> Guess[You tap opponent Rock/Paper/Scissors]
  Guess --> Score[Win/Loss tally]
  Score --> Round
```

- [`rpsStrategy.ts`](src/game/rpsStrategy.ts) drives smart auto-picks from gender + round history.
- No win condition, streaks, or match length — play continues forever.
- Setup only varies **male vs female** opponent priors.

That “guess the opponent” hook is the strongest differentiator. Best ideas lean into **reading people / patterns**, not replacing it with vanilla simultaneous RPS.

---

## Refined scope (next iteration)

Keep the current **endless strategy mode** and add **First to 5** alongside it. Add opponent **archetypes**, **hints**, **local history vs named opponents**, and a small **round-result micropause**.

Everything else below can stay as “later ideas”, but the items in this section are the focus.

### Design constraint (important)

The app’s purpose is to **help the player win**. Predictions are first-class: we should **surface** them, **use** them for decision-making, and improve them by inferring opponent style over time.

---

## Core loop & modes

### Mode A — Strategy (endless)

Keep current behavior: no match end, just wins/losses tally and continuous rounds.

### Mode B — First to 5

- Same loop and UI, but the match ends when **wins reach 5** (optionally show a small “Match won” screen with summary + “Play again”).
- Losses can either be tracked for the match summary or ignored for win condition (still displayed).

Notes:
- This should be selectable in setup (same place you choose opponent).
- Persist the mode choice between sessions (optional).

---

## Opponent archetypes

Keep **gender** as a first-class dimension and add **archetypes**. The player should be able to:

- Provide an initial guess (gender + archetype), **and/or**
- Let the system infer “who this opponent is” from play and adapt.

Example archetypes (first pass):

- **Aggressive** — favors rock, repeats after wins
- **Copycat** — mirrors your last reported move
- **Chaotic** — flat random, hard to read
- **Analyst** — strong reaction to your loss/win streaks

Each entry has:
- **Name**
- **Subtitle** (1 line)
- **Behavior knobs** in [`rpsStrategy.ts`](src/game/rpsStrategy.ts) (baseline weights + a couple simple pattern rules)

### Style inference (make predictions adaptive)

Instead of locking the strategy to a single opponent profile, maintain a **belief distribution** over opponent archetypes and update it each round.

Conceptually:

- Opponent gender is chosen/locked at setup.
- Styles \(S\) = (fixed gender × archetype) — i.e. **only the four archetypes** are inferred.
- Keep posterior \(P(S)\).
- For each style, compute predicted opponent move distribution \(P(o_t \mid S, history)\).
- After the user selects the opponent’s move \(o_t\), update:

\[
P(S \mid o_t) \propto P(o_t \mid S, history) \cdot P(S)
\]

Then choose your next move by maximizing **expected win probability** under the mixture prediction:

\[
P(o_t) = \sum_S P(o_t \mid S, history) \cdot P(S)
\]

This keeps “predictions” explicit and makes the algorithm adapt as it learns which archetype best matches the opponent.

UI hooks:
- Show the top-1 (or top-2) inferred archetypes with confidence (“Likely: Copycat (62%)”).
- Let the player override/lock archetype if they know their opponent.

Implementation outline (later):
- Extend `RpsStrategyState` to store `styleBeliefs` and per-style sub-states.
- Factor prediction into `predictOpponentMoveForStyle(style, state)`.
- Add `updateStyleBeliefs(observedOpponentChoice)`.
---

## Hints (teachable moments)

Add a lightweight hint line that explains *why the AI chose your move* or *what it expects from the opponent*—without giving away the opponent’s actual move.

Triggers:
- After N consecutive losses (e.g. 2–3)
- Optional “Hint” button / tap affordance

Examples (generated from the same signals already used in the strategy):
- “They might repeat after a win.”
- “If they repeat, this counters it.”
- “Openings often start with rock.”

---

## Local history vs named opponents

Track record per archetype in `localStorage`:
- Wins / losses
- Best win streak
- Rounds played
- (Optional) Accuracy over last N rounds

Expose it in setup as a small sublabel like: “Record: 12–8”.

Also consider tracking:
- “Last inferred style” and confidence (so re-matches start smarter)
- Per-style calibration: how often the model’s top prediction matched the observed move

---

## Presentation polish

### Round-result micropause

Rounds are instant today (selection immediately starts the next round). Add a short pause (e.g. 250–400ms) after a guess to:
- Show win/lose/draw feedback clearly
- Optionally animate the large emoji or flash the background
- Then advance to the next round

---

---

## Later ideas (parking lot)

### Round timeline

Show last 5–8 rounds: your move, opponent move, outcome.

### Draws matter

Make draws feel consequential with copy + streak logic.

### Difficulty ramp

As wins increase, shift opponent to be harder; ease up after loss streaks.

### Opening book variety

Keep your opening randomization, but add “named openings” for flavor.

### Pass-and-play hot seat

Two humans on one phone, secret choice + handoff + guess.

---

## Meta

### Achievements

Streaks, archetype completion, accuracy challenges.

### Daily challenge

Fixed seed per day; compare streaks locally.

### Unlockables

Cosmetic unlocks: button colors, badges, etc.

---

## Wilder extensions

### Rock Paper Scissors Lizard Spock

5-choice rules + strategy weights.

### Tournament bracket

Beat multiple archetypes in sequence.

### Motion / gesture input

Optional shake/tilt to “lock in” a guess on Android.

---

## Suggested implementation order (within refined scope)

1. **First to 5** (keep endless mode unchanged)
2. **Micropause** on round result (improves readability immediately)
3. **Named opponents + local history** (creates replay hooks)
4. **Hints** (helps new players learn patterns)
