import 'dart:math';

import 'profiles.dart';
import 'rps.dart';

class RoundRecord {
  final Choice ourChoice;
  final Choice opponentChoice;
  final Outcome outcome;

  const RoundRecord({
    required this.ourChoice,
    required this.opponentChoice,
    required this.outcome,
  });
}

class RpsStrategyState {
  final OpponentGender gender;
  final OpponentArchetype? archetypeGuess;
  final List<RoundRecord> roundHistory;
  final Map<String, double> styleBeliefs;

  const RpsStrategyState({
    required this.gender,
    required this.archetypeGuess,
    required this.roundHistory,
    required this.styleBeliefs,
  });

  RpsStrategyState copyWith({
    List<RoundRecord>? roundHistory,
    Map<String, double>? styleBeliefs,
  }) =>
      RpsStrategyState(
        gender: gender,
        archetypeGuess: archetypeGuess,
        roundHistory: roundHistory ?? this.roundHistory,
        styleBeliefs: styleBeliefs ?? this.styleBeliefs,
      );
}

Map<String, double> _normalizeBeliefs(Map<String, double> b) {
  final sum = b.values.fold<double>(0, (s, v) => s + v);
  if (sum <= 0) return b;
  return {for (final e in b.entries) e.key: e.value / sum};
}

Choice _weightedChoice(Map<Choice, double> weights, Random rng) {
  final r = rng.nextDouble();
  double c = 0;
  for (final choice in rpsChoices) {
    c += weights[choice] ?? 0;
    if (r <= c) return choice;
  }
  return rpsChoices.last;
}

Map<Choice, double> _normalizeChoiceWeights(Map<Choice, double> w) {
  final sum = rpsChoices.fold<double>(0, (s, c) => s + (w[c] ?? 0));
  if (sum <= 0) return w;
  return {for (final c in rpsChoices) c: (w[c] ?? 0) / sum};
}

// Paper-inspired conditional-response (CR) model:
// after Win/Tie/Lose, opponent tends to stay or shift clockwise/counter-clockwise.
// See: Wang, Xu, Zhou 2014 (arXiv:1404.5199).
Choice _shiftClockwise(Choice c) => switch (c) {
      Choice.rock => Choice.scissors,
      Choice.scissors => Choice.paper,
      Choice.paper => Choice.rock,
    };

Choice _shiftCounterClockwise(Choice c) => switch (c) {
      Choice.rock => Choice.paper,
      Choice.paper => Choice.scissors,
      Choice.scissors => Choice.rock,
    };

typedef _CR = ({double stay, double clockwise, double counterClockwise});

const _CR _crAfterWin = (stay: 0.68, clockwise: 0.16, counterClockwise: 0.16);
const _CR _crAfterTie = (stay: 0.45, clockwise: 0.275, counterClockwise: 0.275);
const _CR _crAfterLose = (stay: 0.18, clockwise: 0.56, counterClockwise: 0.26);

const double _crBlend = 0.2;

Map<Choice, double> _predictOpponentMoveCR(RpsStrategyState state) {
  if (state.roundHistory.isEmpty) {
    return const {Choice.rock: 1 / 3, Choice.paper: 1 / 3, Choice.scissors: 1 / 3};
  }

  final last = state.roundHistory.last;
  final base = last.opponentChoice;
  final params = switch (last.outcome) {
    Outcome.win => _crAfterWin,
    Outcome.draw => _crAfterTie,
    Outcome.lose => _crAfterLose,
  };

  final w = <Choice, double>{
    base: params.stay,
    _shiftClockwise(base): params.clockwise,
    _shiftCounterClockwise(base): params.counterClockwise,
  };
  return _normalizeChoiceWeights(w);
}

Map<Choice, double> _baselineWeights(OpponentStyle style) {
  var w = <Choice, double>{Choice.rock: 0.37, Choice.paper: 0.33, Choice.scissors: 0.30};

  if (style.gender == OpponentGender.male) {
    w[Choice.rock] = w[Choice.rock]! + 0.08;
    w[Choice.paper] = w[Choice.paper]! - 0.04;
    w[Choice.scissors] = w[Choice.scissors]! - 0.04;
  }
  if (style.archetype == OpponentArchetype.aggressive) {
    w[Choice.rock] = w[Choice.rock]! + 0.08;
    w[Choice.paper] = w[Choice.paper]! - 0.04;
    w[Choice.scissors] = w[Choice.scissors]! - 0.04;
  }
  if (style.archetype == OpponentArchetype.chaotic) {
    w = {Choice.rock: 0.34, Choice.paper: 0.33, Choice.scissors: 0.33};
  }
  return _normalizeChoiceWeights(w);
}

Map<Choice, double> _multiplyWeights(Map<Choice, double> w, Map<Choice, double> factors) {
  final out = {...w};
  for (final c in rpsChoices) {
    final f = factors[c];
    if (f != null) out[c] = out[c]! * f;
  }
  return _normalizeChoiceWeights(out);
}

