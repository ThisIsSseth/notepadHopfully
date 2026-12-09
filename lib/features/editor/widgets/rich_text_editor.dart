// notepad_app — the Markdown-first rich-text editor widget.
//
// Spec §7.2:    features/editor/widgets/rich_text_editor.dart.
// Spec §4.5:    Markdown-first path chosen for v1 — storage as Markdown text,
//               rendering via flutter_markdown, editing via a plain TextField
//               with a toolbar that inserts Markdown syntax.
// Spec §13 M2:  per-note text_direction setting (auto/ltr/rtl); Vazirmatn
//               bundled as default for RTL content.
//
// Layout is adaptive:
//   - Wide screens (>=900 px, typically desktop): split view with the editor
//     on the left and a live Markdown preview on the right.
//   - Narrow screens (phones): a SegmentedButton at the top switches between
//     Edit and Preview modes so each gets the full screen.
//
// Directionality: the whole editor is wrapped in a Directionality widget whose
// textDirection comes from the note's `text_direction` column. Flutter's Bidi
// algorithm still handles mixed-direction lines correctly inside TextField
// and Markdown widgets; the wrapper just sets the default alignment and the
// trailing side of trailing widgets.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

import '../../../app/theme/fonts.dart';
import '../controllers/markdown_ops.dart';
import 'editor_toolbar.dart';

class RichTextEditor extends StatefulWidget {
  final TextEditingController bodyController;
  final NoteTextDirection direction;
  final ValueChanged<NoteTextDirection> onDirectionChanged;
  final String? defaultFontFamily;

  const RichTextEditor({
    required this.bodyController,
    required this.direction,
    required this.onDirectionChanged,
    this.defaultFontFamily,
    super.key,
  });

  @override
  State<RichTextEditor> createState() => _RichTextEditorState();
}

class _RichTextEditorState extends State<RichTextEditor> {
  late MarkdownOps _ops;
  bool _preview = false;

  @override
  void initState() {
    super.initState();
    _ops = MarkdownOps(widget.bodyController);
    widget.bodyController.addListener(_onBodyChanged);
  }

