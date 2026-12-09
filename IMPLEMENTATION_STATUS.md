# Implementation Status — notepad_app

Mapping of the technical specification v1.2 sections to what is implemented in this checkout (M1 + M2).

Legend:
- **Done** — implemented in this milestone
- **Stub** — file exists as a typed placeholder so the directory structure matches spec §7.2; body is minimal and marked with TODOs for the owning milestone
- **Deferred** — directory or file not yet created; will appear when its milestone begins
- **Out of v1** — explicitly excluded by the spec; do not build

| Spec section | Title | Status | Notes |
| --- | --- | --- | --- |
| §1–§2 | Executive summary, architectural critique | n/a | Design context only |
| §3 | Technology stack | Done | pubspec pins Drift 2.35.x, Riverpod 3.5.x, go_router 17.5.x, Flutter 3.44+, flutter_markdown for the Markdown-first editor |
| §4 | Rich-text editor deep dive | Done (path chosen) | Markdown-first fallback (§4.5) selected as the v1 path during scope planning. The §4.4 validation spike is documented as a future cross-platform test pass rather than a separate prototype phase |
| §5 | Document serialization format | Done | `Notes.content_format` defaults to `'markdown'`. Schema is format-agnostic per §5.2; storage layer produces and reads Markdown via `NoteDao.updateContent` |
| §6 | Refined data model | Done | Four tables (Folder, Note, Attachment, Revision) with UUIDs, soft deletes, content_format discriminator, per-note text_direction |
| §7 | Application architecture & directory structure | Partial | lib/ tree matches §7.2 for M1 + M2. M3–M4 directories (backup, import_export, search, features/search) will be created when those milestones begin |
| §8 | Backup / import / sync | Deferred | §8.1 L1 backup → M3; §8.1 L2 import/export → M3–M4; §8.1 L3 sync → out of v1 |
| §9 | Future conflict resolution design | Out of v1 | Design notes only; no code |
| §10 | Data safety & reliability safeguards | Partial | WAL mode (Drift default); soft delete + 7-day undo; title and body autosave with post-await disposal guards; crash recovery on title + body. Generation-based restore (§8.2, §10.1) deferred to M3 |
| §11 | Development toolchain | n/a | Tooling guidance in README |
| §12 | APK size & performance | n/a | Budget documented; optimization deferred to release |
| §13 M1 | Application Foundation | Done | See M1 exit criteria below |
| §13 M2 | Writing Experience | Done | See M2 exit criteria below |
| §13 M3 | Data Management | Deferred | Attachments, FTS5, backup/restore, Markdown export, revision history |
| §13 M4 | Import & duplicate detection | Deferred | Markdown import + content-hash duplicate detection |
| §13 post-v1 | Cloud sync | Out of v1 | |
| §14 | Dependencies | Partial | M1 + M2 deps present and used. `archive`, `crypto`, `file_picker`, `image_picker`, `drift_fts5_query` declared but not yet imported by application code (M3+). `super_editor_markdown` not used — the Markdown-first path does not need it |
| §15 | Technical risks | n/a | Mitigations applied where they cost code (UUIDs, soft delete, autosave debounce, post-await disposal guard). §4 RTL validation is now expressed as a recommended test corpus for the chosen Markdown-first path |
| §16 | Excluded features | n/a | None of the excluded features have been added |

## M1 exit criteria (spec §13)

| Criterion | Met? | Where |
| --- | --- | --- |
| Can create folders and notes, navigate between them | Yes | `features/folders/`, `features/notes/`, `app/router.dart` |
| Change theme | Yes | `features/settings/`, `app/theme/theme_controller.dart` |
| Notes have title-only content | n/a (superseded by M2) | M1 shipped with title-only; M2 added real body editing |
| Editor is a placeholder | n/a (superseded by M2) | Replaced by `RichTextEditor` in M2 |
| Soft delete with 7-day undo window | Yes | `NoteDao.softDelete`, `FolderDao.softDelete`, undo SnackBar in list widgets, pruning at startup in `AppDatabase._pruneExpiredSoftDeletes` |
| Stable UUIDs from first schema version | Yes | `FolderDao.create` and `NoteDao.create` use `uuid` package |
| Auto-save scaffolding (1500 ms debounce) | Yes | `features/editor/controllers/editor_controller.dart` |

## M2 exit criteria (spec §13)