Choice _argmax(Map<Choice, double> w) {
  Choice best = Choice.rock;
  double bestVal = -1;
  for (final c in rpsChoices) {
    final v = w[c] ?? 0;
    if (v > bestVal) {
      bestVal = v;
      best = c;
    }
  }
  return best;
}

OpponentStyle? _styleFromKey(String key) {
  final parts = key.split(':');
  if (parts.length != 2) return null;
  final g = OpponentGender.values.where((e) => e.name == parts[0]).cast<OpponentGender?>().firstWhere((e) => e != null, orElse: () => null);
  final a = OpponentArchetype.values.where((e) => e.name == parts[1]).cast<OpponentArchetype?>().firstWhere((e) => e != null, orElse: () => null);
  if (g == null || a == null) return null;
  return OpponentStyle(gender: g, archetype: a);
}

/// Styles considered during play — locked to setup gender so readings never flip.
List<OpponentStyle> _candidateStyles(OpponentGender gender) =>
    allStyles().where((s) => s.gender == gender).toList();

/// Normalize a saved belief snapshot for the current session gender.
///
/// This lets us persist the current probability distribution for a named opponent
/// and resume it later, without letting beliefs drift across genders.
Map<String, double> normalizeSeedBeliefsForGender(
  OpponentGender gender,
  Map<String, double> raw,
) {
  // Start with a tiny epsilon so all archetypes remain representable.
  final out = <String, double>{for (final s in _candidateStyles(gender)) s.key: 1e-6};

  for (final e in raw.entries) {
    if (!out.containsKey(e.key)) continue;
    final v = e.value;
    if (v.isNaN || !v.isFinite) continue;
    out[e.key] = v < 0 ? 0 : v;
  }

  return _normalizeBeliefs(out);
}

RpsStrategyState createStrategyState({
  required OpponentGender gender,
  OpponentArchetype? archetypeGuess,
}) {
  final beliefs = <String, double>{};
  for (final s in _candidateStyles(gender)) {
    final sameArch = archetypeGuess != null && s.archetype == archetypeGuess ? 1.75 : 1.0;
    beliefs[s.key] = sameArch;
  }
  return RpsStrategyState(
    gender: gender,
    archetypeGuess: archetypeGuess,
    roundHistory: const [],
    styleBeliefs: _normalizeBeliefs(beliefs),
  );
}

Map<String, double> _priorBeliefs(OpponentGender gender, OpponentArchetype? archetypeGuess) {
  final beliefs = <String, double>{};
  for (final s in _candidateStyles(gender)) {
    final sameArch = archetypeGuess != null && s.archetype == archetypeGuess ? 1.75 : 1.0;
    beliefs[s.key] = sameArch;
  }
  return _normalizeBeliefs(beliefs);
}

const double _adaptivePriorMix = 0.035;

Map<Choice, double> _predictOpponentMoveForStyle(RpsStrategyState state, OpponentStyle style) {
  var weights = _baselineWeights(style);
  final history = state.roundHistory;

  if (history.isEmpty) {
    final opener = style.archetype == OpponentArchetype.aggressive
        ? 1.22
        : style.archetype == OpponentArchetype.chaotic
            ? 1.0
            : 1.15;
    return _multiplyWeights(weights, {Choice.rock: opener});
  }

  final last = history.last;
  final opponentLast = last.opponentChoice;
  final ourLast = last.ourChoice;

  if (style.archetype == OpponentArchetype.copycat) {
    weights = _multiplyWeights(weights, {ourLast: 1.35});
  }

  if (history.length >= 2) {
    final prev = history[history.length - 2];
    if (prev.opponentChoice == opponentLast) {
      final repeatPenalty = style.archetype == OpponentArchetype.aggressive
          ? 0.22
          : style.archetype == OpponentArchetype.chaotic
              ? 0.55
              : 0.15;
      final altBoost = style.archetype == OpponentArchetype.analyst ? 1.55 : 1.4;
      weights = _multiplyWeights(weights, {
        opponentLast: repeatPenalty,
        beats(opponentLast): altBoost,
        losesTo(opponentLast): altBoost,
      });
    }
  }

  if (last.outcome == Outcome.win) {
    final avoidLoss = style.archetype == OpponentArchetype.analyst ? 0.18 : 0.25;
    final pressWin = style.archetype == OpponentArchetype.aggressive ? 1.85 : 1.6;
    weights = _multiplyWeights(weights, {opponentLast: avoidLoss, ourLast: pressWin});
  } else if (last.outcome == Outcome.lose) {
    final chaseWin = style.archetype == OpponentArchetype.aggressive
        ? 2.45
        : style.archetype == OpponentArchetype.chaotic
            ? 1.4
            : 2.2;
    weights = _multiplyWeights(weights, {opponentLast: chaseWin});
  } else {
    weights = _multiplyWeights(weights, {opponentLast: 0.7, ourLast: 0.7});
  }

  return weights;
}

