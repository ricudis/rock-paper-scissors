import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_rps/rps/named_opponents.dart';
import 'package:flutter_rps/rps/profiles.dart';
import 'package:flutter_rps/rps/rps.dart';

void main() {
  test('named opponent recent list and stats recording', () async {
    SharedPreferences.setMockInitialValues({});

    final style = OpponentStyle(gender: OpponentGender.female, archetype: OpponentArchetype.analyst);
    final beliefs = <String, double>{
      style.key: 0.62,
      '${OpponentGender.female.name}:${OpponentArchetype.copycat.name}': 0.38,
    };

    await RpsNamedOpponents.recordRoundForNamedOpponent(
      name: 'Alex',
      style: style,
      outcome: Outcome.win,
      currentWinStreak: 1,
      ourChoice: Choice.paper,
      opponentChoice: Choice.rock,
      styleBeliefs: beliefs,
    );

    final stats = await RpsNamedOpponents.getNamedOpponent('Alex');
    expect(stats, isNotNull);
    expect(stats!.stats.wins, 1);
    expect(stats.stats.losses, 0);
    expect(stats.lastKnownStyle.key, style.key);
    expect(stats.styleBeliefs, isNotNull);
    expect(stats.styleBeliefs![style.key], closeTo(0.62, 1e-9));

    final recent = await RpsNamedOpponents.getRecentNames();
    expect(recent.first, 'Alex');
  });

  test('each round persists and updates named opponent', () async {
    SharedPreferences.setMockInitialValues({});

    final style = OpponentStyle(gender: OpponentGender.male, archetype: OpponentArchetype.aggressive);
    for (var i = 0; i < 5; i++) {
      await RpsNamedOpponents.recordRoundForNamedOpponent(
        name: 'Sam',
        style: style,
        outcome: Outcome.win,
        currentWinStreak: i + 1,
        ourChoice: Choice.paper,
        opponentChoice: Choice.rock,
        styleBeliefs: {style.key: 0.8},
      );
    }

    final stats = await RpsNamedOpponents.getNamedOpponent('Sam');
    expect(stats!.stats.wins, 5);
    expect(stats.stats.rounds, 5);
    expect(stats.recentRounds.length, 5);

    final recent = await RpsNamedOpponents.getRecentNames();
    expect(recent, contains('Sam'));
  });
}

