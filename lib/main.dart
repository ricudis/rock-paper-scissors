import 'package:flutter/material.dart';

import 'ui/game_page.dart';
import 'ui/splash_page.dart';
import 'ui/setup_flow_page.dart';

void main() {
  runApp(const RpsApp());
}

class RpsApp extends StatelessWidget {
  const RpsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RPS',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0EA5E9)),
        useMaterial3: true,
      ),
      home: const _Root(),
    );
  }
}

class _Root extends StatefulWidget {
  const _Root();

  @override
  State<_Root> createState() => _RootState();
}

class _RootState extends State<_Root> {
  bool _showSplash = true;
  final _setupKey = GlobalKey<SetupFlowPageState>();

  Future<void> _start(SetupFlowResult result) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => GamePage(
          gender: result.gender,
          mode: result.mode,
          opponentName: result.opponentName,
          archetypeGuess: result.archetypeGuess,
          seedRounds: result.seedRounds,
          seedBeliefs: result.seedBeliefs,
        ),
      ),
    );
    _setupKey.currentState?.reloadLists();
  }

  @override
  Widget build(BuildContext context) {
    if (_showSplash) {
      return SplashPage(
        onDone: () => setState(() => _showSplash = false),
      );
    }
    return SetupFlowPage(key: _setupKey, onStart: _start);
  }
}