Map<Choice, double> predictOpponentMoveMixture(RpsStrategyState state) {
  final existing = <Choice, double>{Choice.rock: 0, Choice.paper: 0, Choice.scissors: 0};
  for (final e in state.styleBeliefs.entries) {
    if (e.value <= 0) continue;
    final style = _styleFromKey(e.key);
    if (style == null) continue;
    final pred = _predictOpponentMoveForStyle(state, style);
    for (final c in rpsChoices) {
      existing[c] = existing[c]! + (pred[c] ?? 0) * e.value;
    }
  }
  final existingNorm = _normalizeChoiceWeights(existing);
  final cr = _predictOpponentMoveCR(state);
  final blended = <Choice, double>{
    for (final c in rpsChoices)
      c: (1 - _crBlend) * (existingNorm[c] ?? 0) + _crBlend * (cr[c] ?? 0),
  };
  return _normalizeChoiceWeights(blended);
}

Choice chooseStrategicMove(RpsStrategyState state, Random rng) {
  if (state.roundHistory.isEmpty) {
    final prediction = predictOpponentMoveMixture(state);
    final strategic = <Choice, double>{Choice.rock: 0, Choice.paper: 0, Choice.scissors: 0};
    for (final opp in rpsChoices) {
      strategic[beats(opp)] = strategic[beats(opp)]! + (prediction[opp] ?? 0);
    }
    final s = _normalizeChoiceWeights(strategic);
    const blend = 0.7;
    final uniform = 1 / rpsChoices.length;
    final blended = <Choice, double>{
      for (final c in rpsChoices) c: (s[c] ?? 0) * blend + uniform * (1 - blend)
    };
    return _weightedChoice(_normalizeChoiceWeights(blended), rng);
  }

  final prediction = predictOpponentMoveMixture(state);
  final history = state.roundHistory;
  final last = history.last;

  if (history.length >= 2) {
    final prev = history[history.length - 2];
    if (prev.opponentChoice == last.opponentChoice) {
      return losesTo(last.opponentChoice);
    }
  }

  if (last.outcome == Outcome.win) {
    return beats(last.ourChoice);
  }

  if (last.outcome == Outcome.lose) {
    return beats(last.opponentChoice);
  }

  return beats(_argmax(prediction));
}

RpsStrategyState recordRound(RpsStrategyState state, RoundRecord record) {
  final updated = {...state.styleBeliefs};
  for (final k in updated.keys.toList()) {
    final style = _styleFromKey(k);
    if (style == null) continue;
    final pred = _predictOpponentMoveForStyle(state, style);
    final likelihood = max(0.03, pred[record.opponentChoice] ?? 0);
    updated[k] = updated[k]! * likelihood;
  }
  // Adaptive: mix posterior slightly back toward prior so the model can recover
  // if the opponent changes style mid-session.
  var posterior = _normalizeBeliefs(updated);
  final prior = _priorBeliefs(state.gender, state.archetypeGuess);
  final mixed = <String, double>{};
  for (final k in posterior.keys) {
    mixed[k] = posterior[k]! * (1 - _adaptivePriorMix) + (prior[k] ?? 0) * _adaptivePriorMix;
  }
  return state.copyWith(
    roundHistory: [...state.roundHistory, record],
    styleBeliefs: _normalizeBeliefs(mixed),
  );
}

({OpponentStyle style, double confidence})? topInferredStyle(RpsStrategyState state) {
  String? bestKey;
  double best = -1;
  for (final e in state.styleBeliefs.entries) {
    final style = _styleFromKey(e.key);
    if (style == null || style.gender != state.gender) continue;
    if (e.value > best) {
      best = e.value;
      bestKey = e.key;
    }
  }
  if (bestKey == null) return null;
  final style = _styleFromKey(bestKey);
  if (style == null) return null;
  return (style: style, confidence: best);
}

String strategyHint(RpsStrategyState state) {
  final top = topInferredStyle(state);
  if (top == null) return 'We’re tracking patterns and countering the most likely move.';

  final last = state.roundHistory.isEmpty ? null : state.roundHistory.last;
  final style = top.style;

  if (last == null) {
    return style.archetype == OpponentArchetype.aggressive
        ? 'Openings often start with rock — we counter that.'
        : 'We start by countering common openings.';
  }

  return switch (style.archetype) {
    OpponentArchetype.copycat => 'They may mirror what worked — we counter the mirror.',
    OpponentArchetype.aggressive => 'They may press rock or repeat after wins — we counter the press.',
    OpponentArchetype.chaotic => 'They look more random — we play the highest-win counter.',
    OpponentArchetype.analyst => last.outcome == Outcome.lose
        ? 'They may chase the win after a loss — we counter the chase.'
        : last.outcome == Outcome.win
            ? 'They may avoid the losing move — we counter the adjustment.'
            : 'We’re tracking patterns and countering the most likely move.',
  };
}

// Test surface for strategy_cr_test.dart (CR model is private above).
Choice crShiftClockwise(Choice c) => _shiftClockwise(c);
Choice crShiftCounterClockwise(Choice c) => _shiftCounterClockwise(c);
Map<Choice, double> crPredictOpponentMove(RpsStrategyState state) =>
    _predictOpponentMoveCR(state);

