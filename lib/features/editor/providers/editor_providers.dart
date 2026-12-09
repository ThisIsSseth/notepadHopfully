// notepad_app — editor providers.
//
// Spec §7.2:  features/editor/providers/editor_providers.dart.
// Spec §13 M1: autosave scaffolding (debounce 1500ms, no editor content yet —
//              title only). The body editor widget lands in M2.
//
// This file declares the Riverpod wiring for EditorController, scoped to a
// single note. The controller itself lives in
// features/editor/controllers/editor_controller.dart.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../controllers/editor_controller.dart';

/// Per-note editor controller. The family key is the note UUID. Disposed when
/// the editor page leaves the tree — the controller's timer is cancelled in
/// EditorController.dispose (called automatically by Riverpod).
final editorControllerProvider =
    ChangeNotifierProvider.family<EditorController, String>(
  (ref, noteUuid) {
    final controller = EditorController(noteUuid: noteUuid);
    ref.onDispose(controller.dispose);
    return controller;
  },
);
