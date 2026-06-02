import 'package:flutter/material.dart';

const kAppName = 'Rock Paper Scissors';

abstract final class RpsColors {
  static const scaffold = Color(0xFF1A3A5C);
  static const card = Color(0xFF0369A1);
  static const choiceFill = Color(0xFF0B3B52);
  static const choiceSelected = Color(0xFF0F4A66);
  static const accentBorder = Color(0xFF38BDF8);
  static const accentBorderFocused = Color(0xFF7DD3FC);
  static const primaryText = Color(0xFFF0F9FF);
  static const secondaryText = Color(0xFFBAE6FD);
  static const bodyText = Color(0xFFE0F2FE);
  static const mutedText = Color(0xFF93C5FD);
  static const primaryButton = Color(0xFF0EA5E9);
  static const nameHighlight = Color(0xFF6EE7B7);
  static const win = Color(0xFF6EE7B7);
  static const lose = Color(0xFFFDA4AF);
  static const draw = Color(0xFFBAE6FD);
}

ThemeData buildRpsTheme() {
  const borderRadius = BorderRadius.all(Radius.circular(12));

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: ColorScheme.fromSeed(
      seedColor: RpsColors.primaryButton,
      brightness: Brightness.dark,
      surface: RpsColors.scaffold,
    ),
    scaffoldBackgroundColor: RpsColors.scaffold,
    appBarTheme: const AppBarTheme(
      backgroundColor: RpsColors.scaffold,
      foregroundColor: RpsColors.primaryText,
      titleTextStyle: TextStyle(
        color: RpsColors.primaryText,
        fontSize: 17,
        fontWeight: FontWeight.w600,
      ),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: RpsColors.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: borderRadius,
        side: BorderSide(color: RpsColors.accentBorder, width: 2),
      ),
      titleTextStyle: TextStyle(
        color: RpsColors.primaryText,
        fontSize: 20,
        fontWeight: FontWeight.bold,
      ),
      contentTextStyle: TextStyle(color: RpsColors.bodyText),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: RpsColors.secondaryText),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: RpsColors.primaryButton,
        foregroundColor: RpsColors.primaryText,
        padding: const EdgeInsets.symmetric(vertical: 14),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: RpsColors.primaryText,
        side: const BorderSide(color: RpsColors.accentBorder, width: 2),
        padding: const EdgeInsets.symmetric(vertical: 14),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      labelStyle: const TextStyle(color: RpsColors.secondaryText),
      hintStyle: const TextStyle(color: RpsColors.mutedText),
      filled: true,
      fillColor: RpsColors.choiceFill,
      border: OutlineInputBorder(borderRadius: borderRadius),
      enabledBorder: OutlineInputBorder(
        borderRadius: borderRadius,
        borderSide: const BorderSide(color: RpsColors.accentBorder, width: 2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: borderRadius,
        borderSide: const BorderSide(color: RpsColors.accentBorderFocused, width: 2),
      ),
    ),
    textTheme: const TextTheme(
      bodyLarge: TextStyle(color: RpsColors.bodyText),
      bodyMedium: TextStyle(color: RpsColors.bodyText),
    ),
  );
}
