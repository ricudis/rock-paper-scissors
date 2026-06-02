import 'package:flutter/material.dart';

import '../rps/named_opponents.dart';
import '../rps/profiles.dart';
import '../rps/settings.dart';
import '../rps/strategy.dart';

enum OpponentSelectionType { saved, newOpponent, anonymous }

class SetupFlowResult {
  final OpponentSelectionType selectionType;
  final String? savedName;
  final String opponentName; // empty for anonymous
  final OpponentGender gender;
  final RpsMode mode;
  final OpponentArchetype? archetypeGuess;
  final List<RoundRecord>? seedRounds;
  final Map<String, double>? seedBeliefs;

  const SetupFlowResult({
    required this.selectionType,
    required this.savedName,
    required this.opponentName,
    required this.gender,
    required this.mode,
    required this.archetypeGuess,
    required this.seedRounds,
    required this.seedBeliefs,
  });
}

class SetupFlowPage extends StatefulWidget {
  const SetupFlowPage({super.key, required this.onStart});

  final void Function(SetupFlowResult) onStart;

  @override
  State<SetupFlowPage> createState() => SetupFlowPageState();
}

class SetupFlowPageState extends State<SetupFlowPage> {
  late Future<RpsSettingsV2Snapshot?> _settings;
  late Future<List<String>> _recentNames;

  @override
  void initState() {
    super.initState();
    _reloadLists();
  }

  void reloadLists() {
    if (!mounted) return;
    _reloadLists();
    setState(() {});
  }

  void _reloadLists() {
    _settings = RpsSettingsV2.load();
    _recentNames = RpsNamedOpponents.getRecentNames();
  }

  Future<void> _startSaved(String name, RpsSettingsV2Snapshot? settings) async {
    final savedOpponent = await RpsNamedOpponents.getNamedOpponent(name);
    if (!mounted) return;

    // Saved opponent gender is authoritative and not editable.
    final gender = savedOpponent?.lastKnownStyle.gender ?? OpponentGender.female;
    final archetypeGuess = savedOpponent?.lastKnownStyle.archetype;
    final seedRounds = savedOpponent?.recentRounds.map(roundRecordFromJson).whereType<RoundRecord>().toList(growable: false);
    final seedBeliefs = savedOpponent?.styleBeliefs;

    final mode = await _dialogPickMode(context: context, initial: settings?.mode ?? RpsMode.endless);
    if (!mounted || mode == null) return;

    await RpsSettingsV2.save(
      selectionType: SetupSelectionType.saved,
      savedName: name,
      newNameHint: name,
      gender: gender,
      mode: mode,
    );

    widget.onStart(
      SetupFlowResult(
        selectionType: OpponentSelectionType.saved,
        savedName: name,
        opponentName: name,
        gender: gender,
        mode: mode,
        archetypeGuess: archetypeGuess,
        seedRounds: seedRounds,
        seedBeliefs: seedBeliefs,
      ),
    );
  }

  Future<void> _startAnonymous(RpsSettingsV2Snapshot? settings) async {
    final gender = await _dialogPickGender(context: context, initial: settings?.gender ?? OpponentGender.female);
    if (!mounted || gender == null) return;

    final mode = await _dialogPickMode(context: context, initial: settings?.mode ?? RpsMode.endless);
    if (!mounted || mode == null) return;

    await RpsSettingsV2.save(
      selectionType: SetupSelectionType.anonymous,
      savedName: null,
      newNameHint: '',
      gender: gender,
      mode: mode,
    );

    widget.onStart(
      SetupFlowResult(
        selectionType: OpponentSelectionType.anonymous,
        savedName: null,
        opponentName: '',
        gender: gender,
        mode: mode,
        archetypeGuess: null,
        seedRounds: null,
        seedBeliefs: null,
      ),
    );
  }

