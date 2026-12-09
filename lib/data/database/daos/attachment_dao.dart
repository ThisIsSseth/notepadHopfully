// notepad_app — AttachmentDao.
//
// Spec §6.1 (Attachment entity):
//   - UUID PK
//   - note_uuid FK → Notes.uuid, ON DELETE CASCADE
//   - filename (relative path within media directory — never inline Base64,
//     spec §12.4)
//   - mime_type, size_bytes, sha256
//
// Spec §13 M3 task: image attachments (pick from gallery or file, copy to
// media directory, insert into the note content).
//
// M1 status: file present so the Drift database declares the DAO and the
// table is created on first launch, but no application code calls into it.
// The `watchByNote` stream is included so M3 can wire up an attachment list
// in the editor toolbar with no schema or DAO changes.

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../database.dart';
import '../tables.dart';

part 'attachment_dao.g.dart';

@DriftAccessor(tables: [Attachments])
class AttachmentDao extends DatabaseAccessor<AppDatabase>
    with _$AttachmentDaoMixin {
  AttachmentDao(super.db);

  final Uuid _uuid = const Uuid();

  Stream<List<Attachment>> watchByNote(String noteUuid) {
    return (select(attachments)
          ..where((a) => a.noteUuid.equals(noteUuid))
          ..orderBy([(a) => OrderingTerm.asc(a.createdAt)]))
        .watch();
  }

  Future<Attachment?> findByUuid(String uuid) {
    return (select(attachments)..where((a) => a.uuid.equals(uuid)))
        .getSingleOrNull();
  }

  /// Spec §10.1 risk: "Attachment files orphaned after note delete".
  ///
  /// M3 will call this from the image-picking flow. The cascade-delete
  /// constraint on the Notes → Attachments FK takes care of the rows when a
  /// note is hard-deleted; the matching file delete is the responsibility of
  /// MediaStorage (M3). For M1 the DAO only manages rows.
  Future<String> insert({
    required String noteUuid,
    required String filename,
    required String mimeType,
    required int sizeBytes,
    required String sha256,
  }) async {
    final uuid = _uuid.v4();
    final now = DateTime.now().millisecondsSinceEpoch;
    await into(attachments).insert(AttachmentsCompanion.insert(
      uuid: uuid,
      noteUuid: noteUuid,
      filename: filename,
      mimeType: mimeType,
      sizeBytes: sizeBytes,
      sha256: sha256,
      createdAt: now,
    ));
    return uuid;
  }

  Future<int> deleteByNote(String noteUuid) {
    return (delete(attachments)..where((a) => a.noteUuid.equals(noteUuid)))
        .go();
  }
}
