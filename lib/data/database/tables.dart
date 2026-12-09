// notepad_app — Drift table definitions.
//
// Spec §6.1: v1 has four tables — Folder, Note, Attachment, Revision.
// Spec §6.3 design notes encoded in this file:
//   - UUIDs are present from day one (stable across devices, ready for future
//     sync without schema change).
//   - Soft deletes (`deleted_at`) support undo and prevent accidental loss.
//   - `content_text` is a denormalized plain-text extraction maintained by the
//     repository layer on every save; it exists to feed the FTS5 index (M3)
//     without parsing structured content at query time.
//   - `content_format` records whether `content` holds Delta JSON or Markdown.
//     Set at note creation; the spike (§4) decides the value. M1 of this
//     project assumes the Markdown-first fallback, so the default is 'markdown'.
//   - `text_direction` is per note, not global (Persian user may write English
//     notes and vice versa).
//   - Tags are a simple text field — separate tag entity is over-engineering
//     for a personal notebook (§6.3, §16).
//
// Drift 2.x API. The generated file `tables.g.dart` is produced by build_runner
// (see README §Setup step 4). Until then, this file will not compile.

import 'package:drift/drift.dart';

/// Folders — flat in v1 (spec §2.1, §6.1).
///
/// `parent_uuid` is intentionally absent. The spec rejects nested folders
/// deeper than one level for v1 to avoid sync complexity and UI churn.
class Folders extends Table {
  /// Stable cross-device identifier. Primary key.
  TextColumn get uuid => text()();

  TextColumn get name => text().withLength(min: 1, max: 200)();

  /// User-controlled ordering within the folder list.
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  /// Unix milliseconds (spec §6.1: INTEGER).
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  /// Null = not deleted. Set to ms-epoch at soft-delete time.
  /// Pruned by AppDatabase after the 7-day undo window (spec §13 M1).
  IntColumn get deletedAt => integer().nullable()();

  @override
  Set<Column> get primaryKey => {uuid};
}

/// Notes — child of an optional Folder; can be standalone (folder_uuid NULL).
class Notes extends Table {
  TextColumn get uuid => text()();

  /// NULL means standalone note (spec §6.1).
  TextColumn get folderUuid =>
      text().nullable().references(Folders, #uuid)();

  TextColumn get title => text().withDefault(const Constant(''))();

  /// Format-dependent (spec §6.1, §5.2):
  /// - 'delta'    → serialized Quill Delta JSON
  /// - 'markdown' → Markdown text
  ///
  /// Read by the editor adapter; the schema itself is format-agnostic.
  TextColumn get content => text().withDefault(const Constant(''))();

  /// 'delta' or 'markdown'. M1 of this project assumes 'markdown' (§4.5
  /// Markdown-first fallback chosen during scope planning).
  TextColumn get contentFormat =>
      text().withDefault(const Constant('markdown'))();

  /// Plain-text extraction for FTS5 (M3). Format-agnostic; maintained on every
  /// save. Empty for M1 since the body editor is a placeholder.
  TextColumn get contentText => text().withDefault(const Constant(''))();

  /// 'ltr' | 'rtl' | 'auto'. Per-note, not global (spec §6.3).
  TextColumn get textDirection =>
      text().withDefault(const Constant('auto'))();

  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  IntColumn get deletedAt => integer().nullable()();

  BoolColumn get pinned => boolean().withDefault(const Constant(false))();

  /// Comma-separated values or JSON array (spec §6.3). Searched with LIKE/FTS5.
  TextColumn get tags => text().nullable()();

  /// Incremented on each save. Informational in v1; the future sync layer
  /// (§8.4, §9) will replace this with a server-controlled version.
  IntColumn get revisionCount => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {uuid};
}

/// Attachments — children of a Note, cascade-deleted with the note (spec §6.1).
///
/// M1 does not yet populate this table; the DAO exists so M3 can wire image
/// picking into it without schema churn.
class Attachments extends Table {
  TextColumn get uuid => text()();

  TextColumn get noteUuid =>
      text().references(Notes, #uuid, onDelete: KeyAction.cascade)();

  /// Relative path within the media directory (spec §6.1, §12.4: never inline
  /// images as Base64 in the database).
  TextColumn get filename => text()();

  TextColumn get mimeType => text()();
  IntColumn get sizeBytes => integer()();

  /// Deduplication + integrity verification (spec §6.1, §10.1).
  TextColumn get sha256 => text()();

  IntColumn get createdAt => integer()();

  @override
  Set<Column> get primaryKey => {uuid};
}

/// Revisions — auxiliary snapshot table (spec §6.1).
///
/// `id` is auto-increment (local row ID); UUIDs are not used here because
/// revisions are device-local and never sync.
class Revisions extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get noteUuid => text().references(Notes, #uuid, onDelete: KeyAction.cascade)();

  /// Snapshot at revision time, in whatever format the note used.
  TextColumn get content => text()();

  /// Records the format of this snapshot (matches the note's format at the
  /// time the snapshot was taken). Lets a revision be restored regardless of
  /// the note's current format (spec §13 M3 exit criteria).
  TextColumn get contentFormat => text()();

  IntColumn get createdAt => integer()();

  /// 'auto' | 'manual' | 'pre_sync_conflict'. The third category must be
  /// retained indefinitely per spec §10.1 even after the 20-revision cap prunes
  /// ordinary snapshots.
  TextColumn get reason => text().withDefault(const Constant('auto'))();
}
