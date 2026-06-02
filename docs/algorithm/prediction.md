# Prediction algorithm

## Summary

**Reverse RPS:** the app chooses **your** move; you report the **opponent’s**. The engine keeps **P(archetype | history)** over four hidden personalities at the session gender, predicts **P(opponent move | archetype, history)** per style, mixes by beliefs, blends in a **conditional-response (CR)** cycle model (Wang–Xu–Zhou 2014), then picks counters via tactical rules or sampled openings.

After each reported opponent move:

1. **Learn** — multiply beliefs by style-only likelihood (floor 0.03), normalize, mix ε=3.5% back to prior. CR excluded from learning.
2. **Act** — next round: tactical branches if they match; else counter mixture argmax; round 1 uses 70/30 strategic/uniform sample.

Implementation: `lib/rps/strategy.dart`. API reference: [development](../development.md#strategy-module-surface-librpsstrategydart).

---

## Engine goals

- **Maximize expected wins** under the current mixture: build opponent distribution, map mass onto winning counters (`beats`), sample or argmax.
- **Adapt** which archetype best explains the human opponent without locking gender mid-session.
- **Stay recoverable** if habits change (likelihood floor + adaptive prior mix).

Population heuristics from [Rempton Games](https://remptongames.com/2024/08/24/how-to-win-rock-paper-scissors-and-why-it-matters-more-than-you-think/) inform baselines and tactical branches:

| Situation | Opponent tendency | Our tactical response |
|-----------|-------------------|------------------------|
| Opening | Rock-heavy (~37%+); more rock if male | Blended counter-sample (not fixed paper) |
| We won last | Drop losing sign; may play what beat them | `beats(yourLastMove)` |
| We lost last | Repeat winning sign | `beats(opponentLastMove)` |
| Opponent repeated 2× | Likely switch | `losesTo(lastOpponentMove)` |
| Else | Skewed population mix | `beats(argmax(mixture))` |

There is no separate “experienced opponent” mode: a scissors-leaning opening can still emerge from history when signals conflict.

---

## 1. State

### `RpsStrategyState`

| Field | Role |
|--------|------|
| `gender` | Session gender (saved opponents lock it) |
| `archetypeGuess` | Prior tilt for matching archetype (×1.75 at init) |
| `roundHistory` | `RoundRecord` list |
| `styleBeliefs` | `gender:archetype` → probability, sum 1, **session gender only** |

`normalizeSeedBeliefsForGender(gender, raw)` — reload saved beliefs: drop other genders, clamp invalid values, epsilon per archetype, renormalize. Used when resuming named opponents.

### Candidates

`_candidateStyles(gender)` → four archetypes. `topInferredStyle` ignores keys outside session gender so Reading never flips gender.

---

## 2. Priors (`createStrategyState`)

Uniform positive mass over four archetypes; matching `archetypeGuess` × **1.75**; normalize. Named opponents may pass `seedRounds` / `seedBeliefs` into `GamePage` before play continues.

---

## 3. Per-style prediction (`_predictOpponentMoveForStyle`)

Pipeline: `_baselineWeights(style)` → conditional multipliers → `_multiplyWeights` (renormalize).

### 3.1 Baseline

Rock **0.37**, paper **0.33**, scissors **0.30**; male and aggressive +0.08 rock; chaotic → ~uniform.

### 3.2 Opener (no history in state yet)

| Archetype | Rock × |
|-----------|--------|
| aggressive | 1.22 |
| chaotic | 1.0 |
| others | 1.15 |

### 3.3 Copycat

**`ourLast` × 1.35** — models mirroring your previous move.

### 3.4 Opponent repeated last move twice

| Archetype | Repeat | Alternatives |
|-----------|--------|--------------|
| aggressive | ×0.22 | ×1.4 on `beats`/`losesTo` of repeat |
| chaotic | ×0.55 | ×1.4 |
| analyst | ×0.15 | ×1.55 |
| default | ×0.15 | ×1.4 |

### 3.5 Last outcome (your win/lose/draw)

**Win:** `opponentLast` down (0.18 analyst / 0.25 else); `ourLast` up (1.85 aggressive / 1.6 else).

**Lose:** `opponentLast` up (2.45 / 1.4 chaotic / 2.2 default).

**Draw:** both `opponentLast` and `ourLast` × **0.7**.

**Weight rule priority** (when multiple apply): double-repeat → outcome → copycat → opener/baseline.

---

## 4. Conditional-response (`_predictOpponentMoveCR`)

[Wang, Xu, Zhou 2014](https://arxiv.org/abs/1404.5199): after each round, opponents tend **stay** (\(O_0\)), shift **clockwise** (\(O_+\)), or **counter-clockwise** (\(O_-\)) from their last gesture.

### Cycle

| From → | Clockwise | Counter-clockwise |
|--------|-----------|-------------------|
| rock | scissors | paper |
| scissors | paper | rock |
| paper | rock | scissors |

### Masses (your last outcome)

| Outcome | Stay | CW | CCW |
|---------|------|-----|-----|
| Win | 0.68 | 0.16 | 0.16 |
| Draw | 0.45 | 0.275 | 0.275 |
| Lose | 0.18 | **0.56** | 0.26 |

Empty history → uniform. Condition on `last.opponentChoice` + `last.outcome`.

### Usage

| In mixture / opening | In `recordRound` likelihood |
|----------------------|----------------------------|
| Yes | No |

`α = _crBlend = 0.2` (tuned in ~0.15–0.30 band). After you lose, clockwise mass nudges predictions toward cycle successors (e.g. more scissors when they led rock).

---

## 5. Mixture (`predictOpponentMoveMixture`)

\[
P_{\text{style}}(m) = \sum_S P(m \mid S, h) \cdot P(S)
\]

\[
P(m) = (1-\alpha) P_{\text{style}}(m) + \alpha P_{\text{CR}}(m)
\]

Renormalize. Computed **every** round; tactical rules may ignore it when they fire.

---

## 6. Move selection (`chooseStrategicMove(state, rng)`)

### Round 1

1. `prediction = predictOpponentMoveMixture(state)`
2. Strategic weight on `beats(o)` += `prediction[o]`
3. **70%** strategic + **30%** uniform
4. `_weightedChoice(..., rng)` — stochastic, not deterministic

### Later rounds (first match)

| # | Condition | Move |
|---|-----------|------|
| 1 | Opponent same move 2 rounds | `losesTo(lastOpp)` |
| 2 | You won last | `beats(yourLast)` |
| 3 | You lost last | `beats(oppLast)` |
| 4 | Else | `beats(argmax(prediction))` |

### Worked examples

**R1 (male):** ~45% rock in mixture → blended sample often favors **paper**, sometimes scissors.

**R2 — you won Paper vs Rock:** branch 2 → **Scissors** (`beats(paper)`).

**R3 — opp Scissors ×2:** branch 1 → **Scissors** (`losesTo(scissors)`); tie if they switch.

---

## 7. Learning (`recordRound`)

**Order:** likelihood uses **pre-append** history; then append `record` to `roundHistory`.

\[
P'(S) \propto P(S) \cdot \max(0.03, P(o_{\text{obs}} \mid S, h))
\]

\[
P_{\text{final}} = (1-\varepsilon) P' + \varepsilon P_{\text{prior}}, \quad \varepsilon = 0.035
\]

Stops ~100% confidence lock-in when behavior shifts (`strategy_adaptive_test.dart`).

---

## 8. UI API

### `topInferredStyle`

Best archetype at session gender + confidence. `GamePage` SnackBar on archetype change; named opponents persist style + rounds + beliefs.

### `strategyHint`

Archetype- and outcome-specific coaching string; **not** used for move choice. See [overview](../game/overview.md#hints).

---

## 9. Constants

| Constant | Value |
|----------|-------|
| Baseline R/P/S | 0.37 / 0.33 / 0.30 |
| Archetype prior boost | 1.75 |
| Likelihood floor | 0.03 |
| Adaptive ε | 0.035 |
| Opening blend | 0.7 strategic |
| CR win (stay/CW/CCW) | 0.68 / 0.16 / 0.16 |
| CR tie | 0.45 / 0.275 / 0.275 |
| CR lose | 0.18 / 0.56 / 0.26 |
| CR blend α | 0.2 |

---

## 10. Round data flow

```mermaid
sequenceDiagram
  participant UI as GamePage
  participant Choose as chooseStrategicMove
  participant Mix as predictOpponentMoveMixture
  participant CR as _predictOpponentMoveCR
  participant Learn as recordRound

  UI->>Choose: state, rng
  Choose->>Mix: style + CR
  Mix->>CR: stay/shift from last round
  Choose-->>UI: myChoice
  UI->>Learn: opponent tap
  Learn->>Learn: style likelihood + prior mix
  Learn-->>UI: beliefs, topInferredStyle
```

---

## 11. Validation

**Automated:** `test/strategy_cr_test.dart` — shifts, after-win stay dominant, after-lose CW > CCW, mixture normalized.

**Manual:** after a loss streak, “Play this” should occasionally reflect more cyclic counters (CR + lose branch) rather than only repeating counters to one static prediction.

---

## 12. Related code

| File | Role |
|------|------|
| `lib/rps/strategy.dart` | Algorithm |
| `lib/rps/rps.dart` | `beats`, `getOutcome` |
| `lib/rps/profiles.dart` | Archetypes |
| `lib/ui/game_page.dart` | Loop, hints, Reading |
| `test/rps_logic_test.dart` | Rules + beliefs |
| `test/strategy_cr_test.dart` | CR |
| `test/strategy_adaptive_test.dart` | Prior mix |
