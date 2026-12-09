// notepad_app — settings page.
//
// Spec §7.2:   features/settings/widgets/settings_page.dart.
// Spec §13 M1: "Basic theme: one light, one dark, no customization yet."
//
// The page is intentionally minimal for M1: a theme-mode selector and an
// "about" section pointing back to the spec. M3 will add backup / restore
// triggers here (spec §8.1 L1); M2 will add font-family selection and
// default text-direction preference (spec §13 M2 common tasks).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/theme_controller.dart';
import '../providers/settings_providers.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Appearance', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: ThemeMode.values
                .map(
                  (mode) => RadioListTile<ThemeMode>(
                    value: mode,
                    groupValue: themeMode,
                    onChanged: (value) {
                      if (value != null) {
                        ref.read(themeModeProvider.notifier).set(value);
                      }
                    },
                    title: Text(_labelFor(mode)),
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
                subtitle: const Text('v0.1.0+1 · M1 Foundation'),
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

  static String _labelFor(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.system:
        return 'Follow system';
      case ThemeMode.light:
        return 'Light';
      case ThemeMode.dark:
        return 'Dark';
    }
  }
}
