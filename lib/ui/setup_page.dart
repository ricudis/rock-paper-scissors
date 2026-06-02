import 'package:flutter/material.dart';

import '../rps/local_stats.dart';
import '../rps/named_opponents.dart';
import '../rps/profiles.dart';
import '../rps/settings.dart';

class SetupResult {
  final OpponentGender gender;
  final OpponentArchetype archetype;
  final RpsMode mode;
  final String opponentName;

  const SetupResult({
    required this.gender,
    required this.archetype,
    required this.mode,
    required this.opponentName,
  });
}

class SetupPage extends StatefulWidget {
  const SetupPage({
    super.key,
    required this.onStart,
    this.initialGender,
    this.initialMode,
    this.initialArchetype,
    this.initialOpponentName,
  });

  final void Function(SetupResult) onStart;
  final OpponentGender? initialGender;
  final RpsMode? initialMode;
  final OpponentArchetype? initialArchetype;
  final String? initialOpponentName;

  @override
  State<SetupPage> createState() => _SetupPageState();
}

class _SetupPageState extends State<SetupPage> {
  late OpponentGender gender;
  late RpsMode mode;
  late TextEditingController nameController;
  final FocusNode nameFocus = FocusNode();
  List<String> recentNames = const [];

  @override
  void initState() {
    super.initState();
    gender = widget.initialGender ?? OpponentGender.female;
    mode = widget.initialMode ?? RpsMode.endless;
    nameController = TextEditingController(text: widget.initialOpponentName ?? '');
    _loadRecent();
  }

  @override
  void dispose() {
    nameController.dispose();
    nameFocus.dispose();
    super.dispose();
  }

  Future<void> _loadRecent() async {
    final names = await RpsNamedOpponents.getRecentNames();
    if (!mounted) return;
    setState(() => recentNames = names);
  }

  void _startWith(OpponentArchetype archetype) async {
    final opponentName = normalizeOpponentName(nameController.text);
    await RpsSettings.saveSetup(
      gender: gender,
      mode: mode,
      archetype: archetype,
      opponentName: opponentName,
    );

    widget.onStart(
      SetupResult(
        gender: gender,
        archetype: archetype,
        mode: mode,
        opponentName: opponentName,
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
        title: const Text('Rock Paper Scissors Setup'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
            const Text(
              'Who are you playing?',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Color(0xFFF0F9FF)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'Pick their style — we’ll adapt if you’re unsure',
              style: TextStyle(fontSize: 16, color: Color(0xFFBAE6FD)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: nameController,
              focusNode: nameFocus,
              textInputAction: TextInputAction.done,
              style: const TextStyle(color: Color(0xFFF0F9FF)),
              decoration: InputDecoration(
                labelText: 'Opponent name (optional)',
                labelStyle: const TextStyle(color: Color(0xFFBAE6FD)),
                hintText: 'e.g. Alex',
                hintStyle: const TextStyle(color: Color(0xFF93C5FD)),
                filled: true,
                fillColor: const Color(0xFF0B3B52),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF38BDF8), width: 2),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF7DD3FC), width: 2),
                ),
              ),
              onEditingComplete: () => nameFocus.unfocus(),
            ),
            if (recentNames.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final n in recentNames.take(8))
                    ActionChip(
                      label: Text(n),
                      onPressed: () {
                        setState(() => nameController.text = n);
                        nameFocus.unfocus();
                      },
                    ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _toggle(
                    'Male',
                    gender == OpponentGender.male,
                    () => setState(() => gender = OpponentGender.male),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _toggle(
                    'Female',
                    gender == OpponentGender.female,
                    () => setState(() => gender = OpponentGender.female),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _toggle('Endless', mode == RpsMode.endless, () => setState(() => mode = RpsMode.endless))),
                const SizedBox(width: 12),
                Expanded(child: _toggle('First to 5', mode == RpsMode.firstTo5, () => setState(() => mode = RpsMode.firstTo5))),
              ],
            ),
            const SizedBox(height: 16),
            const Text('Choose archetype', style: TextStyle(color: Color(0xFF93C5FD))),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.separated(
                itemCount: OpponentArchetype.values.length,
                separatorBuilder: (context, index) => const SizedBox(height: 10),
                itemBuilder: (context, idx) {
                  final a = OpponentArchetype.values[idx];
                  return FutureBuilder(
                    future: RpsLocalStats.getOpponentStats(OpponentStyle(gender: gender, archetype: a)),
                    builder: (context, snapshot) {
                      final stats = snapshot.data ?? RpsOpponentStats.empty();
                      final subtitle = '${archetypeSubtitle[a]}\nRecord: ${stats.wins}-${stats.losses}';
                      return _card(
                        title: archetypeLabel[a]!,
                        subtitle: subtitle,
                        onTap: () => _startWith(a),
                      );
                    },
                  );
                },
              ),
            ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _toggle(String text, bool selected, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF0F4A66) : const Color(0xFF0B3B52),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF38BDF8), width: 2),
        ),
        child: Text(text, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFE0F2FE), fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _card({required String title, required String subtitle, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF0369A1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF38BDF8), width: 2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(color: Color(0xFF6EE7B7), fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text(subtitle, style: const TextStyle(color: Color(0xFFE0F2FE), fontSize: 13)),
          ],
        ),
      ),
    );
  }
}

