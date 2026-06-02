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

  const SetupFlowResult({
    required this.selectionType,
    required this.savedName,
    required this.opponentName,
    required this.gender,
    required this.mode,
    required this.archetypeGuess,
    required this.seedRounds,
  });
}

class SetupFlowPage extends StatefulWidget {
  const SetupFlowPage({super.key, required this.onStart});

  final void Function(SetupFlowResult) onStart;

  @override
  State<SetupFlowPage> createState() => _SetupFlowPageState();
}

class _SetupFlowPageState extends State<SetupFlowPage> {
  bool started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!started) {
      started = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _runFlow());
    }
  }

  Future<void> _runFlow() async {
    final saved = await RpsSettingsV2.load();
    if (!mounted) return;

    final selection0 = await _dialogSelectOpponent(
      context: context,
      initialType: switch (saved?.selectionType) {
        SetupSelectionType.saved => OpponentSelectionType.saved,
        SetupSelectionType.newOpponent => OpponentSelectionType.newOpponent,
        SetupSelectionType.anonymous => OpponentSelectionType.anonymous,
        null => OpponentSelectionType.anonymous,
      },
      initialSavedName: saved?.savedName,
    );
    if (!mounted || selection0 == null) return;

    var selectionType = selection0.type;

    OpponentGender gender;
    String opponentName;
    String? savedName;

    if (selectionType == OpponentSelectionType.saved) {
      savedName = selection0.savedName!;
      final savedOpponent = await RpsNamedOpponents.getNamedOpponent(savedName);
      if (!mounted) return;
      // Per your decision: saved gender is authoritative and not editable.
      gender = savedOpponent?.lastKnownStyle.gender ?? OpponentGender.female;
      opponentName = savedName;
      final archetypeGuess = savedOpponent?.lastKnownStyle.archetype;
      final seedRounds = savedOpponent?.recentRounds.map(roundRecordFromJson).whereType<RoundRecord>().toList(growable: false);

      final mode = await _dialogPickMode(context: context, initial: saved?.mode ?? RpsMode.endless);
      if (!mounted || mode == null) return;

      await RpsSettingsV2.save(
        selectionType: SetupSelectionType.saved,
        savedName: savedName,
        newNameHint: opponentName,
        gender: gender,
        mode: mode,
      );

      widget.onStart(
        SetupFlowResult(
          selectionType: OpponentSelectionType.saved,
          savedName: savedName,
          opponentName: opponentName,
          gender: gender,
          mode: mode,
          archetypeGuess: archetypeGuess,
          seedRounds: seedRounds,
        ),
      );
      return;
    } else {
      savedName = null;
      final genderPicked = await _dialogPickGender(context: context, initial: saved?.gender ?? OpponentGender.female);
      if (!mounted || genderPicked == null) return;
      gender = genderPicked;

      if (selectionType == OpponentSelectionType.anonymous) {
        opponentName = '';
      } else {
        final save = await _dialogNewOpponentSave(context: context, initialName: saved?.newNameHint ?? '');
        if (!mounted || save == null) return;
        final maybeName = save.save ? normalizeOpponentName(save.name) : '';
        if (maybeName.isNotEmpty) {
          final existing = await RpsNamedOpponents.getNamedOpponent(maybeName);
          if (!mounted) return;
          if (existing != null) {
            // Name already exists: treat this as selecting the saved opponent.
            savedName = maybeName;
            opponentName = maybeName;
            gender = existing.lastKnownStyle.gender; // locked gender
            selectionType = OpponentSelectionType.saved;
          } else {
            opponentName = maybeName;
          }
        } else {
          opponentName = '';
        }
      }
    }

    final mode = await _dialogPickMode(context: context, initial: saved?.mode ?? RpsMode.endless);
    if (!mounted || mode == null) return;

    await RpsSettingsV2.save(
      selectionType: switch (selectionType) {
        OpponentSelectionType.saved => SetupSelectionType.saved,
        OpponentSelectionType.newOpponent => SetupSelectionType.newOpponent,
        OpponentSelectionType.anonymous => SetupSelectionType.anonymous,
      },
      savedName: savedName,
      newNameHint: opponentName,
      gender: gender,
      mode: mode,
    );

    widget.onStart(
      SetupFlowResult(
        selectionType: selectionType,
        savedName: savedName,
        opponentName: opponentName,
        gender: gender,
        mode: mode,
        archetypeGuess: null,
        seedRounds: null,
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
      body: const Center(
        child: Text(
          'Starting…',
          style: TextStyle(color: Color(0xFFBAE6FD)),
        ),
      ),
    );
  }
}

