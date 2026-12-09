// notepad_app — media storage stub.
//
// Spec §7.2: data/storage/media_storage.dart hosts filesystem operations for
// attachments. The file exists in M1 so the directory layout matches the
// spec, but its body is a placeholder for M3.
//
// What M3 will implement here:
//   - resolveMediaDirectory() — returns the attachments directory under
//     getApplicationDocumentsDirectory(), creating it lazily.
//   - writeAttachment({required List<int> bytes, required String mimeType,
//     required String noteUuid}) — computes sha256, dedupes against existing
//     Attachment rows by hash, writes the file with a stable name
//     (<sha256>.<ext>), and returns the relative path for AttachmentDao.
//   - deleteAttachment(String relativePath) — used during note hard-delete
//     and the orphan cleanup scan on app start (spec §10.1 risk matrix).
//   - verifyIntegrity() — scans all Attachment rows, marks missing files
//     with a flag, renders placeholder in editor (spec §10.1).
//
// Spec §10.1 cross-platform path rule: never hardcode paths. M3 uses
// path_provider throughout. Tests run on both Windows and Android.

import 'package:flutter/foundation.dart';

@immutable
class MediaStorage {
  const MediaStorage._();

  /// M3 entry point. Stubbed here so M1 callers can compile against the
  /// intended signature; calling this in M1 throws [UnimplementedError].
  static Future<String> resolveMediaDirectory() {
    throw UnimplementedError(
      'MediaStorage.resolveMediaDirectory is implemented in M3 '
      '(spec §13 M3: image attachments).',
    );
  }
}
