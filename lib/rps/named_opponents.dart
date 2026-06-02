import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'profiles.dart';
import 'rps.dart';
import 'strategy.dart';

String normalizeOpponentName(String name) => name.trim();

class NamedOpponentProfile {
  final String name;
  final OpponentStyle style;

  const NamedOpponentProfile({required this.name, required this.style});

  Map<String, Object?> toJson() => {
        'name': name,
        'styleKey': style.key,
      };

  static NamedOpponentProfile? fromJson(Map<String, Object?> json) {
    final name = (json['name'] as String?)?.trim();
    final styleKey = json['styleKey'] as String?;
    if (name == null || name.isEmpty || styleKey == null) return null;

    final parts = styleKey.split(':');
    if (parts.length != 2) return null;
    final gender = OpponentGender.values.where((g) => g.name == parts[0]).cast<OpponentGender?>().firstWhere(
          (e) => e != null,
          orElse: () => null,
        );
    final archetype = OpponentArchetype.values.where((a) => a.name == parts[1]).cast<OpponentArchetype?>().firstWhere(
          (e) => e != null,
          orElse: () => null,
        );
    if (gender == null || archetype == null) return null;
    return NamedOpponentProfile(name: name, style: OpponentStyle(gender: gender, archetype: archetype));
  }
}

/// Lifetime round and tournament totals for one named opponent.
class NamedOpponentLifetimeStats {
  final int roundWins;
  final int roundLosses;
  final int roundDraws;
  final int matchWins;
  final int opponentMatchWins;
  final int bestWinStreak;

  const NamedOpponentLifetimeStats({
    required this.roundWins,
    required this.roundLosses,
    required this.roundDraws,
    required this.matchWins,
    required this.opponentMatchWins,
    required this.bestWinStreak,
  });

  int get rounds => roundWins + roundLosses + roundDraws;

  factory NamedOpponentLifetimeStats.empty() => const NamedOpponentLifetimeStats(
        roundWins: 0,
        roundLosses: 0,
        roundDraws: 0,
        matchWins: 0,
        opponentMatchWins: 0,
        bestWinStreak: 0,
      );

  NamedOpponentLifetimeStats copyWith({
    int? roundWins,
    int? roundLosses,
    int? roundDraws,
    int? matchWins,
    int? opponentMatchWins,
    int? bestWinStreak,
  }) =>
      NamedOpponentLifetimeStats(
        roundWins: roundWins ?? this.roundWins,
        roundLosses: roundLosses ?? this.roundLosses,
        roundDraws: roundDraws ?? this.roundDraws,
        matchWins: matchWins ?? this.matchWins,
        opponentMatchWins: opponentMatchWins ?? this.opponentMatchWins,
        bestWinStreak: bestWinStreak ?? this.bestWinStreak,
      );

  Map<String, Object?> toJson() => {
        'roundWins': roundWins,
        'roundLosses': roundLosses,
        'roundDraws': roundDraws,
        'matchWins': matchWins,
        'opponentMatchWins': opponentMatchWins,
        'bestWinStreak': bestWinStreak,
        'rounds': rounds,
      };

  factory NamedOpponentLifetimeStats.fromJson(Map<String, Object?> json) {
    final legacyWins = (json['wins'] as num?)?.toInt();
    final legacyLosses = (json['losses'] as num?)?.toInt();
    return NamedOpponentLifetimeStats(
      roundWins: (json['roundWins'] as num?)?.toInt() ?? legacyWins ?? 0,
      roundLosses: (json['roundLosses'] as num?)?.toInt() ?? legacyLosses ?? 0,
      roundDraws: (json['roundDraws'] as num?)?.toInt() ?? 0,
      matchWins: (json['matchWins'] as num?)?.toInt() ?? 0,
      opponentMatchWins: (json['opponentMatchWins'] as num?)?.toInt() ?? 0,
      bestWinStreak: (json['bestWinStreak'] as num?)?.toInt() ?? 0,
    );
  }
}

class NamedOpponentStats {
  final NamedOpponentLifetimeStats stats;
  final OpponentStyle lastKnownStyle;
  final List<Map<String, Object?>> recentRounds;
  final Map<String, double>? styleBeliefs;

