# Bilmarra progress

## Current phase
Phase 1 (setup and first milestone): built, checked and company-reviewed on
14 Dec 2026. Waiting for the owner's emulator check on a PC (see below).
Next: Phase 2 (authentication and onboarding).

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
Not run: Android or iOS build, emulator run (no Android SDK here, no Mac).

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
- Owner: run the app once on an Android emulator (steps in README.md).

## Open questions for the owner
- Form limits (proposal, not yet a business rule): 1-10 requests per trip,
  1-50 kg, fee 0-1000 QAR, notes 300 characters.
- Final app ID before the first store upload (temporary: com.bilmarra.app).
