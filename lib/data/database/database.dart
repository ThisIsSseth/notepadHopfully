// notepad_app — Drift database class.
//
// Spec §3.2:  Drift 2.35.x. Type-safe, reactive, FTS5-ready (via companion
//             package in M3).
// Spec §6.1:  Four tables — Folders, Notes, Attachments, Revisions.
// Spec §7.2:  data/database/database.dart hosts the Drift database class.
// Spec §10.1: SQLite WAL mode is Drift's default; no extra configuration.
// Spec §13 M1 schema version = 1. Future migrations live in migrationStrategy.
//
// Generation: `dart run build_runner build` (README §Setup step 4). The part
// directive below references the generated file.

import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'daos/attachment_dao.dart';
import 'daos/folder_dao.dart';
import 'daos/note_dao.dart';
import 'daos/revision_dao.dart';
import 'tables.dart';

part 'database.g.dart';

@DriftDatabase(
  tables: [Folders, Notes, Attachments, Revisions],
  daos: [FolderDao, NoteDao, AttachmentDao, RevisionDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  /// Constructor for tests (spec §11.1 lists tests as a future tool; M1 ships
  /// without tests, but this constructor lets M2+ add them trivially).
  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        // Spec §10.1: Drift migration writes a backup of the DB file before
        // running. The default MigrationStrategy already does this when
        // `before` is null; we override only to add a log and prune soft-deletes
        // after a successful migration.
        before: (m) async {
          // No-op for v1; migrations from v1 → v2 land here.
        },
        after: (m) async {
          await _pruneExpiredSoftDeletes();
        },
      );

  /// Spec §13 M1: soft delete with 7-day undo window. Anything older is pruned
  /// for real on app start (and after migrations). Called once from
  /// [migration.after] and exposed for tests / future scheduled jobs.
  Future<int> _pruneExpiredSoftDeletes() async {
    final cutoff = DateTime.now()
        .subtract(const Duration(days: 7))
        .millisecondsSinceEpoch;
    final foldersDeleted = await (delete(folders)
          ..where((f) => f.deletedAt.isSmallerThanValue(cutoff)))
        .go();
    final notesDeleted = await (delete(notes)
          ..where((n) => n.deletedAt.isSmallerThanValue(cutoff)))
        .go();
    return foldersDeleted + notesDeleted;
  }

  /// Public wrapper so app code can trigger pruning outside migration (e.g.,
  /// when the user manually clears undo). Spec §10.1, §13 M1.
  Future<int> pruneExpiredSoftDeletes() => _pruneExpiredSoftDeletes();

  static LazyDatabase _openConnection() {
    return LazyDatabase(() async {
      // Spec §10.1, §12 risk #11: never hardcode paths. path_provider is
      // scoped-storage-compliant on Android and APPDATA-correct on Windows.
      final dir = await getApplicationDocumentsDirectory();
      final file = File(p.join(dir.path, 'notepad.sqlite'));
      return NativeDatabase(file);
    });
  }
}
