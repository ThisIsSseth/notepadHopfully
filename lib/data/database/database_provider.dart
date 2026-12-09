// notepad_app — Riverpod providers for the data layer.
//
// Spec §2.5:  Riverpod providers are the seam between presentation and data.
// Spec §7.1:  no repositories for a single data source — widgets reach DAOs
//             directly through providers, not through a wrapper repository.
// Spec §7.2:  this file is not explicitly in the spec's directory tree, but
//             the spec's principle ("use the DAO directly via a Riverpod
//             provider", §7.1) implies a provider per DAO. Putting them all
//             in one file under data/ keeps imports short.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'database/database.dart';
import 'database/daos/attachment_dao.dart';
import 'database/daos/folder_dao.dart';
import 'database/daos/note_dao.dart';
import 'database/daos/revision_dao.dart';

/// Single shared instance. Held by Riverpod; disposed when the ProviderScope
/// tears down (effectively app shutdown).
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final folderDaoProvider = Provider<FolderDao>((ref) {
  return ref.watch(appDatabaseProvider).folderDao;
});

final noteDaoProvider = Provider<NoteDao>((ref) {
  return ref.watch(appDatabaseProvider).noteDao;
});

// M3+ DAOs. Pre-declared so M3 widgets do not need to add provider plumbing.
final attachmentDaoProvider = Provider<AttachmentDao>((ref) {
  return ref.watch(appDatabaseProvider).attachmentDao;
});

final revisionDaoProvider = Provider<RevisionDao>((ref) {
  return ref.watch(appDatabaseProvider).revisionDao;
});
