// notepad_app — Riverpod providers for the Folders feature.
//
// Spec §7.1: presentation is separated from data by Riverpod providers —
// no repository wrappers, no interfaces for a single data source.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/database/database_provider.dart';
import '../../../data/database/tables.dart';

/// Active folders, reactive. Drift's `.watch()` returns a Stream; Riverpod's
/// StreamProvider surfaces it as AsyncValue<List<Folder>>.
final folderListProvider = StreamProvider<List<Folder>>((ref) {
  return ref.watch(folderDaoProvider).watchActive();
});

/// Look up a single folder by UUID. Used by the note-list AppBar to show the
/// parent folder's name.
final folderByUuidProvider =
    FutureProvider.family<Folder?, String>((ref, uuid) {
  return ref.watch(folderDaoProvider).findByUuid(uuid);
});