  const NamedOpponentStats({
    required this.stats,
    required this.lastKnownStyle,
    required this.recentRounds,
    required this.styleBeliefs,
  });

  Map<String, Object?> toJson() => {
        'stats': stats.toJson(),
        'styleKey': lastKnownStyle.key,
        'recentRounds': recentRounds,
        if (styleBeliefs != null) 'styleBeliefs': styleBeliefs,
      };

  static NamedOpponentStats? fromJson(Map<String, Object?> json) {
    final statsJson = json['stats'];
    final styleKey = json['styleKey'] as String?;
    if (statsJson is! Map || styleKey == null) return null;
    final recentRaw = json['recentRounds'];
    final beliefsRaw = json['styleBeliefs'];

    final parts = styleKey.split(':');
    if (parts.length != 2) return null;
    final gender = OpponentGender.values.where((g) => g.name == parts[0]).cast<OpponentGender?>().firstWhere(
          (e) => e != null,
          orElse: () => null,
        );
    final archetype = OpponentArchetype.values.where((a) => a.name == parts[1]).cast<OpponentArchetype?>().firstWhere(
          (e) => e != null,
          orElse: () => null,
        );
    if (gender == null || archetype == null) return null;

    final recentRounds = <Map<String, Object?>>[];
    if (recentRaw is List) {
      for (final item in recentRaw) {
        if (item is Map) recentRounds.add(item.cast<String, Object?>());
      }
    }

    Map<String, double>? styleBeliefs;
    if (beliefsRaw is Map) {
      final parsed = <String, double>{};
      for (final e in beliefsRaw.entries) {
        final k = e.key;
        final v = e.value;
        if (k is! String) continue;
        if (v is num) parsed[k] = v.toDouble();
      }
      if (parsed.isNotEmpty) styleBeliefs = parsed;
    }

    return NamedOpponentStats(
      stats: NamedOpponentLifetimeStats.fromJson(statsJson.cast<String, Object?>()),
      lastKnownStyle: OpponentStyle(gender: gender, archetype: archetype),
      recentRounds: recentRounds,
      styleBeliefs: styleBeliefs,
    );
  }
}

String formatNamedOpponentListSubtitle(NamedOpponentStats opp) {
  final s = opp.stats;
  final read = archetypeLabel[opp.lastKnownStyle.archetype] ?? opp.lastKnownStyle.archetype.name;
  return 'Games: ${s.roundWins}-${s.roundLosses}-${s.roundDraws} · '
      'Matches: ${s.matchWins}-${s.opponentMatchWins} · Last read: $read';
}

RoundRecord? roundRecordFromJson(Map<String, Object?> json) {
  final ourRaw = json['our'] as String?;
  final oppRaw = json['opp'] as String?;
  final outRaw = json['outcome'] as String?;
  if (ourRaw == null || oppRaw == null || outRaw == null) return null;

  final our = Choice.values.where((c) => c.name == ourRaw).cast<Choice?>().firstWhere((e) => e != null, orElse: () => null);
  final opp = Choice.values.where((c) => c.name == oppRaw).cast<Choice?>().firstWhere((e) => e != null, orElse: () => null);
  final outcome = Outcome.values.where((o) => o.name == outRaw).cast<Outcome?>().firstWhere((e) => e != null, orElse: () => null);
  if (our == null || opp == null || outcome == null) return null;
  return RoundRecord(ourChoice: our, opponentChoice: opp, outcome: outcome);
}

class RpsNamedOpponents {
  static const _statsKey = 'wtc:rps:namedOpponentStats:v2';
  static const _recentKey = 'wtc:rps:namedOpponents:recent:v1';

