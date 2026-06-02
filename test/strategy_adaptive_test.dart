import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_rps/rps/profiles.dart';
import 'package:flutter_rps/rps/rps.dart';
import 'package:flutter_rps/rps/strategy.dart';

void main() {
  test('adaptive belief mixing allows recovery after shift', () {
    var s = createStrategyState(gender: OpponentGender.male);

    // Feed a streak of opponent rocks (simulate "aggressive-ish" / rock-heavy).
    for (var i = 0; i < 18; i++) {
      s = recordRound(
        s,
        const RoundRecord(ourChoice: Choice.paper, opponentChoice: Choice.rock, outcome: Outcome.win),
      );
    }
    final top1 = topInferredStyle(s);
    expect(top1, isNotNull);
    final conf1 = top1!.confidence;
    expect(conf1, greaterThan(0.40));

    // Now shift: a streak of papers.
    for (var i = 0; i < 18; i++) {
      s = recordRound(
        s,
        const RoundRecord(ourChoice: Choice.scissors, opponentChoice: Choice.paper, outcome: Outcome.win),
      );
    }
    final top2 = topInferredStyle(s);
    expect(top2, isNotNull);

    // We don't assert exact style, just that the model is not "stuck" at near-certainty on the old belief.
    expect(top2!.confidence, lessThan(0.97));
  });
}

