// notepad_app — editor controller.
//
// Spec §7.2:    features/editor/controllers/editor_controller.dart.
// Spec §13 M1:  Auto-save scaffolding (debounce 1500ms, title only).
// Spec §13 M2:  Auto-save wired to plain Markdown text serialization. Body
//               controller added; per-note text_direction tracked here so the
//               toolbar toggle persists and the editor widget rebuilds with
//               the right Directionality.
// Spec §10.1:   "Auto-save user content — debounce 1500ms after last keystroke;
//               write to DB on debounce fire."
//
// The controller is a ChangeNotifier so the editor page can rebuild the
// "Saved just now" indicator and the direction-aware layout without
// rebuilding the whole tree. Riverpod hosts it as a
// ChangeNotifierProvider.family (editor_providers.dart).
//
// Both the title and body TextEditingControllers are exposed so the editor
// widget can attach them to TextFields. The toolbar reads the body controller
// via MarkdownOps; the keyboard shortcuts route through here.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/database/database_provider.dart';
import '../widgets/editor_toolbar.dart' show NoteTextDirection;

class EditorController extends ChangeNotifier {
  EditorController({required this.noteUuid}) {
    _titleController.addListener(_onTitleChanged);
    _bodyController.addListener(_onBodyChanged);
  }

  final String noteUuid;

  final TextEditingController _titleController = TextEditingController();
  TextEditingController get titleController => _titleController;

  final TextEditingController _bodyController = TextEditingController();
  TextEditingController get bodyController => _bodyController;

  NoteTextDirection _direction = NoteTextDirection.auto;
  NoteTextDirection get direction => _direction;

  DateTime? _lastSavedAt;
  DateTime? get lastSavedAt => _lastSavedAt;

  bool _isDisposed = false;
  Timer? _titleDebounce;
  Timer? _bodyDebounce;
  Timer? _directionDebounce;
  String? _lastPersistedTitle;
  String? _lastPersistedBody;
  NoteTextDirection? _lastPersistedDirection;

  // Held so we can read the DAO inside flush methods without re-resolving the
  // ref on every keystroke. Set by the editor page's WidgetRef via attachRef.
  WidgetRef? _ref;

  /// Called once from the editor page after the note loads. Seeds both
  // controllers and the direction from the persisted note. The listeners are
  // temporarily removed during seeding so the seed values do not trigger
  // spurious autosaves.
  void attachRef(
    WidgetRef ref, {
    required String initialTitle,
    required String initialContent,
    required NoteTextDirection initialDirection,
  }) {
    _ref = ref;

    _titleController.removeListener(_onTitleChanged);
    _bodyController.removeListener(_onBodyChanged);
    _titleController.text = initialTitle;
    _bodyController.text = initialContent;
    _direction = initialDirection;
    _lastPersistedTitle = initialTitle;
    _lastPersistedBody = initialContent;
    _lastPersistedDirection = initialDirection;
    _titleController.addListener(_onTitleChanged);
    _bodyController.addListener(_onBodyChanged);

    // Direction may have changed during seeding even though no user action
    // occurred; notify so the editor rebuilds its Directionality wrapper.
    notifyListeners();
  }

  // ---- Listeners -------------------------------------------------------

  void _onTitleChanged() {
    if (_isDisposed) return;
    _titleDebounce?.cancel();
    _titleDebounce = Timer(const Duration(milliseconds: 1500), _flushTitle);
  }

  void _onBodyChanged() {
    if (_isDisposed) return;
    _bodyDebounce?.cancel();
    _bodyDebounce = Timer(const Duration(milliseconds: 1500), _flushBody);
  }

  /// Spec §13 M2: per-note text_direction setting. The toolbar toggle calls
  /// this. Direction changes persist immediately (no debounce) because they
  /// are discrete user actions and the editor widget needs the new value to
  /// rebuild Directionality without waiting for a debounce fire.
  void setDirection(NoteTextDirection direction) {
    if (_isDisposed || direction == _direction) return;
    _direction = direction;
    notifyListeners();
    _persistDirection(direction);
  }

  // ---- Persistence -----------------------------------------------------

  Future<void> _flushTitle() async {
    if (_isDisposed || _ref == null) return;
    final value = _titleController.text;
    if (value == _lastPersistedTitle) return;
    // See _flushBody for the rationale on the post-await guard.
    await _ref!.read(noteDaoProvider).updateTitle(noteUuid, value);
    if (_isDisposed) return;
    _lastPersistedTitle = value;
    _lastSavedAt = DateTime.now();
    notifyListeners();
  }

  Future<void> _flushBody() async {
    if (_isDisposed || _ref == null) return;
    final value = _bodyController.text;
    if (value == _lastPersistedBody) return;
    // Spec §5.2: canonical format is Markdown for this project. The schema
    // is format-agnostic (content_format discriminator), but the editor only
    // ever produces 'markdown'. We pass it explicitly so a future schema
    // migration that swapped the editor could not silently mislabel rows.
    await _ref!.read(noteDaoProvider).updateContent(
          noteUuid,
          value,
          contentFormat: 'markdown',
        );
    // Guard: between the await and resumption, Riverpod may dispose this
    // controller. The DB write must still complete (the database provider
    // outlives this controller), but notifyListeners on a disposed
    // ChangeNotifier throws in debug mode. Bail before touching state.
    if (_isDisposed) return;
    _lastPersistedBody = value;
    _lastSavedAt = DateTime.now();
    notifyListeners();
  }

  Future<void> _persistDirection(NoteTextDirection direction) async {
    if (_isDisposed || _ref == null) return;
    if (direction == _lastPersistedDirection) return;
    await _ref!.read(noteDaoProvider).setTextDirection(
          noteUuid,
          direction.wireValue,
        );
    if (_isDisposed) return;
    _lastPersistedDirection = direction;
    _lastSavedAt = DateTime.now();
    notifyListeners();
  }

  /// Force-flush any pending debounced saves (title, body, direction).
  /// Called from the editor page's PopScope and dispose so navigating away
  /// does not lose the last edit.
  Future<void> flushPending() async {
    _titleDebounce?.cancel();
    _bodyDebounce?.cancel();
    _directionDebounce?.cancel();
    // Run sequentially; title first because it's cheap, then body which may
    // be larger.
    await _flushTitle();
    await _flushBody();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _titleDebounce?.cancel();
    _bodyDebounce?.cancel();
    _directionDebounce?.cancel();
    _titleController.removeListener(_onTitleChanged);
    _bodyController.removeListener(_onBodyChanged);
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }
}
