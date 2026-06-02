import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_rps/rps/profiles.dart';
import 'package:flutter_rps/rps/rps.dart';
import 'package:flutter_rps/rps/strategy.dart';

void main() {
  group('rps rules', () {
    test('beats mapping is correct', () {
      expect(beats(Choice.rock), Choice.scissors);
      expect(beats(Choice.paper), Choice.rock);
      expect(beats(Choice.scissors), Choice.paper);
    });

    test('getOutcome returns expected results', () {
      expect(getOutcome(yours: Choice.rock, opponent: Choice.rock), Outcome.draw);
      expect(getOutcome(yours: Choice.rock, opponent: Choice.scissors), Outcome.win);
      expect(getOutcome(yours: Choice.rock, opponent: Choice.paper), Outcome.lose);
    });
  });

  group('strategy', () {
    test('beliefs normalize to 1', () {
      final s = createStrategyState(gender: OpponentGender.female, archetypeGuess: OpponentArchetype.analyst);
      final sum = s.styleBeliefs.values.fold<double>(0, (acc, v) => acc + v);
      expect(sum, closeTo(1.0, 1e-9));
    });

    test('recordRound keeps all styles alive (likelihood floor)', () {
      var s = createStrategyState(gender: OpponentGender.female, archetypeGuess: OpponentArchetype.analyst);
      s = recordRound(
        s,
        const RoundRecord(ourChoice: Choice.rock, opponentChoice: Choice.paper, outcome: Outcome.lose),
      );
      for (final v in s.styleBeliefs.values) {
        expect(v, greaterThan(0));
      }
    });

    test('chooseStrategicMove uses tactical branches (repeat-twice)', () {
      final rng = Random(1);
      var s = createStrategyState(gender: OpponentGender.male, archetypeGuess: OpponentArchetype.aggressive);

      // Add two rounds where opponent repeated the same move.
      s = recordRound(
        s,
        const RoundRecord(ourChoice: Choice.paper, opponentChoice: Choice.rock, outcome: Outcome.win),
      );
      s = recordRound(
        s,
        const RoundRecord(ourChoice: Choice.scissors, opponentChoice: Choice.rock, outcome: Outcome.lose),
      );

      // If opponent repeated rock twice, tactical rule picks losesTo(rock) = paper.
      expect(chooseStrategicMove(s, rng), Choice.paper);
    });
  });
}

