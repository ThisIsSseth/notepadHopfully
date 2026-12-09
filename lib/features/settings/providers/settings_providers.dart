// notepad_app — settings providers.
//
// Spec §7.2: features/settings/providers/settings_providers.dart.
//
// M1 ships only the theme-mode provider (re-exported from app/theme/) and a
// small "app info" constant. M3 will add backup/restore triggers here; M2
// will add font-family and per-direction default preferences.

export '../../../app/theme/theme_controller.dart' show themeModeProvider;
