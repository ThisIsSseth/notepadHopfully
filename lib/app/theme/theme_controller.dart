// notepad_app — theme controller.
//
// Spec §2.5:  Riverpod providers are the seam between presentation and state.
// Spec §7.2:  app/theme/theme_controller.dart holds a Riverpod provider for
//             theme state.
// Spec §13 M1: "Basic theme: one light, one dark, no customization yet."
//
// Persistence: shared_preferences (spec §14) remembers the choice between
// launches. The choice lives in `notepad_settings.pref_theme_mode`.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _prefKey = 'notepad.pref.theme_mode';

/// Reads the persisted theme mode on startup and exposes it as a Notifier so
/// the UI can both read and toggle it.
///
/// Hand-written `Notifier` (spec §3.3: code generation is optional).
final class ThemeModeNotifier extends Notifier<ThemeMode> {
  SharedPreferences? _prefs;

  @override
  ThemeMode build() {
    _loadFromPrefs();
    // Default while async load is in flight: follow the platform.
    return ThemeMode.system;
  }

  Future<void> _loadFromPrefs() async {
    _prefs = await SharedPreferences.getInstance();
    final name = _prefs?.getString(_prefKey);
    if (name != null) {
      final parsed = ThemeMode.values.firstWhere(
        (m) => m.name == name,
        orElse: () => ThemeMode.system,
      );
      state = parsed;
    }
  }

  Future<void> set(ThemeMode mode) async {
    state = mode;
    _prefs ??= await SharedPreferences.getInstance();
    await _prefs!.setString(_prefKey, mode.name);
  }
}

/// Consumed by NotepadApp (lib/app/app.dart).
final themeModeProvider =
    NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);
