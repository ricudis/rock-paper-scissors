---
name: Flutter RPS port
overview: Finish porting the RPS game to Flutter (Android primary, macOS supported) by tightening parity with the Phaser version where it matters, improving UX/polish, and setting up a clean, maintainable Flutter architecture for iteration.
todos:
  - id: strategy-parity
    content: Align Flutter `chooseStrategicMove` with Phaser tactical branches (repeat-twice + win/lose rules).
    status: completed
  - id: result-moment
    content: Add explicit Win/Lose/Draw feedback during micropause; keep buttons disabled and UX clear.
    status: completed
  - id: setup-stats-cache
    content: Cache/preload setup screen opponent stats per gender+archetype to reduce FutureBuilder churn.
    status: completed
  - id: logic-tests
    content: Add Dart unit tests for rules/strategy/belief normalization to support iteration.
    status: completed
  - id: packaging-android-first
    content: "Android-first polish: rename package/app, icons, versioning; ensure macOS build still OK."
    status: completed
isProject: false
---

## Current state
- Flutter app already has the full core loop: `SetupPage` → `GamePage`, strategy chooses your move, user taps opponent move, micropause, first-to-5 match-end, and persistent per-opponent stats.
- Biggest gap vs Phaser today is **strategy behavior after round 1**: Flutter currently always plays `beats(argmax(prediction))`, while Phaser adds tactical rules (repeat-twice, outcome-based follow-ups). This affects “feel” and is worth aligning even if we’re iterating.

## Plan
### 1) Lock down game logic parity where it impacts feel
- Update Flutter strategy in [`flutter_rps/lib/rps/strategy.dart`](flutter_rps/lib/rps/strategy.dart) to match Phaser’s `chooseStrategicMove` structure from [`src/game/rpsStrategy.ts`](src/game/rpsStrategy.ts):
  - Keep opening-move blend (already present).
  - Add the same tactical branches:
    - If opponent repeated the same move twice → choose `losesTo(lastOpp)`.
    - If last outcome was win → choose `beats(lastOur)`.
    - If last outcome was lose → choose `beats(lastOpp)`.
    - Else → choose counter to mixture argmax.
- Keep belief update floor at 0.03 (already present).

### 2) Make UI/UX converge with the Phaser loop (while staying in 2-screen flow)
- In [`flutter_rps/lib/ui/game_page.dart`](flutter_rps/lib/ui/game_page.dart):
  - Ensure hint visibility conditions match intended behavior (currently `losses >= 2 || winStreak == 0`; decide on a clearer rule and keep it consistent).
  - Add a small “result moment” (text like Win/Lose/Draw) during the micropause so the user understands why the score changed (Phaser shows an outcome message state).
  - Disable buttons during micropause (already `locked`) and optionally show subtle loading/lock feedback.
- In [`flutter_rps/lib/ui/setup_page.dart`](flutter_rps/lib/ui/setup_page.dart):
  - Avoid re-fetching stats on every rebuild by caching `Future<RpsOpponentStats>` per `OpponentStyle.key` (or preloading the list when gender changes).

### 3) Improve persistence & testability for iteration
- Add a tiny abstraction boundary so strategy + stats can be tested without widgets:
  - Keep pure functions in `lib/rps/*`.
  - Add unit tests for:
    - `getOutcome` correctness
    - `chooseStrategicMove` tactical branches
    - `recordRound` belief normalization sums to ~1
- Keep widget test as smoke test (already present).

### 4) Android-first packaging polish (macOS kept)
- Rename Android package/application IDs from `com.example.flutter_rps` to your preferred reverse-domain.
- Set app name/launcher icon, and bump versioning.
- Confirm release build path for Android (APK/AAB) and that macOS build still works.

### 5) Follow-on iteration hooks (optional next)
- Add a lightweight “opponent name” layer on top of `OpponentStyle` (if you want named opponents later) while still recording stats by style key.
- Add a simple “Play again” CTA that resets state without popping navigation.