class _SelectionResult {
  final OpponentSelectionType type;
  final String? savedName;
  const _SelectionResult(this.type, this.savedName);
}

Future<_SelectionResult?> _dialogSelectOpponent({
  required BuildContext context,
  required OpponentSelectionType initialType,
  required String? initialSavedName,
}) async {
  return showDialog<_SelectionResult>(
    context: context,
    barrierDismissible: false,
    builder: (context) {
      OpponentSelectionType type = initialType;
      String? savedName = initialSavedName;

      return StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: const Text('Choose opponent'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownMenu<OpponentSelectionType>(
                  initialSelection: type,
                  label: const Text('Type'),
                  dropdownMenuEntries: const [
                    DropdownMenuEntry(value: OpponentSelectionType.saved, label: 'Saved opponent'),
                    DropdownMenuEntry(value: OpponentSelectionType.newOpponent, label: 'New opponent'),
                    DropdownMenuEntry(value: OpponentSelectionType.anonymous, label: 'Anonymous (no save)'),
                  ],
                  onSelected: (v) => setState(() => type = v ?? OpponentSelectionType.anonymous),
                ),
                if (type == OpponentSelectionType.saved)
                  FutureBuilder(
                    future: RpsNamedOpponents.getRecentNames(),
                    builder: (context, snapshot) {
                      final names = snapshot.data ?? const <String>[];
                      final initial =
                          (savedName != null && names.contains(savedName)) ? savedName : (names.isNotEmpty ? names.first : null);
                      return DropdownMenu<String>(
                        initialSelection: initial,
                        label: const Text('Select saved opponent'),
                        dropdownMenuEntries: [
                          for (final n in names) DropdownMenuEntry(value: n, label: n),
                        ],
                        onSelected: (v) => setState(() => savedName = v),
                      );
                    },
                  ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () {
                  if (type == OpponentSelectionType.saved && (savedName == null || savedName!.trim().isEmpty)) return;
                  Navigator.of(context).pop(_SelectionResult(type, savedName));
                },
                child: const Text('Continue'),
              ),
            ],
          );
        },
      );
    },
  );
}

Future<OpponentGender?> _dialogPickGender({required BuildContext context, required OpponentGender initial}) {
  return showDialog<OpponentGender>(
    context: context,
    barrierDismissible: false,
    builder: (context) {
      OpponentGender gender = initial;
      return StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Opponent gender'),
          content: DropdownMenu<OpponentGender>(
            initialSelection: gender,
            label: const Text('Gender'),
            dropdownMenuEntries: const [
              DropdownMenuEntry(value: OpponentGender.male, label: 'Male'),
              DropdownMenuEntry(value: OpponentGender.female, label: 'Female'),
            ],
            onSelected: (v) => setState(() => gender = v ?? OpponentGender.female),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.of(context).pop(gender), child: const Text('Continue')),
          ],
        ),
      );
    },
  );
}

Future<RpsMode?> _dialogPickMode({required BuildContext context, required RpsMode initial}) {
  return showDialog<RpsMode>(
    context: context,
    barrierDismissible: false,
    builder: (context) {
      RpsMode mode = initial;
      return StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Mode'),
          content: DropdownMenu<RpsMode>(
            initialSelection: mode,
            label: const Text('Mode'),
            dropdownMenuEntries: const [
              DropdownMenuEntry(value: RpsMode.endless, label: 'Endless'),
              DropdownMenuEntry(value: RpsMode.firstTo5, label: 'First to 5'),
            ],
            onSelected: (v) => setState(() => mode = v ?? RpsMode.endless),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.of(context).pop(mode), child: const Text('Continue')),
          ],
        ),
      );
    },
  );
}

class _NewSaveResult {
  final bool save;
  final String name;
  const _NewSaveResult({required this.save, required this.name});
}

Future<_NewSaveResult?> _dialogNewOpponentSave({required BuildContext context, required String initialName}) {
  return showDialog<_NewSaveResult>(
    context: context,
    barrierDismissible: false,
    builder: (context) {
      bool save = initialName.trim().isNotEmpty;
      final controller = TextEditingController(text: initialName);

      return StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Save opponent?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SwitchListTile(
                title: const Text('Save this opponent'),
                value: save,
                onChanged: (v) => setState(() => save = v),
              ),
              if (save)
                TextField(
                  controller: controller,
                  decoration: const InputDecoration(labelText: 'Name'),
                ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
            TextButton(
              onPressed: () {
                final name = normalizeOpponentName(controller.text);
                if (save && name.isEmpty) return;
                Navigator.of(context).pop(_NewSaveResult(save: save, name: name));
              },
              child: const Text('Continue'),
            ),
          ],
        ),
      );
    },
  );
}

