// notepad_app — editor toolbar.
//
// Spec §7.2:   features/editor/widgets/editor_toolbar.dart.
// Spec §13 M2 (Markdown-first path): "Custom toolbar with: bold (**text**),
// italic (*text*), strikethrough (~~text~~), headings (#/##/###), ordered
// list, bullet list, task list (- [ ]), quote (>), code block (```), link,
// image, RTL/LTR toggle."
//
// The toolbar is a horizontal scrollable strip of IconButton + PopupMenuButton
// entries. All text manipulation is delegated to MarkdownOps so the widget
// stays presentational.
//
// RTL/LTR toggle is a per-note setting (spec §6.3): tapping the direction
// button cycles Auto → LTR → RTL → Auto and immediately persists via
// [onDirectionChanged]. The editor widget rebuilds with the new Directionality.

import 'package:flutter/material.dart';

import '../controllers/markdown_ops.dart';

/// The per-note text direction options. Stored as TEXT in the Notes table
/// (spec §6.1: 'ltr' | 'rtl' | 'auto').
enum NoteTextDirection {
  auto('auto'),
  ltr('ltr'),
  rtl('rtl');

  const NoteTextDirection(this.wireValue);
  final String wireValue;

  static NoteTextDirection fromWire(String? raw) {
    return switch (raw) {
      'ltr' => NoteTextDirection.ltr,
      'rtl' => NoteTextDirection.rtl,
      _ => NoteTextDirection.auto,
    };
  }

  /// Map to Flutter's [TextDirection] for the [Directionality] wrapper. Auto
  /// resolves to LTR at the widget level — Flutter's Bidi algorithm handles
  /// per-line direction inside TextField and Markdown widgets regardless of
  /// the wrapper, so this only controls the default alignment and the
  /// trailing side of trailing widgets.
  TextDirection get flutterDirection => switch (this) {
        NoteTextDirection.ltr => TextDirection.ltr,
        NoteTextDirection.rtl => TextDirection.rtl,
        NoteTextDirection.auto => TextDirection.ltr,
      };

  NoteTextDirection get next => switch (this) {
        NoteTextDirection.auto => NoteTextDirection.ltr,
        NoteTextDirection.ltr => NoteTextDirection.rtl,
        NoteTextDirection.rtl => NoteTextDirection.auto,
      };
}

class EditorToolbar extends StatelessWidget {
  final MarkdownOps ops;
  final NoteTextDirection direction;
  final ValueChanged<NoteTextDirection> onDirectionChanged;

