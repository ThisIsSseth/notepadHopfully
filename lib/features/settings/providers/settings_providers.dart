// notepad_app — settings providers.
//
// Spec §7.2: features/settings/providers/settings_providers.dart.
//
// M1: theme-mode provider (re-exported from app/theme/).
// M2: default editor font family preference. M3 will add backup/restore
// triggers here.

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../app/theme/theme_controller.dart' show themeModeProvider;

export '../../../app/theme/theme_controller.dart' show themeModeProvider, AppThemeMode;

const _fontPrefKey = 'notepad.pref.default_editor_font';

/// Spec §13 M2 common task: "Font selection from a curated list (Vazirmatn,
/// Inter, JetBrains Mono, system default)."
///
/// Null means "auto" — the editor picks based on the note's text_direction
/// (Vazirmatn for RTL, Inter for LTR). Any non-null value overrides that
/// per-note heuristic at the app level.
@immutable
class EditorFontOption {
  const EditorFontOption._(this.label, this.family);
  final String label;
  final String? family;

  static const auto = EditorFontOption._('Auto (by direction)', null);
  static const vazirmatn = EditorFontOption._('Vazirmatn (Persian)', 'Vazirmatn');
  static const inter = EditorFontOption._('Inter (Latin)', 'Inter');
  static const mono = EditorFontOption._('JetBrains Mono', 'JetBrains Mono');
  static const system = EditorFontOption._('System default', '');

  static const List<EditorFontOption> all = [
    auto,
    vazirmatn,
    inter,
    mono,
    system,
  ];
}

final class EditorFontNotifier extends Notifier<EditorFontOption> {
  SharedPreferences? _prefs;

  @override
  EditorFontOption build() {
    _loadFromPrefs();
    return EditorFontOption.auto;
  }

  Future<void> _loadFromPrefs() async {
    _prefs = await SharedPreferences.getInstance();
    final label = _prefs?.getString(_fontPrefKey);
    if (label != null) {
      final match = EditorFontOption.all.firstWhere(
        (o) => o.label == label,
        orElse: () => EditorFontOption.auto,
      );
      state = match;
    }
  }

  Future<void> set(EditorFontOption option) async {
    state = option;
    _prefs ??= await SharedPreferences.getInstance();
    await _prefs!.setString(_fontPrefKey, option.label);
  }
}

final defaultEditorFontProvider =
    NotifierProvider<EditorFontNotifier, EditorFontOption>(EditorFontNotifier.new);