  Future<void> _startNew(RpsSettingsV2Snapshot? settings) async {
    final gender = await _dialogPickGender(context: context, initial: settings?.gender ?? OpponentGender.female);
    if (!mounted || gender == null) return;

    final nameInput = await _dialogPickOpponentName(context: context, initialName: settings?.newNameHint ?? '');
    if (!mounted || nameInput == null) return;

    final opponentName = normalizeOpponentName(nameInput);
    if (opponentName.isEmpty) return;

    String? savedName = opponentName;
    OpponentGender effectiveGender = gender;
    OpponentArchetype? archetypeGuess;
    List<RoundRecord>? seedRounds;
    Map<String, double>? seedBeliefs;
    var selectionType = OpponentSelectionType.newOpponent;

    final existing = await RpsNamedOpponents.getNamedOpponent(opponentName);
    if (!mounted) return;
    if (existing != null) {
      // Name already exists: treat as selecting the saved opponent (locked gender).
      effectiveGender = existing.lastKnownStyle.gender;
      archetypeGuess = existing.lastKnownStyle.archetype;
      seedRounds = existing.recentRounds.map(roundRecordFromJson).whereType<RoundRecord>().toList(growable: false);
      seedBeliefs = existing.styleBeliefs;
      selectionType = OpponentSelectionType.saved;
    }

    final mode = await _dialogPickMode(context: context, initial: settings?.mode ?? RpsMode.endless);
    if (!mounted || mode == null) return;

    await RpsSettingsV2.save(
      selectionType: switch (selectionType) {
        OpponentSelectionType.saved => SetupSelectionType.saved,
        OpponentSelectionType.newOpponent => SetupSelectionType.newOpponent,
        OpponentSelectionType.anonymous => SetupSelectionType.anonymous,
      },
      savedName: savedName,
      newNameHint: opponentName,
      gender: effectiveGender,
      mode: mode,
    );

    widget.onStart(
      SetupFlowResult(
        selectionType: selectionType,
        savedName: savedName,
        opponentName: opponentName,
        gender: effectiveGender,
        mode: mode,
        archetypeGuess: archetypeGuess,
        seedRounds: seedRounds,
        seedBeliefs: seedBeliefs,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A3A5C),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A3A5C),
        foregroundColor: const Color(0xFFF0F9FF),
        title: const Text('RPS'),
      ),
      body: SafeArea(
        child: FutureBuilder(
          future: Future.wait([_settings, _recentNames]),
          builder: (context, snapshot) {
            final settings = snapshot.hasData ? snapshot.data![0] as RpsSettingsV2Snapshot? : null;
            final names = snapshot.hasData ? snapshot.data![1] as List<String> : const <String>[];

            return Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                const Text(
                  'Choose opponent',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Color(0xFFF0F9FF)),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Pick someone you’ve played before, or start fresh.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFFBAE6FD)),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: names.isEmpty
                      ? const Center(
                          child: Text(
                            'No saved opponents yet.',
                            style: TextStyle(color: Color(0xFF93C5FD)),
                          ),
                        )
                      : ListView.separated(
                          itemCount: names.length,
                          separatorBuilder: (context, index) => const SizedBox(height: 10),
                          itemBuilder: (context, idx) {
                            final n = names[idx];
                            return FutureBuilder(
                              future: RpsNamedOpponents.getNamedOpponent(n),
                              builder: (context, oppSnap) {
                                final opp = oppSnap.data;
                                final subtitle = opp == null
                                    ? ''
                                    : 'Record: ${opp.stats.wins}-${opp.stats.losses} · Last read: ${archetypeLabel[opp.lastKnownStyle.archetype]}';
                                return Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF0369A1),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: const Color(0xFF38BDF8), width: 2),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: InkWell(
                                          onTap: () => _startSaved(n, settings),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                n,
                                                style: const TextStyle(
                                                  color: Color(0xFF6EE7B7),
                                                  fontSize: 18,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              if (subtitle.isNotEmpty) ...[
                                                const SizedBox(height: 6),
                                                Text(
                                                  subtitle,
                                                  style: const TextStyle(color: Color(0xFFE0F2FE), fontSize: 13),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Delete',
                                        onPressed: () async {
                                          final confirm = await showDialog<bool>(
                                            context: context,
                                            builder: (context) => AlertDialog(
                                              title: const Text('Delete opponent?'),
                                              content: Text('This will remove "$n" and its local history.'),
                                              actions: [
                                                TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
                                                TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Delete')),
                                              ],
                                            ),
                                          );
                                          if (confirm != true || !mounted) return;
                                          await RpsNamedOpponents.deleteOpponent(n);
                                          if (!mounted) return;
                                          setState(() {
                                            _recentNames = RpsNamedOpponents.getRecentNames();
                                          });
                                        },
                                        icon: const Icon(Icons.delete_outline, color: Color(0xFFE0F2FE)),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            );
                          },
                        ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => _startNew(settings),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0EA5E9),
                          foregroundColor: const Color(0xFFF0F9FF),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: const Text('New opponent', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _startAnonymous(settings),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFF0F9FF),
                          side: const BorderSide(color: Color(0xFF38BDF8), width: 2),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: const Text('Anonymous', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

Future<OpponentGender?> _dialogPickGender({required BuildContext context, required OpponentGender initial}) {
  return showDialog<OpponentGender>(
    context: context,
    barrierDismissible: true,
    builder: (context) => AlertDialog(
      title: const Text('Opponent gender'),
      content: Row(
        children: [
          Expanded(
            child: _choiceButton(
              label: 'Male',
              selected: initial == OpponentGender.male,
              onTap: () => Navigator.of(context).pop(OpponentGender.male),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _choiceButton(
              label: 'Female',
              selected: initial == OpponentGender.female,
              onTap: () => Navigator.of(context).pop(OpponentGender.female),
            ),
          ),
        ],
      ),
    ),
  );
}

Future<RpsMode?> _dialogPickMode({required BuildContext context, required RpsMode initial}) {
  return showDialog<RpsMode>(
    context: context,
    barrierDismissible: true,
    builder: (context) => AlertDialog(
      title: const Text('Mode'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _choiceButton(
            label: 'Endless',
            selected: initial == RpsMode.endless,
            onTap: () => Navigator.of(context).pop(RpsMode.endless),
          ),
          const SizedBox(height: 12),
          _choiceButton(
            label: 'First to 5',
            selected: initial == RpsMode.firstTo5,
            onTap: () => Navigator.of(context).pop(RpsMode.firstTo5),
          ),
        ],
      ),
    ),
  );
}

Widget _choiceButton({
  required String label,
  required bool selected,
  required VoidCallback onTap,
}) {
  return InkWell(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
      decoration: BoxDecoration(
        color: selected ? const Color(0xFF0F4A66) : const Color(0xFF0B3B52),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF38BDF8), width: 2),
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Color(0xFFE0F2FE),
          fontWeight: FontWeight.bold,
        ),
      ),
    ),
  );
}

Future<String?> _dialogPickOpponentName({required BuildContext context, required String initialName}) {
  return showDialog<String>(
    context: context,
    barrierDismissible: true,
    builder: (context) {
      final controller = TextEditingController(text: initialName);

      void submit() {
        final name = normalizeOpponentName(controller.text);
        if (name.isEmpty) return;
        Navigator.of(context).pop(name);
      }

      return AlertDialog(
        title: const Text('Opponent name'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: controller,
              decoration: const InputDecoration(labelText: 'Name'),
              textCapitalization: TextCapitalization.words,
              autofocus: true,
              onSubmitted: (_) => submit(),
            ),
            const SizedBox(height: 16),
            _choiceButton(
              label: 'Start',
              selected: initialName.trim().isNotEmpty,
              onTap: submit,
            ),
          ],
        ),
      );
    },
  );
}

