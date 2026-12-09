// notepad_app — NoteDao.
//
// Spec §6.1, §6.3 (Note entity):
//   - UUID PK
//   - folder_uuid nullable (NULL = standalone note)
//   - content + content_format discriminator (schema is format-agnostic)
//   - content_text denormalized plain-text extraction for FTS5 (M3)
//   - text_direction per note
//   - soft delete via `deleted_at`
//
// Spec §13 M1 tasks served by this DAO:
//   - Note CRUD UI (list within folder, create, delete with undo)
//   - UUID generation on insert
//   - Soft delete with 7-day undo window
//   - Auto-save scaffolding (debounced title field — body editor is M2)
//
// Spec §17 next-step #3 lists "NoteDao insert/update/soft-delete/list-by-folder"
// as the smallest vertical slice. This DAO is that slice plus standalone-note
// support and a recent-notes query.

import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../database.dart';
import '../tables.dart';

part 'note_dao.g.dart';

@DriftAccessor(tables: [Notes])
class NoteDao extends DatabaseAccessor<AppDatabase> with _$NoteDaoMixin {
  NoteDao(super.db);

  final Uuid _uuid = const Uuid();

  /// Active notes inside a specific folder, most recently updated first.
  /// Pinned notes float to the top — matches the typical note-app UX.
  Stream<List<Note>> watchByFolder(String folderUuid) {
    return (select(notes)
          ..where((n) =>
              n.folderUuid.equals(folderUuid) & n.deletedAt.isNull())
          ..orderBy([
            (n) => OrderingTerm(expression: n.pinned, mode: OrderingMode.desc),
            (n) => OrderingTerm.desc(n.updatedAt),
          ]))
        .watch();
  }

  /// Standalone notes (folder_uuid IS NULL), same ordering rules.
  Stream<List<Note>> watchStandalone() {
    return (select(notes)
          ..where((n) => n.folderUuid.isNull() & n.deletedAt.isNull())
          ..orderBy([
            (n) => OrderingTerm(expression: n.pinned, mode: OrderingMode.desc),
            (n) => OrderingTerm.desc(n.updatedAt),
          ]))
        .watch();
  }

  /// Soft-deleted notes still inside the 7-day undo window — across all folders.
  Stream<List<Note>> watchRecentlyDeleted() {
    final cutoff = DateTime.now()
        .subtract(const Duration(days: 7))
        .millisecondsSinceEpoch;
    return (select(notes)
          ..where((n) =>
              n.deletedAt.isNotNull() & n.deletedAt.isBiggerThanValue(cutoff))
          ..orderBy([(n) => OrderingTerm.desc(n.deletedAt!)]))
        .watch();
  }

  Future<Note?> findByUuid(String uuid) {
    return (select(notes)..where((n) => n.uuid.equals(uuid)))
        .getSingleOrNull();
  }

  /// Create a new note inside a folder (or as a standalone note if
  /// [folderUuid] is null). Spec §13 M1 exit criteria: notes start with
  /// title-only content; the body is filled in by the M2 editor.
  ///
  /// `content_format` defaults to 'markdown' here, reflecting the project's
  /// chosen M2 path (Markdown-first, spec §4.5). The schema accepts 'delta'
  /// for a future migration if the editor decision changes.
  Future<String> create({
    String? folderUuid,
    String title = '',
    String content = '',
    String contentFormat = 'markdown',
    String textDirection = 'auto',
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final uuid = _uuid.v4();
    await into(notes).insert(NotesCompanion.insert(
      uuid: uuid,
      folderUuid: Value(folderUuid),
      title: Value(title),
      content: Value(content),
      contentFormat: Value(contentFormat),
      contentText: Value(_extractPlainText(content, contentFormat)),
      textDirection: Value(textDirection),
      createdAt: now,
      updatedAt: now,
    ));
    return uuid;
  }

  /// Update the title. Bumps `updated_at`. The editor controller (M1) calls
  /// this on the debounced autosave; M2 will use [updateContent] for body edits.
  ///
  /// `revision_count` is intentionally not incremented here. M1 autosave fires
  /// on every keystroke (debounced) and bumping the counter per keystroke would
  /// misrepresent the revision history. M3 will manage revision_count as part
  /// of the revision-snapshot routine (spec §10.1, §13 M3).
  Future<void> updateTitle(String uuid, String title) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await (update(notes)..where((n) => n.uuid.equals(uuid))).write(
      NotesCompanion(
        title: Value(title),
        updatedAt: Value(now),
      ),
    );
  }

