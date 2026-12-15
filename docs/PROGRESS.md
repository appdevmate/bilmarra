# Bilmarra progress

## Current phase
Phase 2 (sign-in and accounts): BUILT and company-reviewed on 15 Dec 2026,
on the Firebase Emulator Suite (project demo-bilmarra). Owner approved the
plan on 15 Dec 2026 (D1 email + phone + Google + Apple, D2 browse without an
account, D3 phone needed before the first trip or request).
Owner emulator check PASSED on 15 Dec 2026 (see below). Phase 2 is DONE.
Phase 1: DONE (owner emulator check passed 15 Dec 2026).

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

## Done (Phase 2)
- Firebase start-up: emulators only in debug/profile builds; a release build
  without a real project shows a "not connected" screen. App Check provider
  chosen by `chooseAppCheckMode` (off on emulators).
- Sign-in: email + password (sign up, sign in, forgot password, verify email),
  Qatar phone + 6-digit code, Google and Apple (test accounts on the
  emulators). Guests browse; Post trip, Orders and account screens ask to
  sign in and return to where the user was.
- Complete profile (name, area, optional bio, 18+, policies) through the
  `createProfile` function; edit profile with photo (re-encoded to JPEG, no
  location data); saved addresses (max 10, by area, no map pin).
- Account and security: add phone, add email, change password, Level 1
  steps (verified email + phone, set by the backend), sign out (with
  confirmation), delete account (two confirmations, recent sign-in,
  `deleteMyAccount` removes profile, private data, addresses, photo and the
  Auth user).
- Backend: firestore.rules, storage.rules, callables createProfile,
  refreshVerification, deleteMyAccount (TypeScript, 2nd gen, region
  me-central1 as a proposal), rate limits, audit entry without personal data.
- 302 ARB strings in Arabic and English (153 more than Phase 1).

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
- Phase 2 runs on the Firebase emulators only. The "Test server" banner shows
  on every sign-in screen. No real SMS, Google or Apple sign-in yet: test
  accounts are used (the SMS code is in the Emulator UI).
- Policy texts (terms, privacy, guidelines) are drafts, version
  2026-12-15-draft. Legal review needed before release.
- All trips, travelers, places and areas: `lib/features/trips/data/sample_data.dart`.
- Publishing a trip: `SampleTripRepository` keeps it in memory only (lost on restart).
- Google Places search: not connected (sample place list).
- Notifications icon: shows "Coming soon".
- Trip details page: not built (Phase 3); tapping a card says so.

## Not in Phase 1
Firebase, sign-in, Cloud Functions, maps, flavors (dev/staging/prod).

## Last check run (15 Dec 2026, cloud machine, after review fixes)
```
$ dart format --output=none --set-exit-if-changed lib test integration_test
Formatted 106 files (0 changed)
$ flutter analyze
No issues found!
$ flutter test
00:27 +132: All tests passed!
$ npm --prefix functions run lint      (tsc + eslint: no errors)
$ npm --prefix functions run build     (no errors)
$ firebase emulators:exec --project demo-bilmarra --only auth,firestore,storage "npm --prefix functions test"
 Test Files  3 passed (3)
      Tests  56 passed (56)
$ npm --prefix functions run test:e2e  (client SDK against all emulators)
 Test Files  1 passed (1)
      Tests  2 passed (2)
```
Not run here: `flutter test integration_test` (needs a device: manual on the
owner's PC), Android or iOS builds (no Android SDK in the cloud, no Mac).

## Owner emulator check, Phase 2 (15 Dec 2026)
- Sami's Windows PC: Firebase emulators (firebase-tools, Java 21, Node 24),
  Android emulator Pixel 10 Pro XL. Result: PASSED after 2 fixes.
- Checked by the owner, with screenshots: email sign-up, email link,
  complete profile, profile tab, add phone with SMS code, Verified level 1
  set by the backend, saved address, delete account (two confirmations,
  "account deleted", back at home signed out).
- Bugs found and fixed: (1) the fake demo API key was refused by Android's
  Functions SDK ("Please set a valid API key"), so createProfile failed;
  now a Google-format fake key, with a test. (2) Callable results are read
  as plain maps (Android returns Map<Object?, Object?>), with a test.
  Debug builds now print backend errors ("Bilmarra backend error").
- Normal noise in test mode: "Firebase Installations ... API key not valid",
  "No AppCheckProvider installed", Firestore "too_many_pings".
- Where test codes are: SMS codes at
  http://127.0.0.1:9099/emulator/v1/projects/demo-bilmarra/verificationCodes,
  email links at .../oobCodes.
- Not checked yet: Arabic run-through on the device, photo upload,
  `flutter test integration_test` on the device, iOS (needs a Mac).

## Owner emulator check, Phase 1 (15 Dec 2026)
- Sami ran `flutter run` on his Windows PC: Android emulator Pixel 10 Pro XL,
  Android 17. The app built and launched. Language screen and Home with sample
  trips looked right (owner screenshot). Result: PASSED.
- Setup note: Android NDK 28.2.13676358 had to be installed by hand in the
  Android Studio SDK Manager.
- The "I'm Going" button shows a normal soft shadow on the device: the black
  ring in the cloud screenshots was a test-renderer artifact.
- iOS: not run yet (needs a Mac).

## Company review (Phase 2)
| Reviewer | First verdict | Final verdict |
|---|---|---|
| flutter-architect | APPROVE (6 minor) | APPROVE (4 fixed; SessionStatus location and AppFailure naming deferred) |
| mobile-security-specialist | APPROVE (7 minor) | APPROVE (fixed; App Check, EXIF, enumeration recorded below) |
| code-review-specialist | CHANGES REQUESTED (3 major, 9 minor) | APPROVE (all fixed, 3 follow-up minors fixed) |
| mobile-product-designer | CHANGES REQUESTED (2 major, 10 minor) | APPROVE (fixed; Arabic plural fixed; 2 items for the owner/board) |
| mobile-qa-automation-engineer | CHANGES REQUESTED (4 major, 7 minor) | APPROVE once limit tests added (added: 132 app, 56 backend tests) |
Doers: senior-flutter-developer, flutter-ui-developer, firebase-backend-engineer.
Plan reviewers: flutter-architect, mobile-security-specialist (plan v2).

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
Now (owner's PC, to test Phase 2):
- Node.js 22, Java 21 or newer, and Firebase CLI (`npm install -g firebase-tools`).
- Run the emulators (README "Run with the Firebase emulators").
Later (each needs the owner's OK first):
- Real Firebase projects (dev/staging/prod), region (proposal me-central1), Blaze plan.
- Phone sign-in SMS (needs Blaze), Google sign-in (OAuth client, Android SHA keys),
  Apple sign-in (Apple Developer account).
- App Check: register apps (Play Integrity, App Attest), then enforce for
  Firestore and Storage in the console.
- Turn on email-enumeration protection in Firebase Auth.
- Storage rules: first deploy grants the Storage-to-Firestore permission.
- Arabic text for the iOS photo and camera permission messages (InfoPlist.strings).

## Open questions for the owner
- Wording: Arabic "مسافر" for the traveler mode. The designer proposes
  "موصّل" (the person who delivers). Keep or change?
- Form limits (proposal, not yet a business rule): 1-10 requests per trip,
  1-50 kg, fee 0-1000 QAR, notes 300 characters.
- Final app ID before the first store upload (temporary: com.bilmarra.app).
- Firebase region and Blaze plan (only when you want real users).
