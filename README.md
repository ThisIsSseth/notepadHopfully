# notepad_app

Cross-platform personal note-taking application for **Android** and **Windows**, built from the technical specification `notepad-app-technical-specification-v1.2.md`.

This checkout implements **Milestone 1 (Foundation)** and **Milestone 2 (Writing Experience)** of the spec (§13). Attachments, FTS5 search, backup/restore, Markdown export/import, revision history, and synchronization are out of scope for these milestones and stubbed or absent.

> **Editor path (locked for v1):** the project uses the **Markdown-first** path described in spec §4.5. The canonical `Notes.content_format` is `'markdown'`; the editor is a `TextField` whose text is serialized via `NoteDao.updateContent`, with `flutter_markdown` rendering a live preview. The §4.4 Flutter Quill validation gate is documented as a recommended pre-release cross-platform test corpus rather than a separate prototype phase.

---

## Stack (spec §2–§3, §14)

| Layer | Choice | Package |
| --- | --- | --- |
| Framework | Flutter 3.44+ | `flutter` |
| Local DB | SQLite via Drift | `drift` + `sqlite3_flutter_libs` |
| State | Riverpod 3.x | `flutter_riverpod` |
| Navigation | go_router | `go_router` |
| Editor | Markdown-first: TextField + flutter_markdown | `flutter_markdown` |
| Paths | `path_provider` + `path` | |
| IDs | UUID v4 on every row | `uuid` |
| Settings | Key-value store | `shared_preferences` |

