// notepad_app — editor controller.
//
// Spec §7.2:   features/editor/controllers/editor_controller.dart.
// Spec §13 M1: "Auto-save scaffolding (debounce 1500ms, no editor content
//              yet — title only)".
// Spec §10.1:  "Auto-save user content — debounce 1500ms after last keystroke;
//              write to DB on debounce fire."
//
// The controller is a ChangeNotifier so the editor page can rebuild the
// "Saved just now" indicator without rebuilding the whole tree. Riverpod
// hosts it as a ChangeNotifierProvider.family (editor_providers.dart).
//
// M1 responsibility:
//   - Hold the title TextEditingController.
//   - Debounce title edits by 1500 ms and call NoteDao.updateTitle on fire.
//   - Expose a `lastSavedAt` value the page can read for the AppBar subtitle.
//
// M2 responsibility (later):
//   - Hold the body TextEditingController and debounce-save body content
//     via NoteDao.updateContent.
//   - Take a Revision snapshot after a quiet period of N seconds (M3).
//
// Implementation note: ChangeNotifier is used here instead of a Riverpod
// Notifier because the page already needs to read TextEditingController
// instances synchronously. Notifier would force an AsyncValue wrapping that
// adds nothing for a single-owner resource.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/database/database_provider.dart';

class EditorController extends ChangeNotifier {
  EditorController({required this.noteUuid}) {
    _titleController.addListener(_onTitleChanged);
  }

  final String noteUuid;

  final TextEditingController _titleController = TextEditingController();
  TextEditingController get titleController => _titleController;

  DateTime? _lastSavedAt;
  DateTime? get lastSavedAt => _lastSavedAt;

  bool _isDisposed = false;
  Timer? _titleDebounce;
  String? _lastPersistedTitle;

  // Held so we can read the DAO inside _flushTitle without re-resolving the
  // ref on every keystroke. Set by the editor page's WidgetRef.
  WidgetRef? _ref;

  /// Called once from the editor page's initState, after the first build
  /// has resolved the note's existing title from the database.
  void attachRef(WidgetRef ref, {required String initialTitle}) {
    _ref = ref;
    // Seed the controller without firing the listener — we do not want the
    // seed value to look like a user edit and trigger an autosave.
    _titleController.removeListener(_onTitleChanged);
    _titleController.text = initialTitle;
    _lastPersistedTitle = initialTitle;
    _titleController.addListener(_onTitleChanged);
  }

  void _onTitleChanged() {
    if (_isDisposed) return;
    // Spec §10.1: debounce 1500ms after last keystroke.
    _titleDebounce?.cancel();
    _titleDebounce = Timer(const Duration(milliseconds: 1500), _flushTitle);
  }

  Future<void> _flushTitle() async {
    if (_isDisposed || _ref == null) return;
    final value = _titleController.text;
    if (value == _lastPersistedTitle) return;
    // The await below is the only suspension point. Between the await and
    // resumption, Riverpod may dispose this controller (ref.onDispose fires
    // after the owning widget's dispose). The DB write must still complete —
    // the database provider outlives this controller — but we must not touch
    // notifyListeners or any post-dispose state.
    await _ref!.read(noteDaoProvider).updateTitle(noteUuid, value);
    if (_isDisposed) return;
    _lastPersistedTitle = value;
    _lastSavedAt = DateTime.now();
    notifyListeners();
  }

  /// Force-flush any pending debounced save. Called from the editor page's
  /// willPopScope and dispose so navigating away does not lose the last edit.
  /// Spec §10.1: "Auto-save user content — write to DB on debounce fire."
  Future<void> flushPending() async {
    _titleDebounce?.cancel();
    await _flushTitle();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _titleDebounce?.cancel();
    _titleController.removeListener(_onTitleChanged);
    _titleController.dispose();
    super.dispose();
  }
}
