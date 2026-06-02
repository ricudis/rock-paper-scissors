# Game design, plans & backlog

The core hook is **reading people / patterns**: the app is your strategist; you report what the opponent played. Ideas below extend that meta-game—not vanilla simultaneous RPS. Plans and backlog below cover shipped work, Cursor todos, and future features.

**Design constraint:** help the player win. Surface predictions, use them for decision-making, and improve inference over time ([overview](overview.md), [algorithm](../algorithm/prediction.md)).

**Plans:** Cursor plan todos (imported from `oldocs/*.plan.md`). Phaser, cucumber-wash, and porting-only items are omitted. Statuses are reconciled with the current Flutter app (`lib/`, `test/`). Status legend: **completed** · **pending** · **cancelled** (not applicable to this codebase).

---

## Shipped features

Formerly **Implemented** in earlier docs. What players have today (maps to completed plan milestones below).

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

## Completed development plans

### RPS core game

**Overview:** Offline reverse-RPS referee — the app shows your move; you report the opponent’s; track wins/losses.

| ID | Task | Status |
| --- | --- | --- |
| `rps-logic` | Add `lib/rps/rps.dart` with `Choice`, `Outcome`, `getOutcome`, `beats`/`losesTo`, labels | completed |
| `rps-scene` | Add `lib/ui/game_page.dart` — round loop, score HUD, opponent buttons, outcome feedback | completed |
| `wire-main` | Register app shell in `lib/main.dart` (splash → setup → game) | completed |
| `verify-build` | `flutter analyze` + `flutter test` + manual RPS smoke test | completed |
| `rps-hands` | Procedural hand drawing (web-only art path) | cancelled |

### Strategy algorithm

**Overview:** Replace random moves with a strategy engine (Rempton-style population rules + round history); gender at setup; adapt each round.

| ID | Task | Status |
| --- | --- | --- |
| `rps-helpers` | Add `beats` / `losesTo` to `lib/rps/rps.dart` | completed |
| `strategy-module` | Add `lib/rps/strategy.dart` — gender-biased baselines, history rules, `chooseStrategicMove` | completed |
| `setup-scene` | Setup UI for opponent gender (`SetupFlowPage` / `SetupPage`) | completed |
| `wire-scenes` | Connect setup → `GamePage` with `RpsStrategyState` | completed |
| `verify-build` | `flutter analyze` + full RPS flow smoke test | completed |

### App polish & architecture

**Overview:** Tactical move parity, readable results, testable pure logic, Android-first packaging (macOS kept).

| ID | Task | Status |
| --- | --- | --- |
| `strategy-parity` | `chooseStrategicMove`: repeat-twice, win/lose tactical branches, else mixture argmax | completed |
| `result-moment` | Win/Lose/Draw text during micropause; buttons disabled while locked | completed |
| `setup-stats-cache` | Preload/cache per-style stats on setup where practical | completed |
| `logic-tests` | Unit tests: `getOutcome`, tactical branches, belief normalization | completed |
| `packaging-android-first` | Package `dev.ricudis.rps`, app name/icons, macOS build OK | completed |
| `named-opponents` | Named opponent profiles + recent list + session seeding | completed |
| `play-again-cta` | Match-end “Play again” resets without leaving navigation stack | completed |

### Conditional-response (CR) cycling

**Overview:** Wang–Xu–Zhou (2014) stay/shift model blended into archetype mixture ([prediction](../algorithm/prediction.md)).

| ID | Task | Status |
| --- | --- | --- |
| `cr-mapping` | `_shiftClockwise` / `_shiftCounterClockwise` + CR constants | completed |
| `cr-predictor` | `_predictOpponentMoveCR(state)` from last outcome + opponent move | completed |
| `cr-blend` | Blend CR into `predictOpponentMoveMixture` (`_crBlend = 0.2`) | completed |
| `tests` | `test/strategy_cr_test.dart` — mapping, normalization, mass ordering | completed |
| `validate` | `flutter analyze` + `flutter test` + manual cycling sanity check | completed |

### Game ideas & product direction

**Overview:** Expand reverse-RPS with modes, archetypes, hints, persistence — without replacing the core hook.

