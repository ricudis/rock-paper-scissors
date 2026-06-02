import 'dart:math';

import 'package:flutter/material.dart';

import '../rps/local_stats.dart';
import 'rps_dialog.dart';
import 'rps_theme.dart';
import '../rps/named_opponents.dart';
import '../rps/profiles.dart';
import '../rps/rps.dart';
import '../rps/strategy.dart';

class GamePage extends StatefulWidget {
  const GamePage({
    super.key,
    required this.gender,
    required this.mode,
    required this.opponentName,
    this.archetypeGuess,
    this.seedRounds,
    this.seedBeliefs,
  });

  final OpponentGender gender;
  final RpsMode mode;
  final String opponentName;
  final OpponentArchetype? archetypeGuess;
  final List<RoundRecord>? seedRounds;
  final Map<String, double>? seedBeliefs;

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> {
  late RpsStrategyState state;
  final rng = Random();

  late final String _namedOpponentKey;

  int wins = 0;
  int losses = 0;
  int winStreak = 0;

  Choice myChoice = Choice.rock;
  bool locked = false;
  Outcome? lastOutcome;
  bool _tournamentResultRecorded = false;

  @override
  void initState() {
    super.initState();
    _namedOpponentKey = normalizeOpponentName(widget.opponentName);
    state = createStrategyState(gender: widget.gender, archetypeGuess: widget.archetypeGuess);
    if (widget.seedRounds != null) {
      for (final r in widget.seedRounds!) {
        state = recordRound(state, r);
      }
    }
    if (widget.seedBeliefs != null) {
      state = state.copyWith(styleBeliefs: normalizeSeedBeliefsForGender(widget.gender, widget.seedBeliefs!));
    }
    _startRound();
  }

  void _resetMatch() {
    setState(() {
      wins = 0;
      losses = 0;
      winStreak = 0;
      locked = false;
      lastOutcome = null;
      _tournamentResultRecorded = false;
      state = createStrategyState(gender: widget.gender, archetypeGuess: widget.archetypeGuess);
      if (widget.seedRounds != null) {
        for (final r in widget.seedRounds!) {
          state = recordRound(state, r);
        }
      }
      if (widget.seedBeliefs != null) {
        state = state.copyWith(styleBeliefs: normalizeSeedBeliefsForGender(widget.gender, widget.seedBeliefs!));
      }
    });
    _startRound();
  }

  void _startRound() {
    setState(() {
      locked = false;
      lastOutcome = null;
      myChoice = chooseStrategicMove(state, rng);
    });
  }

  Future<void> _onOpponent(Choice opp) async {
    if (locked) return;
    setState(() => locked = true);

    final outcome = getOutcome(yours: myChoice, opponent: opp);
    setState(() => lastOutcome = outcome);
    if (outcome == Outcome.win) {
      wins++;
      winStreak++;
    } else if (outcome == Outcome.lose) {
      losses++;
      winStreak = 0;
    }

    final before = topInferredStyle(state)?.style.archetype;
    state = recordRound(
      state,
      RoundRecord(ourChoice: myChoice, opponentChoice: opp, outcome: outcome),
    );

    final inferred = topInferredStyle(state);
    final styleForStats = inferred?.style ?? OpponentStyle(gender: widget.gender, archetype: OpponentArchetype.analyst);

    final after = inferred?.style.archetype;
    if (after != null && before != after && mounted) {
      final label = archetypeLabel[after] ?? after.name;
      final pct = inferred != null ? (inferred.confidence * 100).round() : null;
      final msg = pct != null ? 'Updated read: $label ($pct%)' : 'Updated read: $label';
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(msg), duration: const Duration(milliseconds: 1400)));
    }

    await RpsLocalStats.recordRoundForOpponent(
      style: styleForStats,
      outcome: outcome,
      currentWinStreak: winStreak,
    );

    await _saveNamedOpponentAfterRound(
      style: styleForStats,
      outcome: outcome,
      opponentChoice: opp,
    );

    if (widget.mode == RpsMode.firstTo5 && mounted) {
      if (wins >= 5) {
        await _endTournament(playerWon: true);
        return;
      }
      if (losses >= 5) {
        await _endTournament(playerWon: false);
        return;
      }
    }

