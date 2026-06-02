---
name: RPS game ideas
overview: Brainstorm for expanding Rock Paper Scissors beyond the current infinite “strategy mode” loop, organized by effort and fit with the existing reverse-RPS mechanic (AI picks for you; you guess what the opponent played).
todos:
  - id: pick-direction
    content: "Pick priority direction: match modes, archetypes, pass-and-play, or polish"
    status: pending
  - id: scope-feature
    content: Scope first feature (e.g. First-to-5 + end screen) against RpsScene/RpsSetupScene
    status: pending
  - id: archetypes-optional
    content: Extend rpsStrategy with archetype baselines if chosen
    status: pending
isProject: false
---

# RPS Game Ideas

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

## High-impact gameplay ideas

### 1. Match modes (give sessions an end)
Add a pre-game or setup choice:

| Mode | Goal | Why it fits |
|------|------|-------------|
| **First to 5** | Reach 5 wins | Simple arcade session |
| **Best of 7** | Win 4 rounds | Feels like a “duel” |
| **Survival** | 3 strikes (losses) and you’re out | Tension without long matches |
| **Streak challenge** | Beat your best win streak | Replay hook |

Implementation: mostly [`RpsScene`](src/phaser/RpsScene.ts) state + end screen; strategy engine unchanged.

### 2. “Classic RPS” as a second mode
Optional mode where **you** pick your move and **opponent is simulated** (same strategy engine, inverted role). Same AI, two UX surfaces — good for players who expect normal RPS.

### 3. Opponent archetypes (extend setup beyond gender)
Replace or augment male/female with personalities that change [`baselineWeights`](src/game/rpsStrategy.ts):

- **Aggressive** — favors rock, repeats after wins
- **Copycat** — mirrors your last reported move
- **Chaotic** — flat random, hard to read
- **Analyst** — strong reaction to your loss/win streaks

Each gets a one-line subtitle on [`RpsSetupScene`](src/phaser/RpsSetupScene.ts) like today’s “More likely to lead with rock”.

### 4. Hints and teachable moments
After N wrong guesses or on request, show a **strategy hint** derived from existing prediction logic (without revealing the answer):

- “They often repeat after two of the same.”
- “After you win, they rarely play that again.”

Surfaces the “smart strategy” promise from the title menu without exposing `predictOpponentMove` directly.

### 5. Confidence / speed bonus
Optional scoring layer:

- Faster correct guess → small streak multiplier
- Wrong guess breaks multiplier

Adds skill expression beyond pattern reading.

---

## Social & “friends” angle (matches menu copy)

### 6. Pass-and-play hot seat
Two humans on one phone:

1. Player A secretly taps opponent’s move (or uses a hidden “I played X” step).
2. Handoff / screen cover.
3. Player B guesses.

No network needed; fits party use on Android.

### 7. “Describe your friend” setup wizard
Instead of male/female, short quiz:

- “Do they overthink?” → Analyst
- “Do they always go rock first?” → Aggressive
- “Do they copy what beat them?” → Copycat

Maps answers to archetype weights — playful and on-brand.

### 8. Local history vs named opponents
Save per-archetype stats in `localStorage`: wins, losses, best streak, rounds played. “Your record vs Aggressive: 12–8.”

---

## Strategy & depth (low UI cost)

### 9. Round timeline
Small scroll or dots showing last 5–8 rounds: your move, guessed opponent, outcome. Helps players **see** patterns the AI already uses.

### 10. Draws matter
Today draws are scored but don’t affect win/loss. Ideas:

- Draw = “neutral round” (no streak change)
- Draw = both players “reset” pattern (already partially in strategy after draw)
- Show draw-specific copy: “They matched you — unpredictable.”

### 11. Difficulty ramp
After X wins, opponent weights shift slightly toward counter-strategy (harder). After losses, slight easing. Keeps long sessions from feeling solved.

### 12. Opening book variety
You already randomized openings ([`chooseOpeningMove`](src/game/rpsStrategy.ts)). Extend with **named opens** shown in UI: “Opening: cautious”, “Opening: bold” — flavor only, same math.

---

## Presentation & juice

### 13. Countdown reveal beat
Brief “…” animation before showing your auto-picked hand — mimics real RPS tension even though move is precomputed.

### 14. Opponent avatar / hand
Mirror the wash game’s emoji fist: opponent hand appears when you guess (correct/incorrect shake or bounce).

### 15. Round result screen micro-pause
200–400ms freeze on win/lose with color flash before auto-advance — currently rounds feel instant ([`onOpponentSelected`](src/phaser/RpsScene.ts) calls `startRound()` immediately).

### 16. Sound (if you add audio later)
Distinct ticks for button push, win chime, loss buzz, draw tone. RPS is very button-driven — high ROI.

---

## Meta / collection hub

### 17. Achievements
Examples: “Win 10 in a row”, “Beat all archetypes”, “50% accuracy over 20 rounds”, “First flawless match (best of 7)”.

### 18. Daily challenge
Fixed seed / fixed opponent sequence for the day; compare streak locally. No server required.

### 19. Unlockables
Win milestones unlock title screen badges or alternate RPS button colors — reuse [`subtitleButton`](src/phaser/ui/subtitleButton.ts) styling patterns from [`TitleScene`](src/phaser/TitleScene.ts).

---

## Wilder extensions (higher effort)

### 20. Rock Paper Scissors Lizard Spock
Extend [`rps.ts`](src/game/rps.ts) beats graph + 5 buttons; strategy engine needs 5-way weights.

### 21. Tournament bracket
Single-player bracket of archetypes; win match → next opponent.

### 22. Motion / gesture input
On Android, shake or tilt to “lock in” guess (optional accessibility alternative to buttons).

---

## Recommended starting trio

If you want **maximum fun per effort**, start with:

1. **Match modes (First to 5 / Survival)** — gives closure; ~1 scene + end overlay.
2. **Opponent archetypes** — reuses strategy module; makes setup meaningful beyond gender.
3. **Round timeline + hint line** — teaches the meta-game without new mechanics.

These stay true to the current design: *the computer is your strategist; you are the mind-reader.*

---

## Out of scope for a first pass

- Online multiplayer (needs backend or WebRTC)
- Full classic RPS + reverse mode unless you explicitly want two games
- Play Store leaderboard integration

If you want to implement next, pick a direction (modes, archetypes, social pass-and-play, or polish) and we can scope a concrete build plan.
