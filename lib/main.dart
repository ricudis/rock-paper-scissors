import 'package:flutter/material.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';

import 'ui/game_page.dart';
import 'ui/rps_theme.dart';
import 'ui/setup_flow_page.dart';
import 'ui/splash_page.dart';

void main() {
  final widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);
  runApp(const RpsApp());
}

class RpsApp extends StatelessWidget {
  const RpsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: kAppName,
      theme: buildRpsTheme(),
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
  final _setupKey = GlobalKey<SetupFlowPageState>();
  bool _showSplash = true;

  @override
  void initState() {
    super.initState();
    // Native splash on Android 12+ is only a small circular icon; drop it once
    // Flutter can paint the full-screen splash.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      FlutterNativeSplash.remove();
    });
  }

  void _onSplashDone() {
    if (!_showSplash) return;
    setState(() => _showSplash = false);
  }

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
      return SplashPage(onDone: _onSplashDone);
    }
    return SetupFlowPage(key: _setupKey, onStart: _start);
  }
}
