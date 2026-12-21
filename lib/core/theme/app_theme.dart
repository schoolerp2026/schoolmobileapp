import 'package:flutter/material.dart';

/// One place for the app's look. Colours come from a single brand seed, so light and dark mode
/// stay consistent. Use `Theme.of(context).colorScheme` in screens, never hard-coded colours.
abstract final class AppTheme {
  /// Same teal as the web app's primary colour (`--accent-primary`).
  static const _brandSeed = Color(0xFF0D9488);

  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: _brandSeed, brightness: brightness),
      inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
    );
  }
}
