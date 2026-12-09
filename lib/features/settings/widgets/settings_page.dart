// notepad_app — settings page.
//
// Spec §7.2:   features/settings/widgets/settings_page.dart.
// Spec §13 M1: light + dark theme.
// Spec §13 M2: three themes (light/dark/sepia) + font selection from a
//              curated list (Vazirmatn, Inter, JetBrains Mono, system default,
//              and Auto-by-direction).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/theme_controller.dart';
import '../providers/settings_providers.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final editorFont = ref.watch(defaultEditorFontProvider);
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Appearance', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: AppThemeMode.values
                .map(
                  (mode) => RadioListTile<AppThemeMode>(
                    value: mode,
                    groupValue: themeMode,
                    onChanged: (value) {
                      if (value != null) {
                        ref.read(themeModeProvider.notifier).set(value);
                      }
                    },
                    title: Text(_labelForThemeMode(mode)),
                  ),
                )
                .toList(),
          ),
        ),
        const SizedBox(height: 24),
        Text('Editor font', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: EditorFontOption.all
                .map(
                  (option) => RadioListTile<EditorFontOption>(
                    value: option,
                    groupValue: editorFont,
                    onChanged: (value) {
                      if (value != null) {
                        ref
                            .read(defaultEditorFontProvider.notifier)
                            .set(value);
                      }
                    },
                    title: Text(option.label),
                  ),
                )
                .toList(),
          ),
        ),
        const SizedBox(height: 32),
        Text('About', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.info_outline),
                title: const Text('notepad_app'),
                subtitle: const Text('v0.2.0+1 · M1 + M2'),
              ),
              ListTile(
                leading: const Icon(Icons.description_outlined),
                title: const Text('Specification'),
                subtitle: const Text(
                  'Architecture and milestone plan live in '
                  'notepad-app-technical-specification-v1.2.md',
                ),
              ),
              ListTile(
                leading: const Icon(Icons.cloud_off_outlined),
                title: const Text('Sync status'),
                subtitle: const Text(
                  'Local-only. Cloud sync is out of v1 scope (spec §8.4, §16).',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Spec §10.1 risk matrix + §13 M1 communication: warn the user that
        // data is device-local and is lost on uninstall with no export.
        Card(
          color: theme.colorScheme.errorContainer.withValues(alpha: 0.3),
          child: const ListTile(
            leading: Icon(Icons.warning_amber_outlined),
            title: Text('Your notes live on this device only'),
            subtitle: Text(
              'Uninstalling the app removes all data. Back up to a ZIP '
              'before uninstalling (M3 will add this).',
            ),
          ),
        ),
      ],
    );
  }

  static String _labelForThemeMode(AppThemeMode mode) => switch (mode) {
        AppThemeMode.system => 'Follow system',
        AppThemeMode.light => 'Light',
        AppThemeMode.dark => 'Dark',
        AppThemeMode.sepia => 'Sepia',
      };
}
