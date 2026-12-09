// notepad_app — font family constants.
//
// Spec §4.2:  Persian/Arabic-script content needs an explicit font. The default
//             Flutter font does not include the glyphs at the weights we want.
// Spec §12.1: Vazirmatn (Persian), Inter (Latin), JetBrains Mono (code blocks).
// Spec §12.4: Bundle only regular + bold per family. Other weights are derived
//             from FontWeight at runtime.

import 'package:flutter/foundation.dart';

@immutable
class AppFonts {
  const AppFonts._();

  /// Persian script. SIL Open Font License 1.1.
  /// Source: https://github.com/rastikerdar/vazirmatn
  static const String persian = 'Vazirmatn';

  /// Latin script body. SIL Open Font License 1.1.
  /// Source: https://github.com/rsms/inter
  static const String latin = 'Inter';

  /// Monospace for code blocks (M2 editor + M3 code-block rendering).
  /// Bundled later when M2 lands; declared here so theme can opt in.
  static const String mono = 'JetBrains Mono';

  /// Per-note direction → default font. Used by the M2 editor's Directionality
  /// wrapper. Until M2 lands, the app-wide theme uses [latin] as the default.
  static String forDirection(TextDirection? direction) {
    switch (direction) {
      case TextDirection.rtl:
        return persian;
      case TextDirection.ltr:
        return latin;
      case null:
        return latin;
    }
  }
}
