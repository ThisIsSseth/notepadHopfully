// notepad_app — RevisionDao.
//
// Spec §6.1 (Revision entity — auxiliary):
//   - id INTEGER auto-increment PK (local only; no UUID — revisions are
//     device-local and never sync, spec §6.1)
//   - note_uuid FK → Notes.uuid, ON DELETE CASCADE
//   - content + content_format snapshot
//   - created_at, reason
//
// Spec §13 M3 task: snapshot on every save (debounced), keep last 20, view
// revisions, restore from revision. Revisions store both content and
// content_format so a revision can be restored regardless of the note's
// current format.
//
// Spec §10.1 risk: "Revision history bloat" — keep last 20 per note; keep all
// revisions marked reason='pre_sync_conflict' indefinitely.
//
// M1 status: file present so the Drift database declares the DAO and the
// table is created on first launch. No M1 application code calls into it;
// the M3 revision-snapshot routine will.

import 'package:drift/drift.dart';

import '../database.dart';
import '../tables.dart';

part 'revision_dao.g.dart';

@DriftAccessor(tables: [Revisions])
class RevisionDao extends DatabaseAccessor<AppDatabase>
    with _$RevisionDaoMixin {
  RevisionDao(super.db);

  /// Spec §10.1: keep last 20 per note. Pinned to the spec's number until a
  /// settings page exposes it.
  static const int retentionPerNote = 20;

  Stream<List<Revision>> watchByNote(String noteUuid) {
    return (select(revisions)
          ..where((r) => r.noteUuid.equals(noteUuid))
          ..orderBy([(r) => OrderingTerm.desc(r.createdAt)]))
        .watch();
  }

  /// Insert a snapshot. Spec §6.1: snapshots record whatever format the note
  /// used at snapshot time, so [contentFormat] must match the note's current
  /// `content_format`. Callers are responsible for passing the right value;
  /// the DAO does not look it up.
  Future<int> insertSnapshot({
    required String noteUuid,
    required String content,
    required String contentFormat,
    String reason = 'auto',
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    return into(revisions).insert(RevisionsCompanion.insert(
      noteUuid: noteUuid,
      content: content,
      contentFormat: contentFormat,
      createdAt: now,
      reason: Value(reason),
    ));
  }

  /// Spec §10.1: prune oldest revisions per note down to [retentionPerNote],
  /// preserving any revision whose reason is 'pre_sync_conflict' regardless of
  /// age. M3 calls this after every snapshot insert.
  Future<void> pruneForNote(String noteUuid) async {
    // Fetch ids in oldest-first order, excluding conflict snapshots.
    final rows = await (select(revisions)
          ..where((r) =>
              r.noteUuid.equals(noteUuid) & r.reason.equals('pre_sync_conflict').not())
          ..orderBy([(r) => OrderingTerm.asc(r.createdAt)]))
        .get();

    if (rows.length <= retentionPerNote) return;

    final excess = rows.length - retentionPerNote;
    final idsToDelete = rows.take(excess).map((r) => r.id).toList();
    await (delete(revisions)..where((r) => r.id.isIn(idsToDelete))).go();
  }
}
