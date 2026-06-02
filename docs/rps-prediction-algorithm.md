# RPS prediction algorithm

## Summary

The game is **reverse rock–paper–scissors**: the app chooses **your** move; you tap what the **opponent** played. The engine maintains a **probability distribution over hidden archetypes** (Aggressive/Copycat/Chaotic/Analyst) **within the opponent gender chosen at setup** (or locked by a saved named opponent). It predicts the opponent’s next move **separately for each archetype**, then **mixes** those predictions by current beliefs. A second **conditional-response (CR)** predictor (inspired by Wang–Xu–Zhou 2014) models stay vs. clockwise/counter-clockwise shifts from the opponent’s last move, and is **blended into** the archetype mixture when choosing your move.

Each round after you report the opponent’s move:

1. **Beliefs update** — multiply each style’s weight (the four archetypes at the fixed session gender) by how likely that style would have produced the observed move (Bayesian-style likelihood), with a floor so no style dies out, then blend slightly back toward the setup prior so the model can recover if behavior shifts. Learning uses **style-only** predictions (CR is not in the likelihood).
2. **Your next move** — mostly **rule-based counters** on recent history (repeat-twice, last win/lose), with round one using a **blended probabilistic** opening from the **CR-augmented** mixture prediction.

Archetype is **inferred during play**, not chosen at setup (except as a weak prior from saved opponent data). **Gender is fixed for the session** (setup/saved opponent) so the in-game “Reading” never flips gender mid-match. Implementation lives in `flutter_rps/lib/rps/strategy.dart` (ported from `src/game/rpsStrategy.ts`; Flutter adds **adaptive prior mixing** and the **CR blend**).

---

## 1. Game loop and state

### What is being predicted

The algorithm estimates **P(opponent’s next move | history, hidden style)** and uses that to pick **your** next move. Outcomes are defined from your move vs. opponent’s move (`getOutcome` in `rps.dart`).

### `RpsStrategyState`

| Field | Role |
|--------|------|
| `gender` | Setup gender (authoritative for the whole session; saved opponents may lock gender) |
| `archetypeGuess` | Optional prior tilt from last saved read (`null` = uniform over archetypes within gender bias) |
| `roundHistory` | List of `RoundRecord`: your move, opponent move, outcome |
| `styleBeliefs` | Map `"{gender}:{archetype}"` → probability, **sums to 1** |

### Hidden styles (`profiles.dart`)

- **Gender** is fixed per session: `male` or `female` (chosen at setup / locked by saved opponent).
- **Archetypes:** `aggressive`, `copycat`, `chaotic`, `analyst`
- The strategy tracks **4 candidate styles** per session: the four archetypes at the chosen gender (keys are still `"{gender}:{archetype}"`).

Each archetype encodes different **conditional habits** (rock bias, mirroring, randomness, post-win/loss adjustment). The learner decides which combination best explains observed opponent moves.

---

## 2. Prior beliefs (`createStrategyState`)

On session start (and match reset), beliefs initialize over the **four archetypes for the session gender**, with a **soft preference** for setup hints, then normalize:

- Same **archetype** as `archetypeGuess` (if provided): weight × **1.75**
- All four candidate styles get positive mass; nothing starts at 0.

Saved opponents can pass `archetypeGuess` and **seed** `roundHistory` from `recentRounds` so inference continues across sessions.

---

## 3. Per-style opponent prediction (`_predictOpponentMoveForStyle`)

For a fixed `OpponentStyle`, the model builds a **distribution over rock/paper/scissors**, starting from **baseline weights**, then applying multiplicative factors and renormalizing after each step.

### 3.1 Baseline (`_baselineWeights`)

Default: rock **0.37**, paper **0.33**, scissors **0.30**.

| Condition | Effect |
|-----------|--------|
| `male` | +0.08 rock, −0.04 paper, −0.04 scissors |
| `aggressive` | Same rock bias as male |
| `chaotic` | Reset to ~**uniform** (0.34 / 0.33 / 0.33) |

### 3.2 First round of history (opener)

If `roundHistory` is empty for this prediction context:

- **Aggressive:** rock × **1.22**
- **Chaotic:** rock × **1.0** (no extra opener)
- **Others:** rock × **1.15**

### 3.3 Copycat

If archetype is **copycat**: multiply weight for **`ourLast`** (your previous move) by **1.35** — models mirroring what you played.

### 3.4 Repeat penalty (opponent played same move twice)

If last two opponent moves are equal:

| Archetype | Penalty on repeating same move | Boost on other two moves |
|-----------|-------------------------------|---------------------------|
| aggressive | × **0.22** | × **1.4** each |
| chaotic | × **0.55** | × **1.4** each |
| analyst | × **0.15** | × **1.55** each |
| default | × **0.15** | × **1.4** each |

