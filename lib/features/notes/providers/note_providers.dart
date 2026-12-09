// notepad_app — Riverpod providers for the Notes feature.
//
// Spec §7.1: presentation is separated from data by Riverpod providers —
// no repository wrappers, no interfaces for a single data source.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/database/database_provider.dart';
import '../../../data/database/tables.dart';

/// Notes inside a specific folder, reactive. Pass null for standalone notes.
final noteListProvider =
    StreamProvider.family<List<Note>, String?>((ref, folderUuid) {
  final dao = ref.watch(noteDaoProvider);
  if (folderUuid == null) return dao.watchStandalone();
  return dao.watchByFolder(folderUuid);
});

/// Look up a single note by UUID. Used by the editor page on first load
/// before the autosave stream takes over.
final noteByUuidProvider =
    FutureProvider.family<Note?, String>((ref, uuid) {
  return ref.watch(noteDaoProvider).findByUuid(uuid);
});
