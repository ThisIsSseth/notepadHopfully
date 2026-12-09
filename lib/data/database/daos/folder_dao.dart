// notepad_app — FolderDao.
//
// Spec §6.1, §6.3 (Folder entity):
//   - UUID PK
//   - Soft delete via `deleted_at`
//   - Flat in v1 (no parent_uuid)
//
// Spec §13 M1 tasks served by this DAO:
//   - Folder CRUD UI (list, create, rename, delete with undo)
//   - UUID generation on insert
//   - Soft delete with 7-day undo window
//
// Drift 2.x: `_$FolderDaoMixin` and the `folders` accessor are generated.

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../database.dart';
import '../tables.dart';

part 'folder_dao.g.dart';

@DriftAccessor(tables: [Folders])
class FolderDao extends DatabaseAccessor<AppDatabase> with _$FolderDaoMixin {
  FolderDao(super.db);

  final Uuid _uuid = const Uuid();

  /// Active folders (deleted_at IS NULL), ordered by sort_order then name.
  Stream<List<Folder>> watchActive() {
    return (select(folders)
          ..where((f) => f.deletedAt.isNull())
          ..orderBy([
            (f) => OrderingTerm(expression: f.sortOrder),
            (f) => OrderingTerm(expression: f.name),
          ]))
        .watch();
  }

  /// Soft-deleted folders still inside the 7-day undo window. Used by a future
  /// trash UI; for M1 the undo SnackBar is the only consumer.
  Stream<List<Folder>> watchRecentlyDeleted() {
    final cutoff = DateTime.now()
        .subtract(const Duration(days: 7))
        .millisecondsSinceEpoch;
    return (select(folders)
          ..where((f) =>
              f.deletedAt.isNotNull() & f.deletedAt.isBiggerThanValue(cutoff))
          ..orderBy([(f) => OrderingTerm.desc(f.deletedAt!)]))
        .watch();
  }

  Future<Folder?> findByUuid(String uuid) {
    return (select(folders)..where((f) => f.uuid.equals(uuid)))
        .getSingleOrNull();
  }

  /// Inserts a new folder with a freshly generated UUID (spec §2.2, §6.3).
  /// Returns the UUID so the caller can navigate into the new folder.
  Future<String> create({required String name, int sortOrder = 0}) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final uuid = _uuid.v4();
    await into(folders).insert(FoldersCompanion.insert(
      uuid: uuid,
      name: name,
      sortOrder: Value(sortOrder),
      createdAt: now,
      updatedAt: now,
    ));
    return uuid;
  }

  /// Rename. Bumps `updated_at`. Spec §13 M1: rename is part of Folder CRUD.
  Future<void> rename(String uuid, String newName) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await (update(folders)..where((f) => f.uuid.equals(uuid))).write(
      FoldersCompanion(
        name: Value(newName),
        updatedAt: Value(now),
      ),
    );
  }

  /// Soft delete. Spec §13 M1 + §10.1: sets `deleted_at`, does not actually
  /// delete the row. The undo SnackBar in [FolderListPage] calls [undoDelete]
  /// if the user taps Undo; otherwise the row is pruned after 7 days by
  /// AppDatabase._pruneExpiredSoftDeletes.
  Future<void> softDelete(String uuid) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await (update(folders)..where((f) => f.uuid.equals(uuid))).write(
      FoldersCompanion(deletedAt: Value(now), updatedAt: Value(now)),
    );
  }

  /// Undo a soft delete. Clears `deleted_at`.
  Future<void> undoDelete(String uuid) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await (update(folders)..where((f) => f.uuid.equals(uuid))).write(
      FoldersCompanion(deletedAt: const Value(null), updatedAt: Value(now)),
    );
  }

  /// Hard delete. Used only by the prune routine in AppDatabase; not called
  /// from M1 UI. Exposed for tests.
  Future<int> hardDelete(String uuid) {
    return (delete(folders)..where((f) => f.uuid.equals(uuid))).go();
  }
}
