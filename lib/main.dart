// notepad_app — entry point.
//
// Spec §7.2: main.dart hosts ProviderScope + AppRoot. Everything else lives in
// lib/app, lib/data, lib/features, lib/shared.
//
// The ProviderScope at the root is the single dependency-injection boundary for
// Riverpod 3.x (spec §3.3). Inside the tree, providers reach state via `Ref`
// without `BuildContext` — see theme_controller.dart for an example.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';

Future<void> main() async {
  // Required before any plugin (path_provider, shared_preferences) is used.
  WidgetsFlutterBinding.ensureInitialized();

  runApp(
    const ProviderScope(
      child: NotepadApp(),
    ),
  );
}
