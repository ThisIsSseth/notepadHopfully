// notepad_app — ThemeData definitions.
//
// Spec §13 M1: light + dark theme.
// Spec §13 M2: three themes — light, dark, sepia.
// Spec §4.2:   Persian script requires Vazirmatn; bundled fonts are configured
//              here so Material components inherit them.

import 'package:flutter/material.dart';

import 'fonts.dart';

// Spec §12.4: only regular + bold are bundled. Other weights are derived
// from FontWeight at runtime.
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

/// Spec §13 M2: third theme. Warm paper background, dark brown text. The
/// seedColor drives ColorScheme.fromSeed; we then override surface and
/// onSurface to the specific paper tones that fromSeed does not produce on
/// its own.
final ThemeData appSepiaTheme = ThemeData(
  useMaterial3: true,
  brightness: Brightness.light,
  fontFamily: _fontFamily,
  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xFFB5651D),
    brightness: Brightness.light,
  ).copyWith(
    surface: const Color(0xFFF4ECD8),
    onSurface: const Color(0xFF3A2E1F),
    surfaceContainerHighest: const Color(0xFFE8DCC0),
    outlineVariant: const Color(0xFFC8B89A),
  ),
  appBarTheme: const AppBarTheme(
    centerTitle: false,
    titleSpacing: 16,
    backgroundColor: Color(0xFFF4ECD8),
    foregroundColor: Color(0xFF3A2E1F),
  ),
  scaffoldBackgroundColor: const Color(0xFFF4ECD8),
  cardTheme: CardThemeData(
    elevation: 0,
    color: const Color(0xFFEFE6CE),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(
        color: const Color(0xFF3A2E1F).withValues(alpha: 0.12),
      ),
    ),
  ),
);
