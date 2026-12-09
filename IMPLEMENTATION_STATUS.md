# Implementation Status — notepad_app

Mapping of the technical specification v1.2 sections to what is implemented in this checkout (M1: Foundation).

Legend:
- **Done** — implemented in this milestone
- **Stub** — file exists as a typed placeholder so the directory structure matches spec §7.2; body is minimal and marked with TODOs for the owning milestone
- **Deferred** — directory or file not yet created; will appear when its milestone begins
- **Out of v1** — explicitly excluded by the spec; do not build

| Spec section | Title | Status | Notes |
| --- | --- | --- | --- |
| §1–§2 | Executive summary, architectural critique | n/a | Design context only |
| §3 | Technology stack | Done | pubspec pins Drift 2.35.x, Riverpod 3.5.x, go_router 17.5.x, Flutter 3.44+ |
| §4 | Rich-text editor deep dive | Deferred (M2 spike) | Markdown-first path is the assumed fallback; editor is a placeholder |
| §5 | Document serialization format | Partial | `Notes.content_format` defaults to `'markdown'` (the chosen path). Storage layer is format-agnostic per §5.2 |
| §6 | Refined data model | Done | All four tables (Folder, Note, Attachment, Revision) defined with UUIDs, soft deletes, content_format discriminator |
| §7 | Application architecture & directory structure | Partial | lib/ tree matches §7.2 for M1. M2–M4 directories (backup, import_export, search, features/search) will be created when those milestones begin |
| §8 | Backup / import / sync | Deferred | §8.1 L1 backup → M3; §8.1 L2 import/export → M3–M4; §8.1 L3 sync → out of v1 |
| §9 | Future conflict resolution design | Out of v1 | Design notes only; no code |
| §10 | Data safety & reliability safeguards | Partial | WAL mode (Drift default); soft delete + 7-day undo; crash recovery on title autosave. Generation-based restore (§8.2, §10.1) deferred to M3 |
| §11 | Development toolchain | n/a | Tooling guidance in README |
| §12 | APK size & performance | n/a | Budget documented; optimization deferred to release |
| §13 M1 | Application Foundation | Done | See M1 exit criteria below |
| §13 M2 | Writing Experience | Deferred | Markdown-first editor + toolbar + per-note text_direction + Vazirmatn default + 3 themes |
| §13 M3 | Data Management | Deferred | Attachments, FTS5, backup/restore, Markdown export, revision history |
| §13 M4 | Import & duplicate detection | Deferred | Markdown import + content-hash duplicate detection |
| §13 post-v1 | Cloud sync | Out of v1 | |
| §14 | Dependencies | Partial | M1 deps present. `flutter_markdown`, `archive`, `crypto`, `file_picker`, `image_picker`, `drift_fts5_query`, `super_editor_markdown` listed but not yet imported by application code |
| §15 | Technical risks | n/a | Mitigations applied where they cost code (UUIDs, soft delete, autosave debounce). Editor validation gate deferred to M2 |
| §16 | Excluded features | n/a | None of the excluded features have been added |

## M1 exit criteria (spec §13)

| Criterion | Met? | Where |
| --- | --- | --- |
| Can create folders and notes, navigate between them | Yes | `features/folders/`, `features/notes/`, `app/router.dart` |
| Change theme | Yes | `features/settings/`, `app/theme/theme_controller.dart` |
| Notes have title-only content | Yes | `features/editor/widgets/note_editor_page.dart` |
| Editor is a placeholder | Yes | Same file; body is a non-interactive placeholder |
| Soft delete with 7-day undo window | Yes | `NoteDao.softDelete`, `FolderDao.softDelete`, undo SnackBar in list widgets, pruning at startup in `AppDatabase._pruneExpiredSoftDeletes` |
| Stable UUIDs from first schema version | Yes | `FolderDao.create` and `NoteDao.create` use `uuid` package |
| Auto-save scaffolding (1500 ms debounce) | Yes | `features/editor/controllers/editor_controller.dart` |

## Known shortcuts in this milestone

1. **Editor is a placeholder.** Per the spec's M1 exit criteria the body is intentionally not editable. The `EditorController` is real and exercises the autosave path on the title field, so M2 only needs to swap the body widget.
2. **No tests shipped.** The `test/` directory exists but contains no test files. The spec's §13 M1 exit criteria do not require tests; if you want them now, the next reasonable step is a Drift in-memory database test on `NoteDao` (insert / list-by-folder / soft-delete / UUID stability).
3. **No platform folders (`android/`, `windows/`).** See README §Setup step 2 — `flutter create --platforms=android,windows .` regenerates them in seconds.
4. **No bundled font binaries.** See README §Setup step 5 — Vazirmatn and Inter must be downloaded locally before release. The app falls back to the system font if they are absent.
5. **Standalone notes are visible in the folder list under "Standalone notes"** rather than hidden. This is a UX choice; the data layer already supports `folder_uuid = NULL` per spec §6.1.
