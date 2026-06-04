import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Splash artwork path for the current platform.
String get kSplashAssetPath =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.macOS
        ? 'assets/splash/rps-postapocalyptic.png'
        : 'assets/splash/rps.png';

/// How long the full-screen splash stays visible after Flutter loads.
const kSplashDisplayDuration = Duration(milliseconds: 2200);

/// Full-screen splash shown after the native launch screen is removed.
///
/// Android 12+ only supports a small circular icon in the native splash API;
/// this page keeps the full artwork visible for [kSplashDisplayDuration].
class SplashPage extends StatefulWidget {
  const SplashPage({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  Timer? _timer;
  bool _done = false;

  void _finish() {
    if (_done) return;
    _done = true;
    _timer?.cancel();
    widget.onDone();
  }

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _timer = Timer(kSplashDisplayDuration, _finish);
  }

  @override
  void dispose() {
    _timer?.cancel();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black,
      child: GestureDetector(
        onTap: _finish,
        behavior: HitTestBehavior.opaque,
        child: Image.asset(
          kSplashAssetPath,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
        ),
      ),
    );
  }
}
