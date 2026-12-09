// notepad_app — root widget.
//
// Spec §7.2: app/app.dart hosts the MaterialApp.router setup.
// Spec §3.4: go_router is the navigator.
// Spec §2.5:  theme is supplied by theme_controller (a Riverpod provider),
//            not by a static ThemeData here, so the app rebuilds on toggle.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/theme/theme_controller.dart';
import 'router.dart';

class NotepadApp extends ConsumerWidget {
  const NotepadApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'Notepad',
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: appLightTheme,
      darkTheme: appDarkTheme,
      routerConfig: router,
    );
  }
}
