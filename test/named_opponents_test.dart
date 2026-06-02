import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_rps/rps/named_opponents.dart';
import 'package:flutter_rps/rps/profiles.dart';
import 'package:flutter_rps/rps/rps.dart';

void main() {
  test('named opponent recent list and stats recording', () async {
    SharedPreferences.setMockInitialValues({});

    final style = OpponentStyle(gender: OpponentGender.female, archetype: OpponentArchetype.analyst);

    await RpsNamedOpponents.recordRoundForNamedOpponent(
      name: 'Alex',
      style: style,
      outcome: Outcome.win,
      currentWinStreak: 1,
      ourChoice: Choice.paper,
      opponentChoice: Choice.rock,
    );

    final stats = await RpsNamedOpponents.getNamedOpponent('Alex');
    expect(stats, isNotNull);
    expect(stats!.stats.wins, 1);
    expect(stats.stats.losses, 0);
    expect(stats.lastKnownStyle.key, style.key);

    final recent = await RpsNamedOpponents.getRecentNames();
    expect(recent.first, 'Alex');
  });
}

