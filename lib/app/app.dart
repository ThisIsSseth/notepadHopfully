// notepad_app — root widget.
//
// Spec §7.2: app/app.dart hosts the MaterialApp.router setup.
// Spec §3.4: go_router is the navigator.
// Spec §2.5: theme is supplied by theme_controller (a Riverpod provider),
//            not by a static ThemeData here, so the app rebuilds on toggle.
// Spec §13 M2: three themes — light, dark, sepia. Sepia is forced as the
//            `theme` (light slot) when selected, so the app stays sepia
//            regardless of system theme.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/theme/app_theme.dart';
import '../app/theme/theme_controller.dart';
import 'router.dart';

class NotepadApp extends ConsumerWidget {
  const NotepadApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);
    final router = ref.watch(appRouterProvider);

    // Sepia overrides both slots so the app is always sepia; for the other
    // three modes, the standard light/dark pair is used and `flutterMode`
    // decides which one wins on a given platform theme.
    final lightTheme =
        mode == AppThemeMode.sepia ? appSepiaTheme : appLightTheme;
    final darkTheme =
        mode == AppThemeMode.sepia ? appSepiaTheme : appDarkTheme;
    final flutterMode = AppThemeResolver.flutterMode(mode);

    return MaterialApp.router(
      title: 'Notepad',
      debugShowCheckedModeBanner: false,
      themeMode: flutterMode,
      theme: lightTheme,
      darkTheme: darkTheme,
      routerConfig: router,
    );
  }
}
