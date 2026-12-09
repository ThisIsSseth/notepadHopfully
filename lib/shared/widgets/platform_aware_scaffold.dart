// notepad_app — MainScaffold (ShellRoute host).
//
// Spec §7.2:   shared/widgets/platform_aware_scaffold.dart.
// Spec §13 M1: go_router setup with ShellRoute for the main navigation.
//
// This is the persistent scaffold that wraps the three list-style routes
// (folders, standalone-notes, folder/:uuid/notes, settings). It owns the
// AppBar with the back affordance (shown only when there is a route to pop
// to) and the settings action. The editor route is intentionally OUTSIDE the
// shell (router.dart) so it gets its own full-screen AppBar with the title
// TextField.
//
// "Platform-aware" in the filename refers to the eventual M2 addition of a
// NavigationRail on wide desktop windows and a BottomNavigationBar on phones.
// For M1 the scaffold renders the same AppBar on both targets — the spec's
// M1 exit criteria do not require responsive navigation, only that the shell
// exists (§7.5 component diagram, §13 M1 task list).

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class MainScaffold extends StatelessWidget {
  final Widget child;

  const MainScaffold({required this.child, super.key});

  @override
  Widget build(BuildContext context) {
    final router = GoRouter.of(context);
    final location = router.routerDelegate.currentConfiguration.uri.toString();
    final canPop = _canPopFromRoot(location);

    final title = _titleFor(location);

    return Scaffold(
      appBar: AppBar(
        leading: canPop
            ? IconButton(
                tooltip: 'Back',
                icon: const Icon(Icons.arrow_back),
                onPressed: () => context.go('/'),
              )
            : null,
        title: Text(title),
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.go('/settings'),
          ),
        ],
      ),
      body: child,
    );
  }

  // Whether the shell route's "current location" is something we should offer
  // a back button for. The folder list ("/") is the root; everything deeper
  // gets a back affordance.
  static bool _canPopFromRoot(String location) {
    return location != '/' && !location.startsWith('/settings');
  }

  static String _titleFor(String location) {
    if (location == '/') return 'Folders';
    if (location.startsWith('/standalone')) return 'Standalone notes';
    if (location.startsWith('/folder/')) return 'Notes';
    if (location.startsWith('/settings')) return 'Settings';
    return 'Notepad';
  }
}
