// notepad_app — theme controller.
//
// Spec §2.5:  Riverpod providers are the seam between presentation and state.
// Spec §7.2:  app/theme/theme_controller.dart holds a Riverpod provider for
//             theme state.
// Spec §13 M1: light + dark theme.
// Spec §13 M2: three themes — light, dark, sepia. ThemeMode (system/light/
//              dark/sepia) replaces Flutter's built-in ThemeMode enum because
//              Flutter's ThemeMode cannot represent sepia.
//
// Persistence: shared_preferences (spec §14) remembers the choice between
// launches. The choice lives in `notepad.pref.app_theme_mode`.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _prefKey = 'notepad.pref.app_theme_mode';

/// App-wide theme choice. Maps to (a) which ThemeData to pass as `theme` and
/// `darkTheme` and (b) which ThemeMode to pass as `themeMode` to
/// MaterialApp.router. See [AppThemeResolver].
enum AppThemeMode {
  system,
  light,
  dark,
  sepia,
}

/// Read by app.dart to turn an [AppThemeMode] into the three values
/// MaterialApp.router needs.
class AppThemeResolver {
  const AppThemeResolver._();

  /// Maps AppThemeMode to Flutter's ThemeMode. Sepia forces "light" so the
  /// `theme` (sepia) is used regardless of system theme.
  static ThemeMode flutterMode(AppThemeMode mode) => switch (mode) {
        AppThemeMode.system => ThemeMode.system,
        AppThemeMode.light => ThemeMode.light,
        AppThemeMode.dark => ThemeMode.dark,
        AppThemeMode.sepia => ThemeMode.light,
      };
}

final class ThemeModeNotifier extends Notifier<AppThemeMode> {
  SharedPreferences? _prefs;

  @override
  AppThemeMode build() {
    _loadFromPrefs();
    return AppThemeMode.system;
  }

  Future<void> _loadFromPrefs() async {
    _prefs = await SharedPreferences.getInstance();
    final name = _prefs?.getString(_prefKey);
    if (name != null) {
      final parsed = AppThemeMode.values.firstWhere(
        (m) => m.name == name,
        orElse: () => AppThemeMode.system,
      );
      state = parsed;
    }
  }

  Future<void> set(AppThemeMode mode) async {
    state = mode;
    _prefs ??= await SharedPreferences.getInstance();
    await _prefs!.setString(_prefKey, mode.name);
  }
}

/// Consumed by NotepadApp (lib/app/app.dart).
final themeModeProvider =
    NotifierProvider<ThemeModeNotifier, AppThemeMode>(ThemeModeNotifier.new);
