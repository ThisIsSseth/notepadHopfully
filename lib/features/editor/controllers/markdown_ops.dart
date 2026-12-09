// notepad_app — Markdown text manipulation helpers.
//
// Spec §13 M2 (Markdown-first path): "Custom toolbar with: bold (**text**),
// italic (*text*), strikethrough (~~text~~), headings (#/##/###), ordered
// list, bullet list, task list (- [ ]), quote (>), code block (```), link,
// image, RTL/LTR toggle."
//
// This file is the pure logic behind the toolbar. The toolbar widget
// (editor_toolbar.dart) holds a MarkdownOps instance and calls these methods
// on tap. Logic is separated from presentation so it can be unit-tested
// without a widget tree.

import 'package:flutter/widgets.dart';

/// Direction-aware operations on a [TextEditingController] that produce
/// Markdown-formatted text.
///
/// All methods are no-ops when the controller's selection is invalid.
class MarkdownOps {
  MarkdownOps(this.controller);

  final TextEditingController controller;

  /// Wrap the current selection in [prefix] + [suffix].
  ///
  /// - With a non-empty selection: inserts `prefix + selected + suffix` and
  ///   keeps the original selected text selected (now between the wrappers).
  /// - With an empty selection: inserts `prefix + suffix` and places the
  ///   cursor between them, ready for the user to type the wrapped text.
  void wrap(String prefix, {String suffix = ''}) {
    final sel = controller.selection;
    if (!sel.isValid) return;
    final text = controller.text;
    final start = sel.start;
    final end = sel.end;
    final selected = sel.textInside(text);

    final newText =
        text.substring(0, start) + prefix + selected + suffix + text.substring(end);

    final TextSelection newSel;
    if (selected.isNotEmpty) {
      newSel = TextSelection(
        baseOffset: start + prefix.length,
        extentOffset: start + prefix.length + selected.length,
      );
    } else {
      newSel = TextSelection.collapsed(offset: start + prefix.length);
    }

    controller.value = TextEditingValue(
      text: newText,
      selection: newSel,
      composing: TextRange.empty,
    );
  }

  /// Prefix each line that intersects the current selection with [linePrefix].
  ///
  /// If the selection is empty, the current line is prefixed. If the selection
  /// spans multiple lines, every line in the span is prefixed. The resulting
  /// selection covers the same logical content (line block) extended by the
  /// prefixes.
  void prefixLines(String linePrefix) {
    final sel = controller.selection;
    if (!sel.isValid) return;
    final text = controller.text;
    final start = sel.start;

    // Find start of first line in selection.
    int lineStart = start;
    while (lineStart > 0 && text[lineStart - 1] != '\n') {
      lineStart--;
    }
    // Find end of last line in selection (exclusive — points at \n or EOF).
    int lineEnd = sel.end;
    while (lineEnd < text.length && text[lineEnd] != '\n') {
      lineEnd++;
    }

    final block = text.substring(lineStart, lineEnd);
    final lines = block.split('\n');
    final prefixed = lines.map((l) => linePrefix + l).join('\n');

    final newText =
        text.substring(0, lineStart) + prefixed + text.substring(lineEnd);
    controller.value = TextEditingValue(
      text: newText,
      selection: TextSelection(
        baseOffset: lineStart,
        extentOffset: lineStart + prefixed.length,
      ),
      composing: TextRange.empty,
    );
  }

  /// Insert [snippet] at the current cursor position, replacing any selection.
  /// Leaves the cursor at the end of the inserted text.
  void insert(String snippet) {
    final sel = controller.selection;
    if (!sel.isValid) return;
    final text = controller.text;
    final newText =
        text.substring(0, sel.start) + snippet + text.substring(sel.end);
    controller.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: sel.start + snippet.length),
      composing: TextRange.empty,
    );
  }

  // ---- Inline formatters -----------------------------------------------

  void bold() => wrap('**', suffix: '**');
  void italic() => wrap('*', suffix: '*');
  void strikethrough() => wrap('~~', suffix: '~~');
  void inlineCode() => wrap('`', suffix: '`');

  // ---- Block formatters ------------------------------------------------

  void heading1() => prefixLines('# ');
  void heading2() => prefixLines('## ');
  void heading3() => prefixLines('### ');
  void bulletList() => prefixLines('- ');
  void orderedList() => prefixLines('1. ');
  void taskList() => prefixLines('- [ ] ');
  void blockquote() => prefixLines('> ');

  /// Code block. With a selection, wraps the selection in ``` fences on
  /// their own lines. Without a selection, inserts an empty fence pair and
  /// places the cursor between them.
  void codeBlock() {
    final sel = controller.selection;
    if (!sel.isValid) return;
    final text = controller.text;
    final selected = sel.textInside(text);

    if (selected.isEmpty) {
      final start = sel.start;
      final newText = text.substring(0, start) +
          '```\n\n```' +
          text.substring(sel.end);
      // Cursor goes on the empty line inside the fence.
      controller.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: start + 4),
        composing: TextRange.empty,
      );
    } else {
      // Wrap selection: ```\n<selected>\n```
      final start = sel.start;
      final end = sel.end;
      final newText = text.substring(0, start) +
          '```\n' +
          selected +
          '\n```' +
          text.substring(end);
      controller.value = TextEditingValue(
        text: newText,
        selection: TextSelection(
          baseOffset: start + 4,
          extentOffset: start + 4 + selected.length,
        ),
        composing: TextRange.empty,
      );
    }
  }

  // ---- Link / image ----------------------------------------------------

  /// Insert `[text](url)`. The caller is responsible for collecting the
  /// [text] and [url] (typically via a dialog). If [text] is empty, the
  /// cursor lands inside the brackets; otherwise it lands after the link.
  void link(String text, String url) {
    if (text.isEmpty) {
      // Inserted string is `[](url)` — 4 + url.length chars. After insert
      // the cursor sits one past the `)`. We want it inside the brackets
      // (offset +1 from the start of the insert), so subtract url.length + 3.
      insert('[]($url)');
      final pos = controller.selection.start;
      controller.selection =
          TextSelection.collapsed(offset: pos - url.length - 3);
    } else {
      insert('[$text]($url)');
    }
  }

  /// Insert `![alt](url)`. Same cursor behavior as [link].
  void image(String alt, String url) {
    if (alt.isEmpty) {
      // Inserted string is `![](url)` — 5 + url.length chars. After insert
      // the cursor sits one past the `)`. We want it inside the brackets
      // (offset +2 from the start of the insert), so subtract url.length + 3.
      insert('![]($url)');
      final pos = controller.selection.start;
      controller.selection =
          TextSelection.collapsed(offset: pos - url.length - 3);
    } else {
      insert('![$alt]($url)');
    }
  }
}
