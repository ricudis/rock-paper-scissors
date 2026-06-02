import 'rps.dart';

enum RpsMode { endless, firstTo5 }

enum OpponentGender { male, female }

enum OpponentArchetype { aggressive, copycat, chaotic, analyst }

class OpponentStyle {
  final OpponentGender gender;
  final OpponentArchetype archetype;

  const OpponentStyle({required this.gender, required this.archetype});

  String get key => '${gender.name}:${archetype.name}';
}

const archetypeLabel = <OpponentArchetype, String>{
  OpponentArchetype.aggressive: 'Aggressive',
  OpponentArchetype.copycat: 'Copycat',
  OpponentArchetype.chaotic: 'Chaotic',
  OpponentArchetype.analyst: 'Analyst',
};

const archetypeSubtitle = <OpponentArchetype, String>{
  OpponentArchetype.aggressive: 'Presses rock and repeats after wins',
  OpponentArchetype.copycat: 'Likes to mirror what worked',
  OpponentArchetype.chaotic: 'Hard to read — more random',
  OpponentArchetype.analyst: 'Adjusts based on your streak',
};

List<OpponentStyle> allStyles() => [
      for (final g in OpponentGender.values)
        for (final a in OpponentArchetype.values)
          OpponentStyle(gender: g, archetype: a),
    ];

typedef ChoiceWeights = Map<Choice, double>;

