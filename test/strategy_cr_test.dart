import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_rps/rps/profiles.dart';
import 'package:flutter_rps/rps/rps.dart';
import 'package:flutter_rps/rps/strategy.dart';

RpsStrategyState _stateAfter({
  required Choice opponentChoice,
  required Outcome outcome,
}) {
  return createStrategyState(gender: OpponentGender.male).copyWith(
    roundHistory: [
      RoundRecord(
        ourChoice: Choice.paper,
        opponentChoice: opponentChoice,
        outcome: outcome,
      ),
    ],
  );
}

void main() {
  group('CR shift mapping', () {
    test('clockwise: rock -> scissors -> paper -> rock', () {
      expect(crShiftClockwise(Choice.rock), Choice.scissors);
      expect(crShiftClockwise(Choice.scissors), Choice.paper);
      expect(crShiftClockwise(Choice.paper), Choice.rock);
    });

    test('counter-clockwise: rock -> paper -> scissors -> rock', () {
      expect(crShiftCounterClockwise(Choice.rock), Choice.paper);
      expect(crShiftCounterClockwise(Choice.paper), Choice.scissors);
      expect(crShiftCounterClockwise(Choice.scissors), Choice.rock);
    });
  });

  group('crPredictOpponentMove', () {
    test('empty history is uniform', () {
      final pred = crPredictOpponentMove(createStrategyState(gender: OpponentGender.male));
      for (final c in rpsChoices) {
        expect(pred[c], closeTo(1 / 3, 1e-9));
      }
    });

    test('after win: stay on last opponent move is largest', () {
      final pred = crPredictOpponentMove(
        _stateAfter(opponentChoice: Choice.rock, outcome: Outcome.win),
      );
      expect(pred[Choice.rock]!, greaterThan(pred[Choice.scissors]!));
      expect(pred[Choice.rock]!, greaterThan(pred[Choice.paper]!));
    });

    test('after lose: clockwise shift beats counter-clockwise', () {
      final pred = crPredictOpponentMove(
        _stateAfter(opponentChoice: Choice.rock, outcome: Outcome.lose),
      );
      expect(pred[Choice.scissors]!, greaterThan(pred[Choice.paper]!));
    });

    test('distribution sums to 1', () {
      final pred = crPredictOpponentMove(
        _stateAfter(opponentChoice: Choice.paper, outcome: Outcome.draw),
      );
      final sum = rpsChoices.fold<double>(0, (s, c) => s + (pred[c] ?? 0));
      expect(sum, closeTo(1.0, 1e-9));
    });
  });

  group('predictOpponentMoveMixture with CR blend', () {
    test('remains normalized and non-degenerate', () {
      final state = _stateAfter(opponentChoice: Choice.scissors, outcome: Outcome.lose);
      final pred = predictOpponentMoveMixture(state);
      final sum = rpsChoices.fold<double>(0, (s, c) => s + (pred[c] ?? 0));
      expect(sum, closeTo(1.0, 1e-9));
      for (final c in rpsChoices) {
        expect(pred[c]!, greaterThan(0));
      }
    });
  });
}