  const EditorToolbar({
    required this.ops,
    required this.direction,
    required this.onDirectionChanged,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        border: Border(
          bottom: BorderSide(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: [
            _IconButton(
              tooltip: 'Bold (Ctrl+B)',
              icon: Icons.format_bold,
              onTap: ops.bold,
            ),
            _IconButton(
              tooltip: 'Italic (Ctrl+I)',
              icon: Icons.format_italic,
              onTap: ops.italic,
            ),
            _IconButton(
              tooltip: 'Strikethrough',
              icon: Icons.format_strikethrough,
              onTap: ops.strikethrough,
            ),
            _IconButton(
              tooltip: 'Inline code',
              icon: Icons.code,
              onTap: ops.inlineCode,
            ),
            const _Divider(),
            PopupMenuButton<String>(
              tooltip: 'Headings',
              icon: const Icon(Icons.title),
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'h1', child: Text('Heading 1')),
                PopupMenuItem(value: 'h2', child: Text('Heading 2')),
                PopupMenuItem(value: 'h3', child: Text('Heading 3')),
              ],
              onSelected: (v) => switch (v) {
                'h1' => ops.heading1(),
                'h2' => ops.heading2(),
                'h3' => ops.heading3(),
                _ => null,
              },
            ),
            _IconButton(
              tooltip: 'Bullet list',
              icon: Icons.format_list_bulleted,
              onTap: ops.bulletList,
            ),
            _IconButton(
              tooltip: 'Numbered list',
              icon: Icons.format_list_numbered,
              onTap: ops.orderedList,
            ),
            _IconButton(
              tooltip: 'Task list',
              icon: Icons.check_box_outlined,
              onTap: ops.taskList,
            ),
            _IconButton(
              tooltip: 'Quote',
              icon: Icons.format_quote,
              onTap: ops.blockquote,
            ),
            _IconButton(
              tooltip: 'Code block',
              icon: Icons.data_object,
              onTap: ops.codeBlock,
            ),
            const _Divider(),
            _IconButton(
              tooltip: 'Link',
              icon: Icons.link,
              onTap: () => _showLinkDialog(context),
            ),
            _IconButton(
              tooltip: 'Image',
              icon: Icons.image_outlined,
              onTap: () => _showImageDialog(context),
            ),
            const _Divider(),
            _DirectionButton(
              direction: direction,
              onChanged: onDirectionChanged,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showLinkDialog(BuildContext context) async {
    final result = await showDialog<_LinkInput>(
      context: context,
      builder: (context) => const _LinkDialog(),
    );
    if (result == null) return;
    ops.link(result.text, result.url);
  }

  Future<void> _showImageDialog(BuildContext context) async {
    final result = await showDialog<_LinkInput>(
      context: context,
      builder: (context) => const _ImageDialog(),
    );
    if (result == null) return;
    ops.image(result.text, result.url);
  }
}

class _IconButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  const _IconButton({
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      icon: Icon(icon),
      visualDensity: VisualDensity.compact,
      onPressed: onTap,
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: VerticalDivider(
        width: 8,
        indent: 8,
        endIndent: 8,
        color: Theme.of(context).colorScheme.outlineVariant,
      ),
    );
  }
}

class _DirectionButton extends StatelessWidget {
  final NoteTextDirection direction;
  final ValueChanged<NoteTextDirection> onChanged;

  const _DirectionButton({required this.direction, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final (icon, label) = switch (direction) {
      NoteTextDirection.auto => (Icons.auto_mode, 'Auto'),
      NoteTextDirection.ltr => (Icons.format_textdirection_l_to_r, 'LTR'),
      NoteTextDirection.rtl => (Icons.format_textdirection_r_to_l, 'RTL'),
    };
    return PopupMenuButton<NoteTextDirection>(
      tooltip: 'Text direction: $label',
      icon: Icon(icon),
      onSelected: onChanged,
      itemBuilder: (context) => const [
        PopupMenuItem(
          value: NoteTextDirection.auto,
          child: Row(children: [
            Icon(Icons.auto_mode),
            SizedBox(width: 8),
            Text('Auto'),
          ]),
        ),
        PopupMenuItem(
          value: NoteTextDirection.ltr,
          child: Row(children: [
            Icon(Icons.format_textdirection_l_to_r),
            SizedBox(width: 8),
            Text('LTR'),
          ]),
        ),
        PopupMenuItem(
          value: NoteTextDirection.rtl,
          child: Row(children: [
            Icon(Icons.format_textdirection_r_to_l),
            SizedBox(width: 8),
            Text('RTL'),
          ]),
        ),
      ],
    );
  }
}

class _LinkInput {
  final String text;
  final String url;
  const _LinkInput(this.text, this.url);
}

class _LinkDialog extends StatefulWidget {
  const _LinkDialog();

  @override
  State<_LinkDialog> createState() => _LinkDialogState();
}

class _LinkDialogState extends State<_LinkDialog> {
  final _textCtrl = TextEditingController();
  final _urlCtrl = TextEditingController();

  @override
  void dispose() {
    _textCtrl.dispose();
    _urlCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Insert link'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _textCtrl,
            decoration: const InputDecoration(
              labelText: 'Link text (optional)',
              hintText: 'The clickable words',
              border: OutlineInputBorder(),
            ),
            autofocus: true,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _urlCtrl,
            decoration: const InputDecoration(
              labelText: 'URL',
              hintText: 'https://example.com',
              border: OutlineInputBorder(),
            ),
            keyboardType: TextInputType.url,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context)
              .pop(_LinkInput(_textCtrl.text.trim(), _urlCtrl.text.trim())),
          child: const Text('Insert'),
        ),
      ],
    );
  }
}

class _ImageDialog extends StatefulWidget {
  const _ImageDialog();

  @override
  State<_ImageDialog> createState() => _ImageDialogState();
}

class _ImageDialogState extends State<_ImageDialog> {
  final _altCtrl = TextEditingController();
  final _urlCtrl = TextEditingController();

  @override
  void dispose() {
    _altCtrl.dispose();
    _urlCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Insert image'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _altCtrl,
            decoration: const InputDecoration(
              labelText: 'Alt text (optional)',
              border: OutlineInputBorder(),
            ),
            autofocus: true,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _urlCtrl,
            decoration: const InputDecoration(
              labelText: 'Image path or URL',
              helperText: 'M3 will add image picking; for now paste a path.',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context)
              .pop(_LinkInput(_altCtrl.text.trim(), _urlCtrl.text.trim())),
          child: const Text('Insert'),
        ),
      ],
    );
  }
}
