import 'package:flutter/material.dart';

import 'ui/game_page.dart';
import 'ui/setup_page.dart';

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
  void _start(SetupResult result) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => GamePage(gender: result.gender, archetype: result.archetype, mode: result.mode),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SetupPage(onStart: _start);
}
