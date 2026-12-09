// notepad_app — folder list page.
//
// Spec §7.2:   features/folders/widgets/folder_list_view.dart.
// Spec §13 M1: Folder CRUD UI — list, create, rename, delete with undo.
//
// UX choices for M1:
//   - "+" in the AppBar creates a folder with a default name and immediately
//     opens the rename dialog so the user can type the real name. This avoids
//     the awkward "Untitled 1, Untitled 2" pattern that some apps ship.
//   - Delete shows a SnackBar with an Undo action for 5 seconds. Soft-deleted
//     rows remain in the DB and are pruned after 7 days by AppDatabase
//     (spec §10.1, §13 M1).
//   - A standalone-notes entry sits above the folder list so the user can
//     always reach notes that have no folder.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/database/database_provider.dart';
import '../../../data/database/tables.dart';
import '../../../shared/widgets/confirmation_dialog.dart';
import '../../../shared/widgets/empty_state.dart';
import '../providers/folder_providers.dart';
import 'folder_tile.dart';

class FolderListPage extends ConsumerWidget {
  const FolderListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final foldersAsync = ref.watch(folderListProvider);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          const SliverToBoxAdapter(child: SizedBox(height: 8)),
          // Standalone-notes entry. Routes to /standalone (router.dart).
          SliverToBoxAdapter(
            child: Card(
              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: ListTile(
                leading: const Icon(Icons.note_outlined),
                title: const Text('Standalone notes'),
                subtitle: const Text('Notes not in any folder'),
                onTap: () => context.go('/standalone'),
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 8)),
          foldersAsync.when(
            data: (folders) {
              if (folders.isEmpty) {
                return const SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyState(
                    icon: Icons.folder_open,
                    title: 'No folders yet',
                    message: 'Tap + in the top bar to create one.',
                  ),
                );
              }
              return SliverList.separated(
                itemCount: folders.length,
                separatorBuilder: (_, __) => const SizedBox(height: 0),
                itemBuilder: (context, i) {
                  final folder = folders[i];
                  // Note count is not reactive here to avoid N streams; the
                  // tile shows a placeholder until M3 wires a single
                  // folder-summary query. M1 exit criteria do not require
                  // the count.
                  return FolderTile(
                    folder: folder,
                    noteCount: 0,
                    onTap: () =>
                        context.go('/folder/${folder.uuid}'),
                    onRename: () =>
                        _showRenameDialog(context, ref, folder),
                    onDelete: () => _confirmDelete(context, ref, folder),
                  );
                },
              );
            },
            loading: () => const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, _) => SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: Icons.error_outline,
                title: 'Could not load folders',
                message: error.toString(),
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 16)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _createFolder(context, ref),
        icon: const Icon(Icons.create_new_folder_outlined),
        label: const Text('New folder'),
      ),
    );
  }

  Future<void> _createFolder(BuildContext context, WidgetRef ref) async {
    final folderDao = ref.read(folderDaoProvider);
    final uuid = await folderDao.create(name: 'New folder');
    if (!context.mounted) return;
    // Immediately offer rename so the user can replace the placeholder name.
    final folder = await folderDao.findByUuid(uuid);
    if (folder != null && context.mounted) {
      _showRenameDialog(context, ref, folder);
    }
  }

  Future<void> _showRenameDialog(
    BuildContext context,
    WidgetRef ref,
    Folder folder,
  ) async {
    final result = await showDialog<String>(
      context: context,
      builder: (context) => _NameDialog(
        title: 'Rename folder',
        initial: folder.name,
      ),
    );
    if (result == null || result.trim().isEmpty) return;
    await ref.read(folderDaoProvider).rename(folder.uuid, result.trim());
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Folder folder,
  ) async {
    final confirmed = await ConfirmationDialog.show(
      context: context,
      title: 'Delete "${folder.name}"?',
      message:
          'The folder and its notes will be moved to trash. You have 7 days '
          'to undo.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (confirmed != true) return;
    await ref.read(folderDaoProvider).softDelete(folder.uuid);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('"${folder.name}" moved to trash'),
        duration: const Duration(seconds: 5),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            ref.read(folderDaoProvider).undoDelete(folder.uuid);
          },
        ),
      ),
    );
  }
}

class _NameDialog extends StatefulWidget {
  final String title;
  final String initial;

  const _NameDialog({required this.title, required this.initial});

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initial)
      ..selection = TextSelection(
        baseOffset: 0,
        extentOffset: widget.initial.length,
      );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          labelText: 'Name',
          border: OutlineInputBorder(),
        ),
        onSubmitted: (value) => Navigator.of(context).pop(value.trim()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
