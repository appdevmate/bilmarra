# Bilmarra progress

## Current phase
Phase 1 (setup and first milestone): DONE. Built, checked and
company-reviewed on 14 Dec 2026; owner emulator check passed on 15 Dec 2026.
Next: Phase 2 (authentication and onboarding). Plan v2 written and
company-reviewed on 15 Dec 2026 (docs/plans/phase-2-plan.md); waiting for the owner's OK.

## Phase 0 (environment check, cloud machine, 14 Dec 2026)
| Tool | Result |
|---|---|
| Flutter / Dart | 3.50.3 / 3.14.3, installed in the session (owner approved) |
| Android SDK + emulator | Not available: dl.google.com is blocked by the network |
| Java | OpenJDK 21.0.13 |
| Xcode | Not possible (Linux) |
| Node / npm | 22.23.5 / 10.9.9 |
| Firebase CLI | 15.39.0, installed in the session |
| FlutterFire CLI | Not installed (not needed until a real Firebase project) |

## Done (Phase 1)
- Project rules and docs: CLAUDE.md, docs/SPEC.md, docs/adr/0001-0004,
  docs/data-model.md (draft), docs/board/, .claude/settings.json,
  .claude/agents/ (5 reviewer agents), .env.example, README.md.
- Flutter project `bilmarra`, Android + iOS, temporary app ID com.bilmarra.app.
- Architecture: feature-first folders, Riverpod 3, GoRouter 18, material_ui.
- Navigation: 5 bottom tabs (Home, Trips, Post trip, Orders, Profile),
  first-run redirects (language, then onboarding).
- Theme: brand colors, Material 3, light / dark / system, bundled Arabic font.
- Arabic + English (149 ARB strings each), RTL/LTR, language switch in Profile,
  Android 13+ per-app language list, iOS localizations.
- Screens: splash, language choice, 3 onboarding pages, home, trips list with
  search/category filter, post-trip tab, 10-step "I'm Going" wizard,
  orders placeholder, profile settings.
- Reusable widgets: TripCard, VerificationBadge, loading/empty/error views,
  sample-data banner, original logo (drawn in code).

## Mocked / sample (labelled in code and UI)
- All trips, travelers, places and areas: `lib/features/trips/data/sample_data.dart`.
- Publishing a trip: `SampleTripRepository` keeps it in memory only (lost on restart).
- Google Places search: not connected (sample place list).
- Current user: no sign-in yet; own trips show as "You".
- Notifications icon: shows "Coming soon".
- Trip details page: not built (Phase 3); tapping a card says so.

## Not in Phase 1
Firebase, sign-in, Cloud Functions, maps, flavors (dev/staging/prod).

## Last check run (14 Dec 2026, cloud machine)
```
$ flutter --version
Flutter 3.50.3 • channel stable
$ dart format --output=none --set-exit-if-changed lib test
Formatted 51 files (0 changed)
$ flutter analyze
No issues found!
$ flutter test
00:11 +66: All tests passed!
```
Not run here: Android or iOS build (no Android SDK in the cloud, no Mac).

## Owner emulator check (15 Dec 2026)
- Sami ran `flutter run` on his Windows PC: Android emulator Pixel 10 Pro XL,
  Android 17. The app built and launched. Language screen and Home with sample
  trips looked right (owner screenshot). Result: PASSED.
- Setup note: Android NDK 28.2.13676358 had to be installed by hand in the
  Android Studio SDK Manager.
- The "I'm Going" button shows a normal soft shadow on the device: the black
  ring in the cloud screenshots was a test-renderer artifact.
- iOS: not run yet (needs a Mac).

## Company review (Phase 1)
| Reviewer | First verdict | Final verdict |
|---|---|---|
| code-review-specialist (+ security checklist) | CHANGES REQUESTED (2 major, 8 minor) | APPROVE (all fixed) |
| flutter-architect | APPROVE (9 minor) | APPROVE (8 fixed, 1 deferred: release signing → Phase 11) |
| mobile-product-designer | CHANGES REQUESTED (2 major, 7 minor) | APPROVE (all fixed) |
| mobile-qa-automation-engineer | CHANGES REQUESTED (2 major, 6 minor) | APPROVE (all fixed) |
Doers: senior-flutter-developer, flutter-ui-developer. Reviews were run as
separate read-only agents. Open low items: see docs/board/tasks.md.

## External setup needed
- None for Phase 1. Android NDK 28.2.13676358 is needed on the build PC.

## Open questions for the owner
- Phase 2 plan decisions D1-D3 (sign-in methods, browse without account,
  when a phone number is needed): see docs/plans/phase-2-plan.md section 10.
- Form limits (proposal, not yet a business rule): 1-10 requests per trip,
  1-50 kg, fee 0-1000 QAR, notes 300 characters.
- Final app ID before the first store upload (temporary: com.bilmarra.app).
