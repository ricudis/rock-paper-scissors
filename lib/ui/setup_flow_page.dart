import 'package:flutter/material.dart';

import '../rps/named_opponents.dart';
import 'rps_dialog.dart';
import 'rps_theme.dart';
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
      backgroundColor: RpsColors.scaffold,
      appBar: AppBar(
        title: const Text(kAppName),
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
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: RpsColors.primaryText),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Pick an opponent or start fresh',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: RpsColors.secondaryText),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: names.isEmpty
                      ? const Center(
                          child: Text(
                            'No saved opponents yet.',
                            style: TextStyle(color: RpsColors.mutedText),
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
                                    color: RpsColors.card,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: RpsColors.accentBorder, width: 2),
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
                                                  color: RpsColors.nameHighlight,
                                                  fontSize: 18,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              if (subtitle.isNotEmpty) ...[
                                                const SizedBox(height: 6),
                                                Text(
                                                  subtitle,
                                                  style: const TextStyle(color: RpsColors.bodyText, fontSize: 13),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Delete',
                                        onPressed: () async {
                                          final confirm = await showRpsDialog<bool>(
                                            context: context,
                                            child: RpsDialog(
                                              title: 'Delete opponent?',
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
                                        icon: const Icon(Icons.delete_outline, color: RpsColors.bodyText),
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
                        child: const Text('New opponent', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _startAnonymous(settings),
                        child: const Text('Anonymous', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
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
  return showRpsDialog<OpponentGender>(
    context: context,
    child: Builder(
      builder: (context) => RpsDialog(
        title: 'Select opponent gender',
        content: Row(
          children: [
            Expanded(
              child: RpsChoiceButton(
                label: 'Male',
                selected: initial == OpponentGender.male,
                onTap: () => Navigator.of(context).pop(OpponentGender.male),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: RpsChoiceButton(
                label: 'Female',
                selected: initial == OpponentGender.female,
                onTap: () => Navigator.of(context).pop(OpponentGender.female),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Future<RpsMode?> _dialogPickMode({required BuildContext context, required RpsMode initial}) {
  return showRpsDialog<RpsMode>(
    context: context,
    child: Builder(
      builder: (context) => RpsDialog(
        title: 'Select game mode',
        content: Row(
          children: [
            Expanded(
              child: RpsChoiceButton(
                label: 'Endless',
                selected: initial == RpsMode.endless,
                onTap: () => Navigator.of(context).pop(RpsMode.endless),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: RpsChoiceButton(
                label: 'First to 5',
                selected: initial == RpsMode.firstTo5,
                onTap: () => Navigator.of(context).pop(RpsMode.firstTo5),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Future<String?> _dialogPickOpponentName({required BuildContext context, required String initialName}) {
  return showRpsDialog<String>(
    context: context,
    child: Builder(
      builder: (context) {
        final controller = TextEditingController(text: initialName);

        void submit() {
          final name = normalizeOpponentName(controller.text);
          if (name.isEmpty) return;
          Navigator.of(context).pop(name);
        }

        return RpsDialog(
          title: 'Enter opponent name',
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: controller,
                style: const TextStyle(color: RpsColors.primaryText),
                decoration: const InputDecoration(labelText: 'Name'),
                textCapitalization: TextCapitalization.words,
                autofocus: true,
                onSubmitted: (_) => submit(),
              ),
              const SizedBox(height: 16),
              RpsChoiceButton(
                label: 'Start',
                selected: initialName.trim().isNotEmpty,
                onTap: submit,
              ),
            ],
          ),
        );
      },
    ),
  );
}

