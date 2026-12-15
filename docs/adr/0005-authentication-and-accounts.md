# ADR 0005: Authentication, accounts and the Firebase emulators (Phase 2)

- Status: Accepted for Phase 2 (owner approved plan v2 on 15 Dec 2026;
  company review results in docs/PROGRESS.md)
- Plan: docs/plans/phase-2-plan.md

## Decisions

### Backend: emulators only
- All Firebase work runs on the Local Emulator Suite, project `demo-bilmarra`
  (`firebase.json`, `.firebaserc`). No real project, no Blaze, no cost.
- The app uses the emulators only when `!kReleaseMode && USE_EMULATORS`
  (dart-define, default true). `EMULATOR_HOST` (dart-define) points a real
  phone at the PC. A release build has no Firebase options and stops at
  start-up with a clear message (`FirebaseNotConfiguredException`). Unit
  test: `test/unit/firebase_environment_test.dart`.
- Debug Android builds allow plain HTTP (emulators); release builds do not
  (`android/app/src/debug/AndroidManifest.xml`).
- App Check: activated only for a real project (debug provider in debug
  builds, Play Integrity / App Attest in release). Callable functions set
  `enforceAppCheck: true` except in the Functions emulator, which does not
  verify App Check tokens.

### Sign-in methods (owner decision D1)
- Email + password (verification email, reset), phone + 6-digit code,
  Google, Apple.
- Google and Apple: in emulator builds a "test account" dialog creates an
  unsigned emulator credential. Real Google needs `GOOGLE_SERVER_CLIENT_ID`
  and a real project; real Apple uses `FirebaseAuth.signInWithProvider`
  and needs an Apple Developer account. Both are owner steps (risk
  BLM-R-0007). Apple token revocation on account deletion is open until then.
- One generic "wrong email or password" message. Password reset always shows
  the same answer. Turn on email-enumeration protection in the real project.

### Browsing and the router guard (owner decisions D2, D3)
- Guests browse Home, Trips and Profile settings. Protected routes
  (`AppRoutes.protected`) send them to sign-in with `?from=` and back.
- `from` is accepted only if it is a known app route (`safeReturnPath`).
- Signed-in users without a profile must complete it (email sign-ups see
  "verify email" first, skippable). Pure function `authRedirect`, unit tested.
- D3 (phone before the first trip or request) is enforced in Phases 4-5,
  where trips and requests are created. Phase 2 lets users add a phone in
  Account and security.

### Server-only data
- Callable functions (TypeScript, 2nd gen, region constant `me-central1`,
  proposal until the owner confirms, risk BLM-R-0004):
  `createProfile`, `refreshVerification`, `deleteMyAccount`.
- `createProfile` writes `users` + `user_private` once, records the policy
  versions read from `app_settings/public` (the app's versions must match),
  the 18+ flag and server time. The app never writes verification level,
  policies, 18+, email or phone.
- Verification Level 1 = verified email AND phone, computed by
  `refreshVerification` from the Auth record. Levels 2-3 are never lowered.
- Per-user rate limits in server-only `rate_limits/{uid}`.

### Security rules
- `users`: signed-in read; owner may change only displayName, photoPath,
  city, bio (`affectedKeys().hasOnly`, lengths, server time, no phone/email
  patterns, photoPath must be their own avatar path).
- `user_private`: owner read; owner may change only preferredLanguage.
- `saved_locations/{uid}_{0-9}`: owner only; fixed IDs cap it at 10.
- `app_settings`: public read, no writes. Everything else denied.
- Storage `users/{uid}/avatar.jpg`: owner write, JPEG only (the app always
  re-encodes to JPEG, so PNG/HEIC uploads are refused on purpose), max 2 MB,
  only with an active (not suspended) profile. This cross-service rule costs
  one Firestore read per upload and needs the Storage-to-Firestore permission
  that Firebase grants when the rules are first deployed.
- Photos are re-encoded in the app (EXIF and GPS removed) before upload.

### Account deletion
- `deleteMyAccount` needs a sign-in in the last 5 minutes (`auth_time`),
  deletes users, user_private, saved addresses, the `users/{uid}/` Storage
  folder and the rate-limit doc, writes an audit entry with no personal data,
  revokes tokens and deletes the Auth user last (safe to retry).
- The app then clears the view-mode preference and signs out. Language and
  theme are device settings and stay.
- Later phases must add here: trips (cancel future ones), requests, orders
  and chats (keep for the other party with the user shown as "Deleted
  user"), reviews (anonymise), FCM tokens.

### App structure
- `features/authentication` (AuthRepository, sign-in screens),
  `features/profile` (ProfileRepository, SavedLocationRepository, profile and
  account screens), `features/verification` (Level 1 steps and card).
- Firebase SDK instances come from providers (`firebaseAuthProvider`, ...)
  overridden in `main.dart`. Widgets use repositories only. Tests use fakes
  in `test/helpers/fakes.dart`.
- Customer / traveler view mode is a device preference, not a role.

## Package versions (adds to ADR 0002)
| Package | Version |
|---|---|
| firebase_core | ^5.3.0 |
| firebase_auth | ^7.2.0 |
| cloud_firestore | ^7.3.0 |
| cloud_functions | ^7.2.0 |
| firebase_storage | ^14.2.0 |
| firebase_app_check | ^0.5.3 |
| google_sign_in | ^7.2.0 |
| image_picker | ^1.2.4 |
| image | ^4.13.1 (photo re-encoding) |
| integration_test | SDK |
| firebase-functions (npm) | ^7.4.0 |
| firebase-admin (npm) | ^14.6.0 |
| @firebase/rules-unit-testing (npm) | ^6.0.0 (with firebase ^13.5.1) |
| typescript (npm) | ~6.0.3 (typescript-eslint supports < 6.1) |
| vitest (npm) | ^5.1.2 |
| firebase-tools (CLI) | 15.40.0 |
Checked on pub.dev and the npm registry on 15 Dec 2026. `sign_in_with_apple`
was not added: Firebase's own Apple provider is enough.

## Notes added after the company review (15 Dec 2026)
- App Check: the callables enforce it outside the emulator. Firestore and
  Storage enforcement is switched on in the Firebase console after the real
  project exists and the app sends valid tokens (see PROGRESS "External setup").
- Contact-detail check (names, bios): spaces, non-breaking spaces, dots and
  dashes are removed, then 8 or more digits (Western or Arabic-Indic) or an
  email are refused. This is a soft filter, not a guarantee. Dates written
  as "15.12.2026" are also refused; the error text tells the user why.
- Account deletion revokes all sessions first, then deletes data, files and
  the Auth user. While it runs the app shows "loading", and it waits for the
  sign-out before the router moves on.
- Email-enumeration protection: switch on in Firebase Auth settings for the
  real project (the app already shows one message for wrong email or password).

