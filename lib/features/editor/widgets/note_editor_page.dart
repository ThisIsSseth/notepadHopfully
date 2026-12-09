// notepad_app — editor page.
//
// Spec §7.2:    features/editor/widgets/note_editor_page.dart hosts the
//               editor + toolbar.
// Spec §13 M1:  Auto-save scaffolding (debounce 1500ms, title only) — done.
// Spec §13 M2:  Rich Markdown-first editor with toolbar, per-note
//               text_direction, Ctrl+B/I/S shortcuts.
//
// Layout:
//   - AppBar: editable title TextField + "Saved Xs ago" indicator + Done.
//   - Body: RichTextEditor (toolbar + adaptive split/tab editor + preview).
//   - Shortcuts widget wraps the body to intercept Ctrl+B/I/S.
//
// The editor controller is shared between the page and RichTextEditor via
// Riverpod's family provider; the body TextEditingController lives on the
// controller so it survives a layout rebuild (e.g., width change between
// split view and tabbed view) without losing cursor position.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/database/tables.dart';
import '../../notes/providers/note_providers.dart';
import '../../settings/providers/settings_providers.dart';
import '../controllers/editor_controller.dart';
import '../controllers/markdown_ops.dart';
import '../providers/editor_providers.dart';
import '../widgets/editor_toolbar.dart' show NoteTextDirection;
import '../widgets/rich_text_editor.dart';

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
    // the 1500 ms debounce window still persists the title and body.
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
            // Seed once after the note loads; attachRef disables the listeners
            // during seeding so the seed values do not look like user edits.
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              controller.attachRef(
                ref,
                initialTitle: note.title,
                initialContent: note.content,
                initialDirection:
                    NoteTextDirection.fromWire(note.textDirection),
              );
              setState(() => _seeded = true);
            });
          }
          return _editorScaffold(context, controller);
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

  Widget _editorScaffold(BuildContext context, EditorController controller) {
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
            textInputAction: TextInputAction.next,
            onSubmitted: (_) => controller.flushPending(),
          ),
        ),
        actions: [
          _SaveIndicator(controller: controller),
          IconButton(
            tooltip: 'Done (Ctrl+S)',
            icon: const Icon(Icons.check),
            onPressed: () async {
              await controller.flushPending();
              if (context.mounted) context.go('/');
            },
          ),
        ],
      ),
      body: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          return Shortcuts(
            shortcuts: editorShortcuts(),
            child: Actions(
              actions: {
                BoldIntent: CallbackAction<BoldIntent>(
                  onInvoke: (_) {
                    // The toolbar's MarkdownOps instance lives inside
                    // RichTextEditor; we cannot reach it from here without
                    // plumbing it back up. Instead, the Shortcut fires the
                    // toolbar's bold button via the controller's body
                    // controller through a fresh MarkdownOps. This is cheap
                    // to construct and avoids a long-lived callback.
                    MarkdownOps(controller.bodyController).bold();
                    return null;
                  },
                ),
                ItalicIntent: CallbackAction<ItalicIntent>(
                  onInvoke: (_) {
                    MarkdownOps(controller.bodyController).italic();
                    return null;
                  },
                ),
                SaveIntent: CallbackAction<SaveIntent>(
                  onInvoke: (_) async {
                    await controller.flushPending();
                    return null;
                  },
                ),
              },
              child: RichTextEditor(
                bodyController: controller.bodyController,
                direction: controller.direction,
                onDirectionChanged: controller.setDirection,
                defaultFontFamily: ref.watch(defaultEditorFontProvider).family,
              ),
            ),
          );
        },
      ),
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
