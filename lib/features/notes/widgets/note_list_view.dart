// notepad_app — note list page (within a folder or for standalone notes).
//
// Spec §7.2:   features/notes/widgets/note_list_view.dart.
// Spec §13 M1: Note CRUD UI — list within folder, create, delete with undo,
//              open in editor placeholder.
//
// The folder UUID is null for standalone notes. The router wires both cases
// to this same widget (router.dart).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/database/database_provider.dart';
import '../../../data/database/tables.dart';
import '../../../shared/widgets/confirmation_dialog.dart';
import '../../../shared/widgets/empty_state.dart';
import '../providers/note_providers.dart';
import 'note_tile.dart';

class NoteListPage extends ConsumerWidget {
  /// Null means standalone notes (notes with folder_uuid IS NULL).
  final String? folderUuid;

  const NoteListPage({required this.folderUuid, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notesAsync = ref.watch(noteListProvider(folderUuid));

    return Scaffold(
      body: notesAsync.when(
        data: (notes) {
          if (notes.isEmpty) {
            return const EmptyState(
              icon: Icons.note_add_outlined,
              title: 'No notes here yet',
              message: 'Tap + to write your first note.',
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: notes.length,
            itemBuilder: (context, i) {
              final note = notes[i];
              return NoteTile(
                note: note,
                onTap: () => context.go('/note/${note.uuid}'),
                onTogglePin: () => ref
                    .read(noteDaoProvider)
                    .setPinned(note.uuid, !note.pinned),
                onDelete: () => _confirmDelete(context, ref, note),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => EmptyState(
          icon: Icons.error_outline,
          title: 'Could not load notes',
          message: error.toString(),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _createNote(context, ref),
        icon: const Icon(Icons.note_add_outlined),
        label: const Text('New note'),
      ),
    );
  }

  Future<void> _createNote(BuildContext context, WidgetRef ref) async {
    final noteDao = ref.read(noteDaoProvider);
    final uuid = await noteDao.create(folderUuid: folderUuid);
    if (!context.mounted) return;
    // Spec §13 M1 exit criteria: open the new note in the editor placeholder
    // immediately so the user can type a title.
    context.go('/note/$uuid');
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Note note,
  ) async {
    final confirmed = await ConfirmationDialog.show(
      context: context,
      title: 'Delete "${note.title.isEmpty ? 'Untitled' : note.title}"?',
      message: 'The note will be moved to trash. You have 7 days to undo.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (confirmed != true) return;
    await ref.read(noteDaoProvider).softDelete(note.uuid);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Note moved to trash'),
        duration: const Duration(seconds: 5),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            ref.read(noteDaoProvider).undoDelete(note.uuid);
          },
        ),
      ),
    );
  }
}
