// notepad_app — navigation graph.
//
// Spec §3.4:  go_router 17.5.
// Spec §7.2:  app/router.dart holds the configuration.
// Spec §13 M1: go_router setup with ShellRoute for the main navigation.
//
// Routes:
//   /                                   FolderListPage (inside shell)
//   /standalone                         NoteListPage(folderUuid: null) (inside shell)
//   /folder/:folderUuid                 NoteListPage(folderUuid: ...) (inside shell)
//   /settings                           SettingsPage (inside shell)
//   /note/:noteUuid                     NoteEditorPage (full screen, no shell)
//
// The ShellRoute wraps the three "list" pages in a persistent MainScaffold so
// the AppBar (with its settings action) does not rebuild on every push.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/folders/widgets/folder_list_view.dart';
import '../features/notes/widgets/note_list_view.dart';
import '../features/editor/widgets/note_editor_page.dart';
import '../features/settings/widgets/settings_page.dart';
import '../shared/widgets/platform_aware_scaffold.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      ShellRoute(
        builder: (context, state, child) => MainScaffold(child: child),
        routes: [
          GoRoute(
            path: '/',
            name: 'folders',
            builder: (context, state) => const FolderListPage(),
          ),
          GoRoute(
            path: '/standalone',
            name: 'standalone-notes',
            builder: (context, state) => const NoteListPage(folderUuid: null),
          ),
          GoRoute(
            path: '/folder/:folderUuid',
            name: 'folder-notes',
            builder: (context, state) {
              final folderUuid = state.pathParameters['folderUuid']!;
              return NoteListPage(folderUuid: folderUuid);
            },
          ),
          GoRoute(
            path: '/settings',
            name: 'settings',
            builder: (context, state) => const SettingsPage(),
          ),
        ],
      ),
      // Editor is outside the shell — full screen, own AppBar.
      GoRoute(
        path: '/note/:noteUuid',
        name: 'note-editor',
        builder: (context, state) {
          final noteUuid = state.pathParameters['noteUuid']!;
          return NoteEditorPage(noteUuid: noteUuid);
        },
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Text('Route not found: ${state.uri}'),
      ),
    ),
  );
});
