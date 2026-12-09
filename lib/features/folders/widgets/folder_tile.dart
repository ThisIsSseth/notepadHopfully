// notepad_app — folder tile widget.
//
// Spec §7.2: features/folders/widgets/folder_tile.dart.
// Spec §13 M1: Folder CRUD UI — list, create, rename, delete with undo.
// The tile itself shows name + note count; rename and delete are surfaced via
// a popup menu so the tile does not need to host its own dialog wiring.
//
// Plain StatelessWidget: the tile is a presentational leaf. M3 may swap to
// ConsumerWidget when it wires a reactive note-count stream per folder.

import 'package:flutter/material.dart';

import '../../../data/database/tables.dart';

class FolderTile extends StatelessWidget {
  final Folder folder;
  final int noteCount;
  final VoidCallback onTap;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  const FolderTile({
    required this.folder,
    required this.noteCount,
    required this.onTap,
    required this.onRename,
    required this.onDelete,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: ListTile(
        onTap: onTap,
        leading: const Icon(Icons.folder_outlined),
        title: Text(
          folder.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleMedium,
        ),
        subtitle: Text(
          '$noteCount ${noteCount == 1 ? 'note' : 'notes'}',
          style: theme.textTheme.bodySmall,
        ),
        trailing: PopupMenuButton<_FolderAction>(
          tooltip: 'Folder actions',
          onSelected: (action) {
            switch (action) {
              case _FolderAction.rename:
                onRename();
              case _FolderAction.delete:
                onDelete();
            }
          },
          itemBuilder: (context) => const [
            PopupMenuItem(
              value: _FolderAction.rename,
              child: ListTile(
                leading: Icon(Icons.edit_outlined),
                title: Text('Rename'),
                dense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
            PopupMenuItem(
              value: _FolderAction.delete,
              child: ListTile(
                leading: Icon(Icons.delete_outline),
                title: Text('Delete'),
                dense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _FolderAction { rename, delete }
