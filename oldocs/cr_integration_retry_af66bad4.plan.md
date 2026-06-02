---
name: CR integration retry
overview: Implement the paper-inspired win/lose/tie conditional-response predictor and blend it into the existing opponent-move mixture, then add focused tests and validate with `flutter analyze`/`flutter test`.
todos: []
isProject: false
---

## Goal
- Incorporate Wang–Xu–Zhou (2014) conditional-response (CR) findings into the existing prediction algorithm in [`flutter_rps/lib/rps/strategy.dart`](flutter_rps/lib/rps/strategy.dart) without rewriting the current archetype model.

## Implementation steps
- **Insert CR helpers + constants + predictor** into `strategy.dart` (right after `_normalizeChoiceWeights`):
  - `Choice _shiftClockwise(Choice c)` and `Choice _shiftCounterClockwise(Choice c)` using the plan’s mappings.
  - A small CR parameter set keyed by last outcome (Win/Tie/Lose from our perspective): high stay after Win, clockwise-shift bias after Lose, intermediate after Tie.
  - `Map<Choice,double> _predictOpponentMoveCR(RpsStrategyState state)` returning uniform when no history, otherwise a distribution over {stay, clockwise, counter-clockwise} relative to `last.opponentChoice`.
  - **Tooling**: use a single `StrReplace` anchored on the exact `_normalizeChoiceWeights` block to inject the new section.

- **Blend CR into existing mixture** in `predictOpponentMoveMixture(state)`:
  - Rename the current mixture computation to `existing` (or compute it into a local variable).
  - Compute `cr = _predictOpponentMoveCR(state)`.
  - Combine via `finalPred[c] = (1-crBlend)*existing[c] + crBlend*cr[c]` and normalize.
  - Pick a constant `crBlend` in the planned range (start at 0.2).
  - **Tooling**: `StrReplace` on the `predictOpponentMoveMixture` function body (use a unique multi-line anchor).

## Tests
- Update/add tests (prefer new file `flutter_rps/test/strategy_cr_test.dart` to keep scope tight):
  - Shift mapping: clockwise/counter-clockwise transitions match the plan.
  - `_predictOpponentMoveCR` normalization and expected mass ordering:
    - after Win: `stay` is the largest term
    - after Lose: clockwise-shift term > counter-clockwise
  - Mixture remains normalized and non-degenerate.

## Validation
- Run `flutter analyze` and `flutter test` in `flutter_rps/`.
- Quick manual check: play a few rounds; after a loss, the opponent prediction should show more “cycle/shift” behavior than pure inertia.

## Guardrails (avoid the previous loop)
- Do not repeatedly re-read the same snippet; each step ends with either a concrete edit (via `StrReplace`/`Write`) or a test run.
- Avoid `python` in shell; use `python3` only if a content check is needed.