| ID | Task | Status |
| --- | --- | --- |
| `first-to-5` | First-to-5 mode + match-end screen | completed |
| `micropause` | Short delay after result with readable feedback | completed |
| `named-opponents-history` | Named opponents + per-style local history | completed |
| `hints` | `strategyHint` line under loss/streak conditions | completed |
| `archetypes-optional` | Archetype baselines + belief inference in `strategy.dart` | completed |
| `scope-feature` | Scope and ship First-to-5 + setup/game flow | completed |
| `pick-direction` | Pick next priority: timeline, extra modes, pass-and-play, or polish | pending |

Backlog for `pick-direction`: [Suggested implementation order](#suggested-implementation-order) and [Future backlog](#future-backlog) below.

**Refined scope iteration (done)** — matched the original “refined scope”:

1. ~~First to 5~~ (endless unchanged)
2. ~~Micropause on round result~~
3. ~~Named opponents + local history~~
4. ~~Hints~~

### Cursor plan source map

| `oldocs` file | Imported as |
| --- | --- |
| `rock_paper_scissors_game_b4f58537.plan.md` | **RPS core game** (RPS rows only) |
| `rps_strategy_algorithm_48350ab7.plan.md` | **Strategy algorithm** |
| `flutter_rps_port_e30f379f.plan.md` | **App polish & architecture** |
| `incorporate_cr_cycling_daedd9cb.plan.md` | **CR cycling** |
| `cr_integration_retry_af66bad4.plan.md` | Merged into **CR cycling** (empty `todos` in source) |
| `rps_game_ideas_f6c2526b.plan.md` | **Game ideas & product direction** |
| `rps-game-ideas-working-copy.md` | **Suggested priority** + completed scope items |
| `rps-porting-guide.md` | Not imported |
| `rps-prediction-algorithm.md` | Content in [algorithm/prediction.md](../algorithm/prediction.md) |

---

## Suggested implementation order

<a id="suggested-priority"></a>

Resolves pending `pick-direction`. From design notes and Cursor plan `rps-game-ideas-working-copy.md`.

**Next (original backlog):**

1. **Round timeline + optional hint control** — teaches patterns cheaply.
2. **Extra match modes (Survival / Best of 7)** — session closure without algorithm changes.
3. **Presentation juice (sound, reveal beat)** — feel pass on existing loop.

**Also approved (Jun 2026)** — good next docs/implementation batch:

4. **Quick rematch + match recap share** — low friction replay and bragging; UI + string formatting only.
5. **Mixture inspector + session histogram** — teaching UI; reuses prediction output and round history.
6. **Stats dashboard + backup & restore** — trust and continuity; reads/writes existing prefs.
7. **Training lab + opponent notes** — learning loop and human context on saved names.

---

## Future backlog

<a id="future-backlog"></a>

### Match modes (future)

| Mode | Goal | Fit |
| --- | --- | --- |
| **Best of 7** | First to 4 wins | Duel-shaped session |
| **Survival** | 3 losses and out | Short high-stakes runs |
| **Streak challenge** | Beat personal best win streak | Replay hook |

Mostly `GamePage` state + end overlay; strategy unchanged.

---

## Inference and teaching UI

### Top-2 Reading

Show primary and runner-up archetype with confidence (e.g. “Copycat 62% · Analyst 21%”). Extends the single-line Reading without changing beliefs.

### Optional Hint control

Keep current auto-hints; add tap-to-show or “?” so players request teachable moments after any streak of losses—not only when `losses ≥ 2` or `winStreak == 0`.

### Archetype lock

Player override when they know the opponent; today only a soft prior via saved `lastKnownStyle`. A true lock would pin inference to one archetype until the player clears it.

### Calibration display

“Model was right N/last 10 rounds” for the current opponent—compare predicted mixture argmax (or tactical expectation) to reported moves.

### Mixture inspector (teaching) — approved Jun 2026

Optional expandable panel for the current round: predicted rock / paper / scissors %, top-2 archetypes with confidence, and how much the CR blend contributes. Surfaces `predictOpponentMoveMixture` without changing move choice — for players who want to learn the model, not a cheat sheet for the next tap.

**Goal:** Let curious players see *how* the strategist thinks, without changing moves or handing them the answer to tap.

**UI:** Collapsible panel on `GamePage` (e.g. “Details” under Reading), off by default; optional “always show” in settings.

**Content per round:**

- Rock / paper / scissors **percentages** from `predictOpponentMoveMixture` (after CR blend).
- **Top-2 archetypes** with belief % (same gender as session).
- Small label for **CR contribution** (e.g. “Cycle model: 20% of blend”) so players learn stay/shift vs archetype styles.

**Rules:** Read-only; must not expose opponent buttons or auto-fill the guess. Same data the engine already uses for `chooseStrategicMove`.

**Code:** `lib/rps/strategy.dart` (`predictOpponentMoveMixture`, `topInferredStyle`); widget in `lib/ui/game_page.dart`. Tests can assert mixture sums to 1 when inspector is wired.

### Session move histogram — approved Jun 2026

In-match bar or strip of **reported** opponent moves (this session only). Quick visual for rock-heavy runs or shifts mid-match; complements Reading text and a future round timeline.

**Goal:** At-a-glance pattern in *this match*—“they’ve thrown rock five of the last six times.”

**UI:** Horizontal bar or three-segment strip (✊ ✋ ✌️ counts) below score or above opponent buttons. Updates after each reported round.

**Data:** Count `RoundRecord.opponentMove` in current session only—not lifetime named-opponent stats.

**Scope:** Complements [Round timeline](#round-timeline) (ordered history) and Reading (model belief). No strategy changes.

**Code:** Derive from `RpsStrategyState.roundHistory` in `GamePage`; no new persistence.

---

## Gameplay depth

### Training lab — approved Jun 2026

Setup path that **locks a single simulated archetype** (Aggressive, Copycat, etc.) so players drill one style. Does not write to named-opponent beliefs or pollute saved profiles — distinct from soft `archetypeGuess` prior and from player “archetype lock” on a real person.

**Goal:** Deliberate practice against one archetype without corrupting real opponent profiles.

**Flow:** New entry on setup (e.g. “Practice” beside New opponent): pick gender + **one locked archetype** → `GamePage` with `archetypeGuess` hard-set and beliefs initialized heavy on that style (or fixed 100% for drill).

**Persistence:** **Do not** call `recordRoundForNamedOpponent` or update saved `styleBeliefs` for a named name. Optional separate `RpsLocalStats` bucket keyed `practice:gender:archetype` if you want drill records.

**Distinct from:** Soft `archetypeGuess` on `SetupPage` cards; saved `lastKnownStyle`; future [Archetype lock](#archetype-lock) on a real person.

**Code:** `createStrategyState` variant or flag on `GamePage`; `SetupFlowPage` route with `isPractice: true`.

### Confidence / speed bonus

Faster correct reporting → streak multiplier; wrong guess breaks it. Needs timing from button tap to opponent report; ties to optional blitz (rejected—see [Out of scope](#out-of-scope-for-now)).

### Round timeline

Last 5–8 rounds: your move, opponent move, outcome. Scrollable row or chips; tap for detail optional.

### Draws matter more

Neutral-round streak rules; copy like “They matched you — unpredictable.” Strategy already ×0.7 dampening after draws.

### Difficulty ramp

Slightly harder weights after long win streaks in endless; ease after losses. Touches `strategy.dart` weights only.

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

### Opponent notes — approved Jun 2026

Free-text note on saved opponents (e.g. “tilts to rock when losing”), shown on the setup list card and editable from profile. Persisted with `named_opponents` JSON — human memory on top of model beliefs.

**Goal:** Human context the model cannot infer (“only plays rock after two losses”).

**UI:** On `SetupFlowPage` list row: one-line preview + edit icon. Full editor in dialog or detail sheet when creating/editing a named opponent.

**Data:** New optional field on named opponent JSON in `lib/rps/named_opponents.dart` (e.g. `note: string`). Migrate v2 → v3 or add nullable field with empty default.

**Display:** Truncate on card (e.g. 40 chars); full text in editor. Anonymous opponents: no note.

**Tests:** Round-trip save/load in `test/named_opponents_test.dart`.

### Quick rematch — approved Jun 2026

From match-end dialog or app bar: restart **same** opponent, gender, and mode without returning to the setup list. Distinct from **New tournament** (score reset, stay in match) and **Back to setup** (full navigation).

**Goal:** Same opponent, same mode, same gender—zero setup friction.

**UI:** App bar action and/or match-end button: **Rematch** (vs **New tournament** = reset score, same session params; vs **Back to setup** = pop to list).

**Behavior:** `Navigator` push replacement or reset `GamePage` state: clear wins/losses/streak, rebuild `RpsStrategyState` with same `gender`, `mode`, `opponentName`, re-apply `seedRounds` / `seedBeliefs` for named opponents. Do not increment tournament counters until a First to 5 completes again.

**Code:** Extract shared “start match” args from setup → game navigation; call from `GamePage` without visiting `SetupFlowPage`.

### Match recap share — approved Jun 2026

After First to 5 or on demand: copy/share a short text recap — score, final Reading, last N rounds, tournament you–them vs named opponent. Uses local state only; no backend.

**Goal:** Shareable bragging rights and post-game review without a server.

**Trigger:** After First to 5 end dialog (“Share recap”) and optional overflow menu during/after endless.

**Payload (plain text example):**

```
RPS vs Alex — First to 5
You 5 – 3 (won tournament)
Reading: Male, Copycat (71%)
Last rounds: ✊→✋ W · ✋→✊ L · …
Lifetime: Games 42–38–5 · Matches 3–2
```

**Implementation:** `Share.share` / `Clipboard.setData` from `share_plus` or Flutter services; build string from `GamePage` state + `RpsNamedOpponents.getNamedOpponent` when named.

**Privacy:** User initiates share; no auto-upload.

---

## Meta / collection

### Stats dashboard — approved Jun 2026

Single screen aggregating existing prefs: lifetime round W–L–D, best streaks, per-archetype `Record` from `RpsLocalStats`, named-opponent leaderboard (games + matches). Read-only over current storage keys; no new analytics pipeline.

**Goal:** One place to see how you’re doing across styles and friends.

**Screens / sections:**

- **Overall:** Sum round W–L–D from all named opponents + optional anonymous sessions if tracked later.
- **By archetype:** `RpsLocalStats.getOpponentStats(gender:archetype)` for current or all genders.
- **Leaderboard:** Saved opponents sorted by games played or match W–L; show Games W–L–D and Matches you–them.

**Data:** Read-only over `wtc:rps:opponentStats:v1`, `wtc:rps:namedOpponentStats:v2`, recent list—no new analytics pipeline.

**Entry:** Setup flow app bar “Stats” or settings link from `SetupFlowPage`.

### Backup & restore — approved Jun 2026

Export/import one JSON file (or clipboard) for opponent stats, named profiles, and settings — device migration and peace of mind before uninstall.

**Goal:** Device migration and backup before uninstall.

**Export:** Single JSON document versioning keys:

- `wtc:rps:opponentStats:v1`
- `wtc:rps:namedOpponentStats:v2` + `wtc:rps:namedOpponents:recent:v1`
- `wtc:rps:settings:*:v2` (v1 legacy keys optional in export)

**Import:** Merge or replace prompt; validate schema; reject unknown versions with clear error.

**UX:** Share sheet to Files / email; paste from clipboard on restore screen. Optional password later (out of scope for v1).

**Tests:** Export → clear prefs → import → round-trip equality on sample data.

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

**What it is:** [Rock Paper Scissors Lizard Spock](https://www.samkass.com/theories/RPSSL.html) (popularized on *The Big Bang Theory*) adds **Lizard** and **Spock** to the classic trio. Each sign beats **two** others and loses to **two** others (not a simple 3-cycle). That makes stalemates and “counter chains” richer than vanilla RPS while staying easy to learn with a cheat sheet.

**Standard beat graph** (each row beats the signs on the right):

| Sign | Beats |
| --- | --- |
| Scissors | Paper, Lizard |
| Paper | Rock, Spock |
| Rock | Scissors, Lizard |
| Lizard | Spock, Paper |
| Spock | Scissors, Rock |

**Fit with this app:** Still **reverse RPS** — the engine picks **your** move; you report what the opponent played. The hook (reading patterns, archetype inference) stays; only the **choice set** and **outcome graph** grow.

**Player UX:**

- Five opponent buttons (new emojis/labels: e.g. 🦎 Lizard, 🖖 Spock).
- Optional in-match legend or long-press “who beats whom” sheet — five-way rules are harder to memorize than RPS.
- Setup could offer **Classic (3)** vs **Extended (5)** per session; saved opponents might store preferred ruleset.

**Engine / code impact:**

| Area | Change |
| --- | --- |
| `lib/rps/rps.dart` | `Choice` enum +5 values; replace `_beats` map with **two wins per choice** (e.g. `Map<Choice, Set<Choice>>` or adjacency list); `getOutcome` checks membership |
| `lib/rps/strategy.dart` | Baselines over five moves; archetype weights and CR shifts must map to 5 outcomes (CR “clockwise” may become “next in fixed ring order”) |
| `lib/rps/profiles.dart` | Labels, emojis, any gender/style copy referencing “rock/paper/scissors” only |
| UI | `GamePage` button row (scroll or 2-row grid); micropause / timeline show five symbols |
| Tests | Outcome matrix (10 directed edges + 5 draws); mixture sums to 1 over five choices |
| Persistence | Optional `ruleset: classic \| rpsls` on named opponent or settings v3 |

**Design risks:** Strategy quality may dip until baselines are retuned; hints and Reading copy must not assume three moves. **Scope:** Large — treat as a major version, not a small mode flag, unless Classic remains the default and RPSLS is opt-in only.

**Out of scope for v1 of RPSLS:** Online ranked play, teaching the full graph without UI help.

### Tournament bracket

**What it is:** A **local campaign** — a fixed sequence of matches against different **archetype** opponents (or named “boss” profiles), with win/loss advancing you through a bracket. Think arcade ladder: beat the Aggressive round → unlock Copycat → final Analyst, rather than one endless session against a single inferred style.

**Example structure (8-slot single elimination, all vs AI styles):**

```text
Round 1          Round 2           Final
[Aggressive] ──┐
               ├── [Winner] ──┐
[Chaotic]    ──┘              │
                               ├── Champion
[Copycat]    ──┐              │
               ├── [Winner] ──┘
[Analyst]    ──┘
```

Simpler **linear ladder** (no branching): four matches in order — must win **First to 3** (or Survival) against each archetype to advance; one loss ends the run or costs a “life.”

**Fit with this app:**

- Reuses **gender + archetype** priors: each bracket node sets `archetypeGuess` (or hard lock like [Training lab](#training-lab--approved-jun-2026)) for that node only.
- **Named opponents** optional for finals (“Boss: Alex” with seeded beliefs); anonymous bracket uses generic “Round 2: Copycat” cards.
- Between nodes: short results screen (score, Reading, optional [match recap share](#match-recap-share--approved-jun-2026)); beliefs **reset or carry** — design choice:
  - *Reset per match* — each foe is a fresh read (easier to balance).
  - *Carry beliefs* — models “same person, different mood” (harder, probably later).

**Player UX:**

- New entry on setup: **Tournament** → pick bracket size / ladder vs elimination → start at node 1.
- Bracket overview screen (nodes locked / cleared / current); current node launches `GamePage` with preset `GameMode` (e.g. First to 3 per round).
- Run ends on bracket win (trophy / recap) or elimination; stats: `bracketWins`, best run depth in local prefs.

**Rewards / meta:** Ties to [Achievements](#achievements) (“Beat all four archetypes in one bracket”), [Daily challenge](#daily-challenge) (fixed bracket seed per day), or [Unlockables](#unlockables).

**Code impact:**

| Area | Change |
| --- | --- |
| New model | `BracketDefinition` (nodes, edges, archetype per node, wins required); `BracketRunState` (current node, results per node) |
| `SetupFlowPage` | Tournament picker + bracket progress |
| `GamePage` | Accept `bracketContext`; on match end, report up to bracket coordinator instead of only setup |
| Persistence | `wtc:rps:bracketProgress:v1` or store in settings v3 |
| Strategy | Unchanged per round if each node is standard reverse RPS |

**Distinct from:** [Future match modes](#match-modes-future) (Best of 7 / Survival change **one** session’s rules); [Training lab](#training-lab--approved-jun-2026) (single archetype drill, not a progression). **Distinct from** online multiplayer — bracket is fully offline.

**Scope:** Medium–large UI + state machine; algorithm per round is already done. Start with **linear 4-archetype ladder** before full elimination trees.

### Motion / gesture input

Shake/tilt to confirm guess.

---

## Out of scope (for now)

- Online multiplayer
- Store leaderboards without a backend
- **Mis-tap undo** — rejected Jun 2026 (stats/belief integrity vs. honesty tradeoff)
- **Blitz timer** — rejected Jun 2026 (pressure without clear tie to core reading hook)

---

## Document history

- **`docs/game/ideas.md`** — game design principles, future backlog, and Cursor plan todos (formerly split with `docs/plans.md`, now merged here).
