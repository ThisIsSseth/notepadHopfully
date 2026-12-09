// notepad_app — editor page.
//
// Spec §7.2:   features/editor/widgets/note_editor_page.dart hosts the editor
//              + toolbar. M1 hosts a placeholder body; M2 swaps in the
//              Markdown-first editor (TextField + flutter_markdown + a
//              toolbar that inserts Markdown syntax, per spec §4.5).
// Spec §13 M1: "Auto-save scaffolding (debounce 1500ms, no editor content
//              yet — title only)."
// Spec §13 M1 exit criteria: "Notes have title-only content; editor is a
//              placeholder."
//
// What this page does in M1:
//   - Loads the note by UUID.
//   - Shows an editable title in the AppBar (a TextField, not the standard
//     AppBar title Text).
//   - Shows a non-interactive body placeholder that describes the M2 plan.
//   - Wires EditorController for debounced title autosave.
//   - Force-flushes pending saves on back navigation.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/database/tables.dart';
import '../../notes/providers/note_providers.dart';
import '../controllers/editor_controller.dart';
import '../providers/editor_providers.dart';

class NoteEditorPage extends ConsumerStatefulWidget {
  final String noteUuid;

  const NoteEditorPage({required this.noteUuid, super.key});

  @override
  ConsumerState<NoteEditorPage> createState() => _NoteEditorPageState();
}

class _NoteEditorPageState extends ConsumerState<NoteEditorPage> {
  EditorController? _controller;
  bool _seeded = false;

  @override
  void dispose() {
    // Force-flush before the controller is torn down so a back-press during
    // the 1500 ms debounce window still persists the title.
    _controller?.flushPending();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final noteAsync = ref.watch(noteByUuidProvider(widget.noteUuid));
    final controller =
        ref.watch(editorControllerProvider(widget.noteUuid));
    _controller = controller;

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) {
          await controller.flushPending();
        }
      },
      child: noteAsync.when(
        data: (note) {
          if (note == null) {
            return _missingNoteScaffold(context);
          }
          if (!_seeded) {
            // Seed once after the note loads; attachRef disables the listener
            // during seeding so it does not look like a user edit.
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              controller.attachRef(ref, initialTitle: note.title);
              setState(() => _seeded = true);
            });
          }
          return _editorScaffold(context, controller, note);
        },
        loading: () => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
        error: (error, _) => Scaffold(
          appBar: AppBar(),
          body: Center(child: Text('Could not load note: $error')),
        ),
      ),
    );
  }

  Widget _editorScaffold(
    BuildContext context,
    EditorController controller,
    Note note,
  ) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: TextField(
            controller: controller.titleController,
            decoration: const InputDecoration(
              border: InputBorder.none,
              hintText: 'Title',
            ),
            style: theme.textTheme.titleLarge,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => controller.flushPending(),
          ),
        ),
        actions: [
          _SaveIndicator(controller: controller),
          IconButton(
            tooltip: 'Done',
            icon: const Icon(Icons.check),
            onPressed: () async {
              await controller.flushPending();
              if (context.mounted) context.go('/');
            },
          ),
        ],
      ),
      // Spec §13 M1: editor is a placeholder.
      body: _PlaceholderBody(note: note),
    );
  }

  Widget _missingNoteScaffold(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.search_off, size: 48),
              const SizedBox(height: 12),
              Text('Note not found',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => context.go('/'),
                child: const Text('Back to folders'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SaveIndicator extends StatelessWidget {
  final EditorController controller;

  const _SaveIndicator({required this.controller});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final saved = controller.lastSavedAt;
        final text = saved == null
            ? 'Not saved yet'
            : 'Saved ${_formatRelative(saved)}';
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Center(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        );
      },
    );
  }

  static String _formatRelative(DateTime time) {
    final delta = DateTime.now().difference(time);
    if (delta.inSeconds < 5) return 'just now';
    if (delta.inMinutes < 1) return '${delta.inSeconds}s ago';
    if (delta.inMinutes < 60) return '${delta.inMinutes}m ago';
    return '${delta.inHours}h ago';
  }
}

class _PlaceholderBody extends StatelessWidget {
  final Note note;

  const _PlaceholderBody({required this.note});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.edit_note_outlined,
              size: 64,
              color: theme.colorScheme.outline,
            ),
            const SizedBox(height: 16),
            Text(
              'Editor lands in M2',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'The body of this note is intentionally empty for now.\n'
              'M2 will swap in the Markdown-first editor '
              '(flutter_markdown + TextField + a toolbar with bold/italic/'
              'headings/lists/code/RTL toggle).\n\n'
              'This note is already saved to the database with '
              "content_format='${note.contentFormat}' and "
              "text_direction='${note.textDirection}'.",
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
