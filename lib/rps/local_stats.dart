import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'profiles.dart';
import 'rps.dart';

class RpsOpponentStats {
  final int wins;
  final int losses;
  final int rounds;
  final int bestWinStreak;

  const RpsOpponentStats({
    required this.wins,
    required this.losses,
    required this.rounds,
    required this.bestWinStreak,
  });

  factory RpsOpponentStats.empty() =>
      const RpsOpponentStats(wins: 0, losses: 0, rounds: 0, bestWinStreak: 0);

  RpsOpponentStats copyWith({
    int? wins,
    int? losses,
    int? rounds,
    int? bestWinStreak,
  }) =>
      RpsOpponentStats(
        wins: wins ?? this.wins,
        losses: losses ?? this.losses,
        rounds: rounds ?? this.rounds,
        bestWinStreak: bestWinStreak ?? this.bestWinStreak,
      );

  Map<String, Object?> toJson() => {
        'wins': wins,
        'losses': losses,
        'rounds': rounds,
        'bestWinStreak': bestWinStreak,
      };

  factory RpsOpponentStats.fromJson(Map<String, Object?> json) => RpsOpponentStats(
        wins: (json['wins'] as num?)?.toInt() ?? 0,
        losses: (json['losses'] as num?)?.toInt() ?? 0,
        rounds: (json['rounds'] as num?)?.toInt() ?? 0,
        bestWinStreak: (json['bestWinStreak'] as num?)?.toInt() ?? 0,
      );
}

class RpsLocalStats {
  static const storageKey = 'wtc:rps:opponentStats:v1';

  static Future<Map<String, RpsOpponentStats>> _loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, Object?>;
      return decoded.map((k, v) =>
          MapEntry(k, RpsOpponentStats.fromJson((v as Map).cast<String, Object?>())));
    } catch (_) {
      return {};
    }
  }

  static Future<void> _saveAll(Map<String, RpsOpponentStats> data) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(data.map((k, v) => MapEntry(k, v.toJson())));
    await prefs.setString(storageKey, encoded);
  }

  static Future<RpsOpponentStats> getOpponentStats(OpponentStyle style) async {
    final all = await _loadAll();
    return all[style.key] ?? RpsOpponentStats.empty();
  }

  static Future<void> recordRoundForOpponent({
    required OpponentStyle style,
    required Outcome outcome,
    required int currentWinStreak,
  }) async {
    final all = await _loadAll();
    final prev = all[style.key] ?? RpsOpponentStats.empty();
    final next = prev.copyWith(
      rounds: prev.rounds + 1,
      wins: prev.wins + (outcome == Outcome.win ? 1 : 0),
      losses: prev.losses + (outcome == Outcome.lose ? 1 : 0),
      bestWinStreak: currentWinStreak > prev.bestWinStreak ? currentWinStreak : prev.bestWinStreak,
    );
    all[style.key] = next;
    await _saveAll(all);
  }
}

