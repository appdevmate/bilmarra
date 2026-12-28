# ADR 0002: Toolchain and package versions (Phase 1)

- Status: Accepted
- Date: 14 Dec 2026
- Checked on: storage.googleapis.com (Flutter releases), pub.dev API, npm registry

## Versions
| Item | Version | Notes |
|---|---|---|
| Flutter | 3.50.3 stable (10 Dec 2026) | Dart 3.14.3 |
| material_ui | ^1.13.0 | Material widgets. `package:flutter/material.dart` is deprecated since Flutter 3.47; `flutter create` now uses material_ui. |
| flutter_localizations | SDK | gen-l10n, ARB in lib/core/localization/arb |
| intl | 0.20.3 (pinned by flutter_localizations) | |
| flutter_riverpod | ^3.5.0 | Notifier / NotifierProvider, no code generation (keeps the build simple) |
| go_router | ^18.2.0 | StatefulShellRoute for the 5 tabs |
| shared_preferences | ^2.5.6 | Device-only settings: language, theme, onboarding seen. No personal data. |
| flutter_lints | ^6.0.0 | plus strict-casts and strict-raw-types |
| firebase-tools (CLI) | 15.39.0 | Not used by the app yet (Phase 2) |
| firebase_messaging | ^17.2.0 (added 28 Dec 2026, Phase 8) | Push. Off on the emulators; not tested against Firebase yet (ADR 0012). |

Font: IBM Plex Sans Arabic (SIL Open Font License, bundled in assets/fonts with
OFL.txt). Covers Arabic and Latin. Bundled so the app works offline and does not
fetch fonts at runtime.

## Rule
Do not change a major version without a new ADR.
