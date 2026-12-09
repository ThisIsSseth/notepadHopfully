// notepad_app — note tile widget.
//
// Spec §7.2:   features/notes/widgets/note_tile.dart.
// Spec §13 M1: Note CRUD UI — list within folder, create, delete with undo,
//              open in editor placeholder.

import 'package:flutter/material.dart';

import '../../../data/database/tables.dart';

class NoteTile extends StatelessWidget {
  final Note note;
  final VoidCallback onTap;
  final VoidCallback onTogglePin;
  final VoidCallback onDelete;

  const NoteTile({
    required this.note,
    required this.onTap,
    required this.onTogglePin,
    required this.onDelete,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Spec §6.1: content_text is the plain-text extraction of body content.
    // M2 produces real content; show a one-line preview with the relative
    // update time. If the body is empty, fall back to just the timestamp so
    // new notes don't show an awkward leading separator.
    final updated = DateTime.fromMillisecondsSinceEpoch(note.updatedAt);
    final bodyPreview = note.contentText.trim();
    final subtitle = bodyPreview.isEmpty
        ? _formatRelative(updated)
        : '$bodyPreview\n${_formatRelative(updated)}';

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: ListTile(
        onTap: onTap,
        leading: IconButton(
          tooltip: note.pinned ? 'Unpin' : 'Pin',
          icon: Icon(
            note.pinned ? Icons.push_pin : Icons.push_pin_outlined,
            color: note.pinned ? theme.colorScheme.primary : null,
          ),
          onPressed: onTogglePin,
        ),
        title: Text(
          note.title.isEmpty ? '(Untitled)' : note.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: note.pinned ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
        subtitle: Text(
          subtitle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall,
        ),
        isThreeLine: bodyPreview.isNotEmpty,
        trailing: PopupMenuButton<_NoteAction>(
          tooltip: 'Note actions',
          onSelected: (action) {
            switch (action) {
              case _NoteAction.togglePin:
                onTogglePin();
              case _NoteAction.delete:
                onDelete();
            }
          },
          itemBuilder: (context) => [
            PopupMenuItem(
              value: _NoteAction.togglePin,
              child: ListTile(
                leading: Icon(
                  note.pinned ? Icons.push_pin : Icons.push_pin_outlined,
                ),
                title: Text(note.pinned ? 'Unpin' : 'Pin to top'),
                dense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
            const PopupMenuItem(
              value: _NoteAction.delete,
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

  // Spec §6.3 design notes mention `created_at` and `updated_at` are useful
  // for display and sorting. A full relative-time formatter belongs in M2;
  // this is intentionally compact.
  static String _formatRelative(DateTime time) {
    final now = DateTime.now();
    final delta = now.difference(time);
    if (delta.inMinutes < 1) return 'just now';
    if (delta.inMinutes < 60) return '${delta.inMinutes} min ago';
    if (delta.inHours < 24) return '${delta.inHours} h ago';
    if (delta.inDays < 7) return '${delta.inDays} d ago';
    final y = time.year.toString().padLeft(4, '0');
    final m = time.month.toString().padLeft(2, '0');
    final d = time.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}

enum _NoteAction { togglePin, delete }
