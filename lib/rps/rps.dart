enum Choice { rock, paper, scissors }

enum Outcome { win, lose, draw }

const rpsChoices = <Choice>[Choice.rock, Choice.paper, Choice.scissors];

const _beats = <Choice, Choice>{
  Choice.rock: Choice.scissors,
  Choice.paper: Choice.rock,
  Choice.scissors: Choice.paper,
};

Choice beats(Choice c) => _beats[c]!;

Choice losesTo(Choice c) =>
    _beats.entries.firstWhere((e) => e.value == c).key;

Outcome getOutcome({required Choice yours, required Choice opponent}) {
  if (yours == opponent) return Outcome.draw;
  return _beats[yours] == opponent ? Outcome.win : Outcome.lose;
}

String choiceEmoji(Choice c) => switch (c) {
      Choice.rock => '✊',
      Choice.paper => '✋',
      Choice.scissors => '✌️',
    };

String choiceLabel(Choice c) => switch (c) {
      Choice.rock => 'Rock',
      Choice.paper => 'Paper',
      Choice.scissors => 'Scissors',
    };