Boost applies to `beats(opponentLast)` and `losesTo(opponentLast)` — expects a switch away from the repeated move.

### 3.5 Last outcome (from **your** perspective)

Uses the most recent round’s `outcome` (win / lose / draw for **you**):

**After you won (`Outcome.win`):**

- Opponent likely avoids what lost them: **`opponentLast` × 0.18** (analyst) or **× 0.25** (others)
- Opponent may press what worked for them: **`ourLast` × 1.85** (aggressive) or **× 1.6** (others)

**After you lost (`Outcome.lose`):**

- Opponent may chase: **`opponentLast` × 2.45** (aggressive), **× 1.4** (chaotic), **× 2.2** (default)

**Draw:**

- Dampen both **`opponentLast`** and **`ourLast`** by **× 0.7**

All adjustments go through `_multiplyWeights` (multiply factors, renormalize).

---

## 4. Conditional-response model (`_predictOpponentMoveCR`)

A **paper-inspired** layer (Wang, Xu, Zhou 2014, [arXiv:1404.5199](https://arxiv.org/abs/1404.5199)) predicts the opponent’s next move from only the **last round**: their last gesture and the recorded **outcome** (win / lose / draw from **your** perspective, same as `RoundRecord.outcome`).

### 4.1 Shift directions

Moves are placed on a cycle. From the opponent’s last choice `base`:

| Shift | rock | paper | scissors |
|-------|------|-------|----------|
| **Clockwise** (`_shiftClockwise`) | scissors | rock | paper |
| **Counter-clockwise** (`_shiftCounterClockwise`) | paper | scissors | rock |

So clockwise is rock → scissors → paper → rock; counter-clockwise is the reverse.

### 4.2 Outcome-conditioned masses

The model assigns probability to three **responses** relative to `base`: **stay**, **clockwise**, **counter-clockwise**. Those map to the three concrete choices above, then the vector is normalized.

| Last `outcome` (yours) | Stay | Clockwise | Counter-clockwise |
|------------------------|------|-----------|-------------------|
| `Outcome.win` | **0.68** | 0.16 | 0.16 |
| `Outcome.draw` | **0.45** | 0.275 | 0.275 |
| `Outcome.lose` | **0.18** | **0.56** | 0.26 |

**Intuition:** after you win, the opponent often **repeats** the same gesture; after you lose, they more often **shift clockwise** (e.g. rock → scissors); ties sit between the two.

### 4.3 No history

If `roundHistory` is empty, CR returns the **uniform** distribution (⅓ each) — same as having no last outcome to condition on.

### 4.4 Where CR is used

- **Included** in `predictOpponentMoveMixture` (move selection and opening sampling).
- **Excluded** from `recordRound` likelihood — style beliefs still update only via `_predictOpponentMoveForStyle`.

Unit tests: `flutter_rps/test/strategy_cr_test.dart` (shift mappings, CR mass ordering, blended mixture normalization). Test helpers `crShiftClockwise`, `crShiftCounterClockwise`, and `crPredictOpponentMove` expose the private CR implementation for tests only.

---

## 5. Mixture prediction (`predictOpponentMoveMixture`)

### 5.1 Style mixture

First, build the **archetype mixture** (within the fixed session gender; same as before CR):

\[
P_{\text{style}}(\text{move}) = \sum_{\text{style } S} P(\text{move} \mid S, \text{history}) \cdot P(S)
\]

where \(P(S)\) is `styleBeliefs[S]`. Implementation: for each style with positive belief, compute `_predictOpponentMoveForStyle`, weight by belief, sum per choice, normalize → `existingNorm`.

### 5.2 CR blend

Then blend with the CR predictor:

\[
P(\text{move}) = (1 - \alpha)\, P_{\text{style}}(\text{move}) + \alpha\, P_{\text{CR}}(\text{move})
\]

with **`_crBlend = 0.2`** (\(\alpha = 20\%\)). Renormalize after the convex combination.

This is the **explicit prediction** used for opening play and as fallback when tactical rules do not fire. After you **lose**, CR’s clockwise bias nudges the mixture toward cycle/shift behavior (e.g. more mass on scissors when they last played rock) without replacing the archetype model.

---

## 6. Choosing your move (`chooseStrategicMove`)

### Round 1 (empty `roundHistory`)

1. `prediction = predictOpponentMoveMixture(state)`
2. **Strategic weights:** for each opponent move \(o\), add `prediction[o]` to **`beats(o)`** (counter-move distribution)
3. **Blend** strategic weights with uniform: **70%** strategic, **30%** uniform (`blend = 0.7`)
4. Sample one move with **`_weightedChoice`** (stochastic — avoids a fixed opening)

### Later rounds (priority order)

Tactical rules run **before** mixture argmax; first match wins:

| Condition | Your move |
|-----------|-----------|
| Opponent repeated same move **twice** | `losesTo(lastOpponentMove)` — counter expected switch |
| You **won** last round | `beats(yourLastMove)` — anticipate their adjustment |
| You **lost** last round | `beats(opponentLastMove)` — counter their press |
| Otherwise | `beats(argmax(prediction))` — counter most likely opponent move under mixture |

Note: `prediction` is still computed every round but only drives the default branch and round 1.

---

## 7. Learning from observed moves (`recordRound`)

After you tap the opponent’s move, beliefs update **before** appending the new round to history used for the *next* prediction (likelihood uses **pre-update** `roundHistory`).

### Likelihood update

For each style key \(k\) with prior \(P(S)\):

\[
P'(S) \propto P(S) \cdot \max(0.03,\; P(o_{\text{obs}} \mid S, \text{history}))
\]

- \(o_{\text{obs}}\) = observed opponent choice
- Likelihood = that style’s predicted probability for that move (`_predictOpponentMoveForStyle`)
- **Floor 0.03** keeps every style alive (see `rps_logic_test.dart`)

Then normalize to sum to 1.

### Adaptive prior mix (Flutter only)

\[
P_{\text{final}}(S) = (1 - \varepsilon)\, P'(S) + \varepsilon\, P_{\text{prior}}(S)
\]

with **`_adaptivePriorMix = 0.035`** (\(\varepsilon = 3.5\%\)). \(P_{\text{prior}}\) is recomputed from `gender` + `archetypeGuess` like at session start.

**Why:** prevents beliefs from collapsing to ~100% on one style when the real opponent changes habit mid-session (`strategy_adaptive_test.dart` checks confidence stays below 0.97 after a long shift).

History append: `roundHistory` gains the new `RoundRecord` in the returned state.

---

## 8. Inference surfaced in the UI

### `topInferredStyle`

Returns the style with maximum `styleBeliefs` value and its **confidence** (that probability).

`GamePage` compares archetype before/after `recordRound`; on change, shows a SnackBar (“Updated read: Copycat (62%)”). Named opponents persist the inferred style and recent rounds for the next session.

### `strategyHint`

Short human-readable hint from top archetype + last outcome (e.g. copycat mirror, aggressive rock press). Shown in-game as guidance, not used for move selection.

---

## 9. Constants reference

| Constant | Value | Meaning |
|----------|-------|---------|
| Baseline rock/paper/scissors | 0.37 / 0.33 / 0.30 | Default opponent mix |
| Prior archetype boost | 1.75 | Matches saved guess |
| Likelihood floor | 0.03 | Minimum per-style likelihood |
| Adaptive prior mix \(\varepsilon\) | 0.035 | Belief recovery toward prior |
| Opening strategic blend | 0.7 | 70% counter-mixture / 30% uniform |
| CR after win (stay / CW / CCW) | 0.68 / 0.16 / 0.16 | `_crAfterWin` |
| CR after tie (stay / CW / CCW) | 0.45 / 0.275 / 0.275 | `_crAfterTie` |
| CR after lose (stay / CW / CCW) | 0.18 / 0.56 / 0.26 | `_crAfterLose` |
| CR blend \(\alpha\) | 0.2 | 80% style mixture + 20% CR in `predictOpponentMoveMixture` |

---

## 10. Data flow (one round)

```mermaid
sequenceDiagram
  participant UI as GamePage
  participant Choose as chooseStrategicMove
  participant Mix as predictOpponentMoveMixture
  participant CR as _predictOpponentMoveCR
  participant Learn as recordRound

  UI->>Choose: Start round (state, rng)
  Choose->>Mix: Style mixture + CR blend
  Mix->>CR: Last-round stay/shift distribution
  Choose-->>UI: myChoice (display "Play this")
  UI->>Learn: User taps opponent move
  Learn->>Learn: Style-only Bayesian update + prior mix
  Learn-->>UI: Updated state + topInferredStyle
  UI->>Choose: Next round
```

---

## 11. Related code and docs

| File | Purpose |
|------|---------|
| `flutter_rps/lib/rps/strategy.dart` | Full algorithm (styles + CR + blend) |
| `flutter_rps/test/strategy_cr_test.dart` | CR shift mapping and blend tests |
| `flutter_rps/test/strategy_adaptive_test.dart` | Adaptive prior-mix recovery |
| `flutter_rps/lib/rps/profiles.dart` | Styles and labels |
| `flutter_rps/lib/rps/rps.dart` | `beats`, `losesTo`, outcomes |
| `flutter_rps/lib/ui/game_page.dart` | Round loop, inference SnackBar |
| `src/game/rpsStrategy.ts` | Original TypeScript (no adaptive mix, no CR) |
| `docs/rps-porting-guide.md` | Porting notes |
| `docs/rps-game-ideas-working-copy.md` | Design notes on belief mixtures |
