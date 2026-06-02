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
    expect(stats!.stats.roundWins, 1);
    expect(stats.stats.roundLosses, 0);
    expect(stats.stats.roundDraws, 0);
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
    expect(stats!.stats.roundWins, 5);
    expect(stats.stats.rounds, 5);
    expect(stats.recentRounds.length, 5);

    final recent = await RpsNamedOpponents.getRecentNames();
    expect(recent, contains('Sam'));
  });

  test('draw increments roundDraws only', () async {
    SharedPreferences.setMockInitialValues({});

    final style = OpponentStyle(gender: OpponentGender.female, archetype: OpponentArchetype.chaotic);
    await RpsNamedOpponents.recordRoundForNamedOpponent(
      name: 'Pat',
      style: style,
      outcome: Outcome.draw,
      currentWinStreak: 0,
      ourChoice: Choice.rock,
      opponentChoice: Choice.rock,
      styleBeliefs: {style.key: 1.0},
    );

    final stats = await RpsNamedOpponents.getNamedOpponent('Pat');
    expect(stats!.stats.roundDraws, 1);
    expect(stats.stats.roundWins, 0);
    expect(stats.stats.roundLosses, 0);
  });

  test('recordMatchResult updates tournament counters', () async {
    SharedPreferences.setMockInitialValues({});

    final style = OpponentStyle(gender: OpponentGender.male, archetype: OpponentArchetype.analyst);
    await RpsNamedOpponents.recordRoundForNamedOpponent(
      name: 'Jo',
      style: style,
      outcome: Outcome.win,
      currentWinStreak: 1,
      ourChoice: Choice.paper,
      opponentChoice: Choice.rock,
      styleBeliefs: {style.key: 1.0},
    );

    await RpsNamedOpponents.recordMatchResult(name: 'Jo', playerWon: true);
    var stats = await RpsNamedOpponents.getNamedOpponent('Jo');
    expect(stats!.stats.matchWins, 1);
    expect(stats.stats.opponentMatchWins, 0);

    await RpsNamedOpponents.recordMatchResult(name: 'Jo', playerWon: false);
    stats = await RpsNamedOpponents.getNamedOpponent('Jo');
    expect(stats!.stats.matchWins, 1);
    expect(stats.stats.opponentMatchWins, 1);
  });

  test('legacy stats JSON maps wins and losses to round counters', () {
    final stats = NamedOpponentLifetimeStats.fromJson({
      'wins': 10,
      'losses': 4,
      'bestWinStreak': 3,
    });
    expect(stats.roundWins, 10);
    expect(stats.roundLosses, 4);
    expect(stats.roundDraws, 0);
    expect(stats.matchWins, 0);
    expect(stats.opponentMatchWins, 0);
    expect(stats.bestWinStreak, 3);
  });
}
