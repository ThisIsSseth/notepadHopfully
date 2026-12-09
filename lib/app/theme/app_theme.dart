// notepad_app — ThemeData definitions.
//
// Spec §13 M1: "Basic theme: one light, one dark, no customization yet."
// Spec §4.2:   Persian script requires Vazirmatn; bundled fonts are configured
//              here so Material components inherit them.

import 'package:flutter/material.dart';

import 'fonts.dart';

// Spec §12.4: only regular + bold are bundled. Map named FontWeights to those
// two files via the fontWeight → file mapping declared in pubspec.yaml.
const _fontFamily = AppFonts.latin;

final ThemeData appLightTheme = ThemeData(
  useMaterial3: true,
  brightness: Brightness.light,
  fontFamily: _fontFamily,
  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xFF1F6FEB),
    brightness: Brightness.light,
  ),
  appBarTheme: const AppBarTheme(
    centerTitle: false,
    titleSpacing: 16,
  ),
  // M1 only needs list + editor scaffolds; card styling stays close to defaults.
  cardTheme: CardThemeData(
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(
        color: Colors.black.withValues(alpha: 0.08),
      ),
    ),
  ),
);

final ThemeData appDarkTheme = ThemeData(
  useMaterial3: true,
  brightness: Brightness.dark,
  fontFamily: _fontFamily,
  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xFF1F6FEB),
    brightness: Brightness.dark,
  ),
  appBarTheme: const AppBarTheme(
    centerTitle: false,
    titleSpacing: 16,
  ),
  cardTheme: CardThemeData(
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(
        color: Colors.white.withValues(alpha: 0.10),
      ),
    ),
  ),
);

// Spec §13 M2 will add a third (sepia) theme here. M1 stops at light/dark per
// the spec's M1 exit criteria ("change theme" — singular switch).