Generated code (Drift's `.g.dart` files) is required and not committed. See **Setup** below.

---

## Setup

### 1. Install Flutter SDK

Install Flutter 3.44 or newer following <https://docs.flutter.dev/get-started/install>. Confirm both targets you care about are detected:

```bash
flutter doctor
```

For this app you need at minimum:

- `[✓] Flutter` (version ≥ 3.44)
- `[✓] Android toolchain` (for Android builds)
- `[✓] Chrome - develop for the web` is *not* required; spec §16 excludes a web app from v1.
- On Windows hosts: `[✓] Visual Studio - develop Windows apps` is required for the Windows desktop target.

If `flutter doctor` reports a missing platform, run e.g. `flutter config --enable-windows-desktop` (already enabled by default in 3.44+, but harmless to re-run).

### 2. Create the missing platform scaffolds

This repository ships only the `lib/` application code plus `pubspec.yaml`, `analysis_options.yaml`, `README.md`, `IMPLEMENTATION_STATUS.md`, `.gitignore`, and a `test/` skeleton. The `android/`, `windows/`, and `linux/` platform folders are intentionally **not** included — they are large, mostly machine-generated, and a Flutter project regenerates them in seconds.

From the project root:

```bash
# Create platform folders alongside the existing lib/ without overwriting lib/.
flutter create --platforms=android,windows --project-name notepad_app .
```

After this command you should see `android/`, `windows/`, and (optionally) `linux/` appear next to `lib/`. The command will not delete or modify your `lib/` tree.

### 3. Fetch dependencies

```bash
flutter pub get
```

### 4. (Required) Run Drift code generation

The DAO and database files use `part 'file.g.dart';` directives. The generated files do not exist in the repository and must be produced by `build_runner` before the project will compile:

```bash
dart run build_runner build --delete-conflicting-outputs
```

Re-run this any time you change a Drift table definition or DAO signature. During active Drift development, `dart run build_runner watch` regenerates on save.

### 5. Bundle the fonts (spec §12.1, §12.4)

The `pubspec.yaml` declares `Vazirmatn` and `Inter` font families backed by `.ttf` files under `assets/fonts/`. **These binary files are not committed** (see `.gitignore`). Download them locally before building:

- Vazirmatn (SIL OFL 1.1): <https://github.com/rastikerdar/vazirmatn/releases>
  - Place `Vazirmatn-Regular.ttf` and `Vazirmatn-Bold.ttf` in `assets/fonts/`.
- Inter (SIL OFL 1.1): <https://github.com/rsms/inter/releases>
  - Place `Inter-Regular.ttf` and `Inter-Bold.ttf` in `assets/fonts/`.

Per spec §12.4, bundle only regular + bold per family. The Dart `FontWeight` system maps other weights at runtime. For subsetting before release, see the **Release** section below.

If you skip the fonts step, the app still runs — it falls back to the platform default font. RTL still works; the typography is just less polished.

### 6. Run

Pick a target:

```bash
# Android (emulator or attached device)
flutter run -d android

# Windows desktop
flutter run -d windows

# Whichever is the default device
flutter run
```

The first launch creates `notepad.sqlite` under `getApplicationDocumentsDirectory()`:

- Android: `/data/data/<package>/databases/notepad.sqlite` (app-private storage; lost on uninstall — spec §10.1, §12 risk #12)
- Windows: `%APPDATA%\<package>\notepad.sqlite`

---

## Directory map (spec §7.2)

```
lib/
├── main.dart                       ProviderScope + AppRoot
├── app/
│   ├── app.dart                    MaterialApp.router wiring
│   ├── router.dart                 go_router with ShellRoute
│   └── theme/
│       ├── app_theme.dart          light + dark ThemeData
│       ├── theme_controller.dart   Riverpod theme state
│       └── fonts.dart              font family constants
├── data/
│   ├── database/
│   │   ├── database.dart           Drift AppDatabase, schemaVersion=1
│   │   ├── tables.dart             Folders, Notes, Attachments, Revisions
│   │   └── daos/                   One DriftAccessor per table
│   ├── storage/
│   │   └── media_storage.dart      Stub (M3)
│   ├── backup/                     Not created yet (M3)
│   ├── import_export/              Not created yet (M4)
│   └── search/                     Not created yet (M3)
├── features/
│   ├── folders/                    List + tile + providers (M1)
│   ├── notes/                      List + tile + providers (M1, tile shows body preview in M2)
│   ├── editor/
│   │   ├── widgets/
│   │   │   ├── note_editor_page.dart   AppBar + Shortcuts + RichTextEditor host (M1 → M2)
│   │   │   ├── rich_text_editor.dart   Markdown-first editor + adaptive split/tab preview (M2)
│   │   │   └── editor_toolbar.dart     Formatting buttons + RTL/LTR/Auto direction toggle (M2)
│   │   ├── controllers/
│   │   │   ├── editor_controller.dart  Debounced title + body autosave, direction tracking (M1 → M2)
│   │   │   └── markdown_ops.dart        Text manipulation for the toolbar (M2)
│   │   └── providers/
│   │       └── editor_providers.dart
│   ├── search/                     Not created yet (M3)
│   └── settings/                   Theme (4-way incl. sepia) + editor font (M1 → M2)
└── shared/
    └── widgets/
        ├── empty_state.dart
        ├── confirmation_dialog.dart
        └── platform_aware_scaffold.dart
```

Directories for M3–M4 (`data/backup/`, `data/import_export/`, `data/search/`, `features/search/`, and the M3 attachment-button widget under `features/editor/widgets/`) are not yet created. They will appear when those milestones begin, exactly as positioned in spec §7.2.

---

## What works in M1 + M2 (spec §13 exit criteria)

- Create folders and notes, navigate between them.
- Switch between system / light / dark / sepia themes.
- Write Markdown-formatted notes with a full formatting toolbar (bold, italic, strikethrough, inline code, H1–H3, ordered/bullet/task lists, quote, code block, link, image syntax).
- Live preview: split view (editor + preview side-by-side) on wide screens ≥900 px; Edit/Preview segmented toggle on narrow screens.
- Per-note text direction (Auto / LTR / RTL) with Vazirmatn as the default Persian font.
- Desktop keyboard shortcuts: Ctrl+B (bold), Ctrl+I (italic), Ctrl+S (force save). Ctrl+Z/Y undo/redo handled by Flutter's TextField natively.
- Editor font preference (Auto / Vazirmatn / Inter / JetBrains Mono / System) persisted across launches.
- Soft delete with a 7-day undo window.
- Auto-save: title and body both debounce 1500 ms and persist to SQLite on debounce fire.
- Stable UUID v4 on every folder and note insert.

## What does NOT work yet

- Image attachments (M3 — the M2 toolbar image button inserts Markdown syntax with a placeholder URL; real image picking lands in M3).
- FTS5 search (M3).
- ZIP backup / restore (M3).
- Markdown export / import + duplicate detection (M3–M4).
- Revision history snapshot and restore (M3).
- Cloud sync (explicitly out of v1 — spec §8.4, §16).

See `IMPLEMENTATION_STATUS.md` for a per-section mapping.

---

## Release build (later milestones)

```bash
# Android App Bundle (Play Store)
flutter build appbundle

# Windows MSIX or portable folder
flutter build windows

# APK size analysis (spec §12.2)
flutter build apk --analyze-size
```

Per spec §12.4: do **not** enable R8/ProGuard without a specific reason — Flutter's release build already tree-shakes. Bundle only regular + bold font weights; subset glyphs with `fonttools` before release if size approaches the budget.

---

## Source specification

The architectural decisions, schema, milestone definitions, and risk register live in `notepad-app-technical-specification-v1.2.md`. The Dart code in this repository is the implementation of that document; when a comment cites "spec §N", it refers to a section of that specification.