    // Micropause before next round (keep outcome readable).
    await Future<void>.delayed(const Duration(milliseconds: 650));
    if (!mounted) return;
    _startRound();
  }

  Future<void> _saveNamedOpponentAfterRound({
    required OpponentStyle style,
    required Outcome outcome,
    required Choice opponentChoice,
  }) async {
    if (_namedOpponentKey.isEmpty) return;
    await RpsNamedOpponents.recordRoundForNamedOpponent(
      name: _namedOpponentKey,
      style: style,
      outcome: outcome,
      currentWinStreak: winStreak,
      ourChoice: myChoice,
      opponentChoice: opponentChoice,
      styleBeliefs: state.styleBeliefs,
    );
  }

  Future<void> _endTournament({required bool playerWon}) async {
    if (!_tournamentResultRecorded) {
      _tournamentResultRecorded = true;
      if (_namedOpponentKey.isNotEmpty) {
        await RpsNamedOpponents.recordMatchResult(
          name: _namedOpponentKey,
          playerWon: playerWon,
        );
      }
    }
    if (!mounted) return;
    _showTournamentEnd(playerWon: playerWon);
  }

  void _showTournamentEnd({required bool playerWon}) {
    final title = playerWon ? 'Tournament won!' : 'Tournament lost';
    final score = playerWon ? 'Final: $wins-$losses' : 'Final: $wins-$losses';
    showRpsDialog<void>(
      context: context,
      barrierDismissible: false,
      child: Builder(
        builder: (context) => RpsDialog(
          title: title,
          content: Text(score),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _resetMatch();
              },
              child: const Text('New tournament'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.of(context).pop();
              },
              child: const Text('Back to setup'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final goal = widget.mode == RpsMode.firstTo5 ? '/5' : '';
    final reading = topInferredStyle(state);
    final hint = (losses >= 2 || winStreak == 0) ? strategyHint(state) : null;
    final outcomeText = switch (lastOutcome) {
      Outcome.win => 'WIN',
      Outcome.lose => 'LOSE',
      Outcome.draw => 'DRAW',
      null => null,
    };
    final outcomeColor = switch (lastOutcome) {
      Outcome.win => RpsColors.win,
      Outcome.lose => RpsColors.lose,
      Outcome.draw => RpsColors.draw,
      null => null,
    };

    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: RpsColors.scaffold,
      appBar: AppBar(
        title: Text(widget.mode == RpsMode.firstTo5 ? 'First to 5' : 'Endless'),
        actions: [
          IconButton(
            tooltip: 'Reset match',
            onPressed: locked ? null : _resetMatch,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        bottom: true,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            children: [
              Text(
                'Wins: $wins$goal   Losses: $losses',
                style: const TextStyle(color: Color(0xFFF0F9FF), fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              if (reading != null)
                Text(
                  'Reading: ${reading.style.gender.name}, ${archetypeLabel[reading.style.archetype]} (${(reading.confidence * 100).round()}%)',
                  style: const TextStyle(color: Color(0xFFBAE6FD)),
                ),
              if (hint != null) ...[
                const SizedBox(height: 8),
                Text(hint, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 13)),
              ],
              const SizedBox(height: 10),

              // Center area: keep the hand higher and stable.
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(choiceEmoji(myChoice), style: const TextStyle(fontSize: 120)),
                      const SizedBox(height: 10),
                      Text(
                        'Play this: ${choiceLabel(myChoice)}',
                        style: const TextStyle(color: Color(0xFFF0F9FF), fontSize: 22, fontWeight: FontWeight.bold),
                      ),
                      if (outcomeText != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          outcomeText,
                          style: TextStyle(
                            color: outcomeColor,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              const Text('What did your opponent play?', style: TextStyle(color: Color(0xFFBAE6FD), fontSize: 16)),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (final c in rpsChoices)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: ElevatedButton(
                          onPressed: locked ? null : () => _onOpponent(c),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0EA5E9),
                            foregroundColor: const Color(0xFFF0F9FF),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(choiceEmoji(c), style: const TextStyle(fontSize: 28)),
                              const SizedBox(height: 6),
                              Text(choiceLabel(c), style: const TextStyle(fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              SizedBox(height: 10 + bottomInset),
            ],
          ),
        ),
      ),
    );
  }
}