  /// Update the body content and re-derive `content_text` (FTS5 index source).
  /// M2 calls this from the editor's debounced autosave. Bumps `updated_at`.
  ///
  /// The [contentFormat] argument is accepted so a future editor swap can
  /// write notes in the other format; in M1 the caller passes 'markdown'.
  Future<void> updateContent(
    String uuid,
    String content, {
    String? contentFormat,
    String? textDirection,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final fmt = contentFormat ?? 'markdown';
    await (update(notes)..where((n) => n.uuid.equals(uuid))).write(
      NotesCompanion(
        content: Value(content),
        contentFormat:
            contentFormat == null ? const Value.absent() : Value(fmt),
        contentText: Value(_extractPlainText(content, fmt)),
        textDirection:
            textDirection == null ? const Value.absent() : Value(textDirection),
        updatedAt: Value(now),
      ),
    );
  }

  /// Toggle pin. Cheap write; safe to call from a UI tap.
  Future<void> setPinned(String uuid, bool pinned) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await (update(notes)..where((n) => n.uuid.equals(uuid))).write(
      NotesCompanion(pinned: Value(pinned), updatedAt: Value(now)),
    );
  }

  /// Spec §13 M2: per-note text_direction toggle. The editor toolbar calls
  /// this directly (no debounce — direction changes are discrete user
  /// actions). Accepts the wire value ('auto' | 'ltr' | 'rtl') per spec §6.1.
  Future<void> setTextDirection(String uuid, String direction) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await (update(notes)..where((n) => n.uuid.equals(uuid))).write(
      NotesCompanion(
        textDirection: Value(direction),
        updatedAt: Value(now),
      ),
    );
  }

  /// Soft delete. Spec §13 M1 + §10.1: sets `deleted_at`. The note's
  /// attachments cascade-delete via the table-level foreign-key constraint
  /// only when the row is hard-deleted; for soft delete the attachments stay.
  /// The M3 prune routine handles attachment cleanup when the prune window
  /// expires.
  Future<void> softDelete(String uuid) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await (update(notes)..where((n) => n.uuid.equals(uuid))).write(
      NotesCompanion(deletedAt: Value(now), updatedAt: Value(now)),
    );
  }

  /// Undo a soft delete. Clears `deleted_at`.
  Future<void> undoDelete(String uuid) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await (update(notes)..where((n) => n.uuid.equals(uuid))).write(
      NotesCompanion(deletedAt: const Value(null), updatedAt: Value(now)),
    );
  }

  /// Hard delete a note. Cascade-deletes its Attachment rows (table-level
  /// constraint). The M3 prune routine calls this after the 7-day window.
  Future<int> hardDelete(String uuid) {
    return (delete(notes)..where((n) => n.uuid.equals(uuid))).go();
  }

  /// Spec §6.3: `content_text` is a denormalized plain-text extraction
  /// maintained by the repository layer on every save. It is format-agnostic.
  ///
  /// M1 implementation: empty input yields empty output. For Markdown format
  /// we strip common syntax characters. For Delta JSON we walk the ops list;
  /// that path is not exercised in M1 (the project chose Markdown-first) but
  /// is included so a future import (M4) does not need a schema change.
  ///
  /// M3 will replace this with a richer extractor that also feeds the FTS5
  /// index table. Until then, this implementation is intentionally simple.
  String _extractPlainText(String content, String contentFormat) {
    if (content.isEmpty) return '';
    switch (contentFormat) {
      case 'markdown':
        // Strip the most common Markdown control characters. Not exhaustive —
        // M3's FTS5 indexer will do a proper pass. Good enough for M1's
        // title-only saves.
        return content
            .replaceAll(RegExp(r'^#+\s*', multiLine: true), '')
            .replaceAll(RegExp(r'\*\*([^*]+)\*\*'), r'$1')
            .replaceAll(RegExp(r'\*([^*]+)\*'), r'$1')
            .replaceAll(RegExp(r'~~([^~]+)~~'), r'$1')
            .replaceAll(RegExp(r'`([^`]+)`'), r'$1')
            .trim();
      case 'delta':
        // Best-effort extraction of insert text from a Quill Delta JSON string.
        // M1 does not produce Delta content; this branch exists for the case
        // where a future import (M4) populates a Delta note before the editor
        // adapter reads it.
        try {
          final decoded = jsonDecode(content);
          if (decoded is Map && decoded['ops'] is List) {
            final ops = decoded['ops'] as List;
            return ops
                .map((op) => (op is Map && op['insert'] is String)
                    ? op['insert'] as String
                    : '')
                .join();
          }
        } catch (_) {
          // Not valid JSON — return as-is.
        }
        return content;
      default:
        return content;
    }
  }
}
