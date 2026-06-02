---
name: Incorporate CR cycling
overview: Add a win/lose/tie conditional-response predictor from Wang-Xu-Zhou (2014) and blend it into the existing belief-mixture opponent prediction, keeping current archetype model intact but improving human-like cycling/conditional responses.
todos:
  - id: cr-mapping
    content: Add clockwise/counter-clockwise shift helpers and CR probability constants.
    status: in_progress
  - id: cr-predictor
    content: Implement `predictOpponentMoveCR(state)` driven by last outcome + last opponent move.
    status: in_progress
  - id: cr-blend
    content: Blend CR prediction into `predictOpponentMoveMixture` behind a small `crBlend` constant.
    status: pending
  - id: tests
    content: Add unit tests covering CR mapping, normalization, and basic conditional-response expectations.
    status: pending
  - id: validate
    content: Run analyze/tests and do a quick manual gameplay sanity check.
    status: pending
isProject: false
---

## Approach
- Keep the current archetype/gender belief mixture and per-style heuristics in [`flutter_rps/lib/rps/strategy.dart`](flutter_rps/lib/rps/strategy.dart).
- Add a **conditional-response (CR) predictor** inspired by Wang, Xu, Zhou 2014 ([arXiv:1404.5199](https://arxiv.org/abs/1404.5199)):
  - Condition only on the last round’s outcome (W/T/L from *our* perspective, matching the paper’s framing for a player) and the opponent’s last move.
  - Model the opponent’s next action as **stay / shift clockwise / shift counter-clockwise** with probabilities \(O_0, O_-, O_+\) (paper notation), where the RPS cycle is:
    - Counter-clockwise: Rock→Paper, Paper→Scissors, Scissors→Rock
    - Clockwise: Rock→Scissors, Scissors→Paper, Paper→Rock
- Blend CR prediction with the existing mixture prediction:
  - `finalPred = normalize((1 - crBlend) * existingMixture + crBlend * crMixture)`
  - Keep `crBlend` as a small constant (e.g. 0.15–0.30) so we get cycling/conditional response flavor without destabilizing the current tuned archetype behaviors.

## Concrete code changes
- Update [`flutter_rps/lib/rps/strategy.dart`](flutter_rps/lib/rps/strategy.dart):
  - Add helpers:
    - `Choice shiftClockwise(Choice c)` and `Choice shiftCounterClockwise(Choice c)`
    - `Map<Choice,double> predictOpponentMoveCR(RpsStrategyState state)`
  - Add a CR parameter set (constants) based on the paper’s qualitative findings:
    - After Win: high \(W_0\) (repeat), small shifts
    - After Lose: \(L_-\) (clockwise shift) tends to dominate for \(a≥2\)
    - After Tie: intermediate inertia/shift
  - Update `predictOpponentMoveMixture(state)` to compute:
    - `existing = <current implementation>`
    - `cr = predictOpponentMoveCR(state)`
    - return blended distribution
  - (Optional if needed for balance) Slightly retune any downstream constants that assume the old mixture shape (e.g. opening blend or likelihood floor), but only if tests or gameplay suggests regressions.

## Tests
- Extend existing tests in [`flutter_rps/test/rps_logic_test.dart`](flutter_rps/test/rps_logic_test.dart) (or add a new `strategy_cr_test.dart`) to cover:
  - Clockwise / counter-clockwise mapping is correct.
  - `predictOpponentMoveCR` returns a normalized distribution.
  - After a Win, CR prediction places most mass on repeating opponent’s last move.
  - After a Lose, CR prediction puts more mass on the clockwise-shifted move than counter-clockwise.
  - `predictOpponentMoveMixture` remains normalized and non-degenerate.

## Validation
- Run `flutter analyze` and `flutter test`.
- Quick manual sanity check in the app: after repeated wins/losses, observe that suggested “Play this” counters display slightly more “human-cycling” behavior rather than locking too hard.

## Notes / citations
- Paper’s key behavioral mechanism: win/lose/tie conditional response with probabilities \(O_0, O_-, O_+\) explaining population-level cycling; see Wang, Xu, Zhou 2014 ([arXiv:1404.5199](https://arxiv.org/abs/1404.5199)).