  static Future<Map<String, NamedOpponentStats>> _loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_statsKey);
    if (raw == null) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, Object?>;
      final out = <String, NamedOpponentStats>{};
      for (final e in decoded.entries) {
        final value = e.value;
        if (value is! Map) continue;
        final parsed = NamedOpponentStats.fromJson(value.cast<String, Object?>());
        if (parsed == null) continue;
        out[e.key] = parsed;
      }
      return out;
    } catch (_) {
      return {};
    }
  }

  static Future<void> _saveAll(Map<String, NamedOpponentStats> data) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(data.map((k, v) => MapEntry(k, v.toJson())));
    await prefs.setString(_statsKey, encoded);
  }

  static Future<List<String>> getRecentNames() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_recentKey) ?? []).where((n) => n.trim().isNotEmpty).toList();
  }

  static Future<void> _touchRecentName(String name) async {
    final trimmed = normalizeOpponentName(name);
    if (trimmed.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final current = (prefs.getStringList(_recentKey) ?? []).where((n) => n.trim().isNotEmpty).toList();
    final next = <String>[trimmed, ...current.where((n) => n != trimmed)];
    await prefs.setStringList(_recentKey, next.take(12).toList());
  }

  static Future<NamedOpponentStats?> getNamedOpponent(String name) async {
    final key = normalizeOpponentName(name);
    if (key.isEmpty) return null;
    final all = await _loadAll();
    return all[key];
  }

  /// Writes full opponent profile to storage (stats, rounds, beliefs, recent list).
  static Future<void> persistOpponentState({
    required String name,
    required NamedOpponentStats snapshot,
  }) async {
    final key = normalizeOpponentName(name);
    if (key.isEmpty) return;
    final all = await _loadAll();
    all[key] = snapshot;
    await _saveAll(all);
    await _touchRecentName(key);
  }

  /// Call after every completed round for a named opponent.
  static Future<void> recordRoundForNamedOpponent({
    required String name,
    required OpponentStyle style,
    required Outcome outcome,
    required int currentWinStreak,
    required Choice ourChoice,
    required Choice opponentChoice,
    required Map<String, double> styleBeliefs,
  }) async {
    final key = normalizeOpponentName(name);
    if (key.isEmpty) return;
    final all = await _loadAll();

    final prev = all[key];
    final prevStats = prev?.stats ?? NamedOpponentLifetimeStats.empty();
    final nextStats = prevStats.copyWith(
      roundWins: prevStats.roundWins + (outcome == Outcome.win ? 1 : 0),
      roundLosses: prevStats.roundLosses + (outcome == Outcome.lose ? 1 : 0),
      roundDraws: prevStats.roundDraws + (outcome == Outcome.draw ? 1 : 0),
      bestWinStreak: currentWinStreak > prevStats.bestWinStreak ? currentWinStreak : prevStats.bestWinStreak,
    );

    final prevRounds = prev?.recentRounds ?? const <Map<String, Object?>>[];
    final nextRounds = <Map<String, Object?>>[
      ...prevRounds,
      {
        'our': ourChoice.name,
        'opp': opponentChoice.name,
        'outcome': outcome.name,
      },
    ];
    final trimmed = nextRounds.length <= 20 ? nextRounds : nextRounds.sublist(nextRounds.length - 20);

    await persistOpponentState(
      name: key,
      snapshot: NamedOpponentStats(
        stats: nextStats,
        lastKnownStyle: style,
        recentRounds: trimmed,
        styleBeliefs: styleBeliefs,
      ),
    );
  }

  /// Call once when a First-to-5 tournament ends for a named opponent.
  static Future<void> recordMatchResult({
    required String name,
    required bool playerWon,
  }) async {
    final key = normalizeOpponentName(name);
    if (key.isEmpty) return;
    final all = await _loadAll();
    final prev = all[key];
    if (prev == null) return;

    final prevStats = prev.stats;
    final nextStats = prevStats.copyWith(
      matchWins: prevStats.matchWins + (playerWon ? 1 : 0),
      opponentMatchWins: prevStats.opponentMatchWins + (playerWon ? 0 : 1),
    );

    all[key] = NamedOpponentStats(
      stats: nextStats,
      lastKnownStyle: prev.lastKnownStyle,
      recentRounds: prev.recentRounds,
      styleBeliefs: prev.styleBeliefs,
    );
    await _saveAll(all);
    await _touchRecentName(key);
  }

  static Future<void> deleteOpponent(String name) async {
    final key = normalizeOpponentName(name);
    if (key.isEmpty) return;

    final all = await _loadAll();
    all.remove(key);
    await _saveAll(all);

    final prefs = await SharedPreferences.getInstance();
    final current = (prefs.getStringList(_recentKey) ?? []).where((n) => n.trim().isNotEmpty).toList();
    await prefs.setStringList(_recentKey, current.where((n) => n != key).toList());
  }
}