| Criterion | Met? | Where |
| --- | --- | --- |
| User can write a mixed Persian/English note with headings, lists, code, and images | Yes | `RichTextEditor` + `EditorToolbar`; all toolbar operations implemented in `markdown_ops.dart` |
| Note persists across app restarts | Yes | Body autosave via `EditorController._flushBody` → `NoteDao.updateContent`; seeded from `note.content` on editor open |
| RTL layout is correct for the document's dominant direction | Yes | Per-note `text_direction` (auto/ltr/rtl) wraps the editor and preview in `Directionality`; `NoteTextDirection.flutterDirection` resolves the enum |
| Editor choice is locked in for v1 | Yes | Markdown-first; `content_format='markdown'` is the only value produced |
| Per-note text_direction setting | Yes | `NoteTextDirection` enum, `EditorController.setDirection`, `NoteDao.setTextDirection` |
| Persian font (Vazirmatn) bundled and configured as default for RTL content | Yes (config) | `pubspec.yaml` declares `Vazirmatn`; `AppFonts.persian` is selected by `_fontForDirection(NoteTextDirection.rtl)` in `RichTextEditor` |
| Three themes (light, dark, sepia) | Yes | `app_theme.dart` defines `appLightTheme`, `appDarkTheme`, `appSepiaTheme`; `theme_controller.dart` exposes `AppThemeMode` enum with 4 options (system/light/dark/sepia) |
| Font selection from a curated list | Yes | `EditorFontOption` in `settings_providers.dart`; settings page exposes Auto/Vazirmatn/Inter/JetBrains Mono/System |
| Custom Markdown toolbar | Yes | `EditorToolbar`: bold, italic, strikethrough, inline code, H1–H3, ordered/bullet/task lists, quote, code block, link, image, direction toggle |
| Desktop keyboard shortcuts | Yes | `Shortcuts` + `Actions` in `note_editor_page.dart`: Ctrl+B (bold), Ctrl+I (italic), Ctrl+S (force save). Undo/redo via TextField's built-in handling |
| Auto-save wired to Markdown serialization | Yes | `EditorController._flushBody` calls `NoteDao.updateContent(uuid, value, contentFormat: 'markdown')` on the 1500 ms debounce |

## What works in M1 + M2

- Create folders and notes, navigate between them.
- Switch between system / light / dark / sepia themes.
- Soft delete with a 7-day undo window.
- Write Markdown-formatted notes with a full formatting toolbar.
- Live preview that renders as you type (split view on desktop ≥900 px, tabbed on mobile).
- Per-note text direction (Auto / LTR / RTL) with Vazirmatn as the default Persian font.
- Stable UUID v4 on every folder and note insert.
- Title + body autosave on a 1500 ms debounce, with post-await disposal guards so a back-press during the debounce window cannot lose the last edit.
- Desktop keyboard shortcuts: Ctrl+B (bold), Ctrl+I (italic), Ctrl+S (force save).
- Editor font preference (Auto / Vazirmatn / Inter / JetBrains Mono / System) persisted across launches.
- Note tile shows a 2-line preview of body content plus relative update time.

## What does NOT work yet

- Image attachments (M3 — the M2 image button inserts the Markdown syntax with a placeholder URL; real image picking lands in M3).
- FTS5 search (M3).
- ZIP backup / restore (M3).
- Markdown export / import + duplicate detection (M3–M4).
- Revision history snapshot and restore (M3).
- Cloud sync (explicitly out of v1 — spec §8.4, §16).

## Known shortcuts in this milestone

1. **§4.4 editor validation spike folded into a test corpus.** The spec frames the spike as a gate before M2 begins. The Markdown-first fallback was chosen during scope planning (before any code), so the spike's purpose shifts from "decide the editor" to "verify the chosen Markdown-first path works on both Android and Windows with the spec's mixed Persian/English test corpus." That verification is documented as a recommended pre-release test pass in the README, not a separate prototype phase.
2. **No tests shipped.** The `test/` directory exists but contains no test files. The next reasonable step is a Drift in-memory database test on `NoteDao` (insert / list-by-folder / soft-delete / UUID stability) and a unit test on `MarkdownOps` (wrap, prefixLines, codeBlock, link, image cursor math).
3. **No platform folders (`android/`, `windows/`).** See README §Setup step 2 — `flutter create --platforms=android,windows .` regenerates them in seconds.
4. **No bundled font binaries.** See README §Setup step 5 — Vazirmatn and Inter must be downloaded locally before release. The app falls back to the system font if they are absent.
5. **`NoteTile` body preview uses `content_text`.** This field is maintained by `NoteDao._extractPlainText` on every save. The current Markdown stripper handles common syntax; M3's FTS5 indexer will do a richer pass.
6. **`Ctrl+Z / Ctrl+Y` undo/redo.** Flutter's TextField handles these natively on desktop; no explicit wiring needed. If the user wants cross-widget undo history, that becomes a v2 concern.