  @override
  void didUpdateWidget(covariant RichTextEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.bodyController != widget.bodyController) {
      oldWidget.bodyController.removeListener(_onBodyChanged);
      widget.bodyController.addListener(_onBodyChanged);
      _ops = MarkdownOps(widget.bodyController);
    }
  }

  @override
  void dispose() {
    widget.bodyController.removeListener(_onBodyChanged);
    super.dispose();
  }

  void _onBodyChanged() {
    if (!_preview) return;
    // Refresh preview while in preview mode. setState on every keystroke is
    // expensive; in practice the user is not editing while in preview mode,
    // so this only fires on programmatic updates.
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // EditorFontOption.system stores family = '' (empty string). Treat that
    // the same as null — fall back to direction-based selection so RTL notes
    // still get Vazirmatn by default unless the user explicitly picked a
    // different family.
    final rawFont = widget.defaultFontFamily;
    final effectiveFont =
        (rawFont == null || rawFont.isEmpty) ? _fontForDirection(widget.direction) : rawFont;

    return Directionality(
      textDirection: widget.direction.flutterDirection,
      child: Column(
        children: [
          EditorToolbar(
            ops: _ops,
            direction: widget.direction,
            onDirectionChanged: widget.onDirectionChanged,
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 900;
                if (wide) {
                  return _SplitView(
                    bodyController: widget.bodyController,
                    preview: true,
                    font: effectiveFont,
                    direction: widget.direction,
                  );
                }
                return _TabbedView(
                  bodyController: widget.bodyController,
                  preview: _preview,
                  onToggle: (p) => setState(() => _preview = p),
                  font: effectiveFont,
                  direction: widget.direction,
                  theme: theme,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  static String _fontForDirection(NoteTextDirection dir) {
    return switch (dir) {
      NoteTextDirection.rtl => AppFonts.persian,
      NoteTextDirection.ltr => AppFonts.latin,
      NoteTextDirection.auto => AppFonts.latin,
    };
  }
}

/// Wide-screen layout: editor + side-by-side preview.
class _SplitView extends StatelessWidget {
  final TextEditingController bodyController;
  final bool preview;
  final String font;
  final NoteTextDirection direction;

  const _SplitView({
    required this.bodyController,
    required this.preview,
    required this.font,
    required this.direction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: _EditorPane(
            controller: bodyController,
            font: font,
            direction: direction,
          ),
        ),
        VerticalDivider(width: 1, color: theme.colorScheme.outlineVariant),
        Expanded(
          flex: 2,
          child: _PreviewPane(
            content: bodyController.text,
            font: font,
            direction: direction,
          ),
        ),
      ],
    );
  }
}

/// Narrow-screen layout: SegmentedButton toggles Edit / Preview.
class _TabbedView extends StatelessWidget {
  final TextEditingController bodyController;
  final bool preview;
  final ValueChanged<bool> onToggle;
  final String font;
  final NoteTextDirection direction;
  final ThemeData theme;

  const _TabbedView({
    required this.bodyController,
    required this.preview,
    required this.onToggle,
    required this.font,
    required this.direction,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: SegmentedButton<bool>(
            segments: const [
              ButtonSegment(
                value: false,
                icon: Icon(Icons.edit),
                label: Text('Edit'),
              ),
              ButtonSegment(
                value: true,
                icon: Icon(Icons.visibility_outlined),
                label: Text('Preview'),
              ),
            ],
            selected: {preview},
            onSelectionChanged: (s) => onToggle(s.first),
          ),
        ),
        Expanded(
          child: preview
              ? _PreviewPane(
                  content: bodyController.text,
                  font: font,
                  direction: direction,
                )
              : _EditorPane(
                  controller: bodyController,
                  font: font,
                  direction: direction,
                ),
        ),
      ],
    );
  }
}

class _EditorPane extends StatelessWidget {
  final TextEditingController controller;
  final String font;
  final NoteTextDirection direction;

  const _EditorPane({
    required this.controller,
    required this.font,
    required this.direction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: TextField(
        controller: controller,
        maxLines: null,
        expands: true,
        textInputAction: TextInputAction.newline,
        // Soft keyboard Enter inserts a newline; no done action since this
        // is a multi-line editor.
        style: theme.textTheme.bodyLarge?.copyWith(
          fontFamily: font,
          // Slightly relaxed line height for readability.
          height: 1.5,
        ),
        textAlign: direction == NoteTextDirection.rtl
            ? TextAlign.right
            : TextAlign.left,
        decoration: const InputDecoration(
          border: InputBorder.none,
          hintText: 'Start writing…\n\n'
              'Toolbar above inserts Markdown syntax. Use the direction '
              'button for RTL/LTR.',
        ),
        // Capitalize the first letter of each sentence for natural prose.
        textCapitalization: TextCapitalization.sentences,
      ),
    );
  }
}

class _PreviewPane extends StatelessWidget {
  final String content;
  final String font;
  final NoteTextDirection direction;

  const _PreviewPane({
    required this.content,
    required this.font,
    required this.direction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (content.trim().isEmpty) {
      return Center(
        child: Text(
          'Nothing to preview yet.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
          ),
        ),
      );
    }
    return Directionality(
      textDirection: direction.flutterDirection,
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: MarkdownBody(
          data: content,
          selectable: true,
          styleSheet: MarkdownStyleSheet.fromTheme(theme).copyWith(
            p: theme.textTheme.bodyLarge?.copyWith(
              fontFamily: font,
              height: 1.6,
            ),
            h1: theme.textTheme.headlineSmall?.copyWith(fontFamily: font),
            h2: theme.textTheme.titleLarge?.copyWith(fontFamily: font),
            h3: theme.textTheme.titleMedium?.copyWith(fontFamily: font),
            code: theme.textTheme.bodyMedium?.copyWith(
              fontFamily: AppFonts.mono,
              // Spec §12.4: code blocks use a monospace family.
              backgroundColor:
                  theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.7),
            ),
            codeblockDecoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest
                  .withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(8),
            ),
            blockquoteDecoration: BoxDecoration(
              border: Border(
                right: direction == NoteTextDirection.rtl
                    ? BorderSide(
                        color: theme.colorScheme.outlineVariant, width: 2)
                    : BorderSide.none,
                left: direction != NoteTextDirection.rtl
                    ? BorderSide(
                        color: theme.colorScheme.outlineVariant, width: 2)
                    : BorderSide.none,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Intent declarations for desktop keyboard shortcuts. Wired into the editor
// page's Shortcuts widget; the actions invoke MarkdownOps methods or
// EditorController.flushPending.

class BoldIntent extends Intent {
  const BoldIntent();
}

class ItalicIntent extends Intent {
  const ItalicIntent();
}

class SaveIntent extends Intent {
  const SaveIntent();
}

/// Map of shortcuts to intents, ready to pass to a `Shortcuts` widget.
Map<ShortcutActivator, Intent> editorShortcuts() {
  return const {
    SingleActivator(LogicalKeyboardKey.keyB, control: true): BoldIntent(),
    SingleActivator(LogicalKeyboardKey.keyI, control: true): ItalicIntent(),
    SingleActivator(LogicalKeyboardKey.keyS, control: true): SaveIntent(),
  };
}
