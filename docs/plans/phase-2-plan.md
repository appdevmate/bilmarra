# Phase 2 plan: sign-in, accounts and onboarding

- Status: DRAFT v2 (company review findings applied, see section 12), waiting for the owner's OK. Nothing is built yet.
- Date: 15 Dec 2026
- Board: BLM-T-0017 (plan). Build tasks BLM-T-0018 to BLM-T-0027 start only after the OK.
- Spec sections (SPEC 29 phase map): 5 (registration), 6 Level 1 (verification),
  4 (roles), 22-J (saved addresses).
- Exit check (Fact, from SPEC 29): sign up, sign in, sign out and delete
  account work in the Auth emulator; rules tests for `users` and
  `user_private` pass.
- Staff: product-manager + business-analyst (plan), firebase-backend-engineer
  (rules, functions, data model), senior-flutter-developer (auth flow, state),
  flutter-ui-developer (screens), mobile-integrations-specialist (Google /
  Apple / phone sign-in), mobile-qa-automation-engineer (test plan).
  Checkers: flutter-architect, mobile-security-specialist,
  code-review-specialist, mobile-product-designer.

Labels: **Fact** = checked in the spec, repo or official source.
**Assumption** = believed true, to be checked during the build.
**Proposal** = our recommendation, needs the owner's OK.

## 1. Cost and safety

- Fact: everything runs on the Firebase Local Emulator Suite with project ID
  `demo-bilmarra`. No real Firebase project, no Blaze plan, no cost.
- Fact: no SMS is sent. The Auth emulator shows phone codes in its own UI and log.
- Fact: no deploy, no store upload, no external account in this phase.
- Assumption: real phone SMS on Firebase needs the Blaze (paid) plan. To be
  checked against the Firebase pricing page before anyone turns it on.

## 2. What the user will be able to do

1. Browse Home and Trips without an account (Proposal, decision D2).
2. Create an account with:
   - email + password, with email verification and "forgot password";
   - phone number + 6-digit code (emulator codes only);
   - Google and Apple buttons (see decision D1 and section 5 limits).
3. Complete the profile once: full name, photo (optional), country (Qatar,
   fixed at launch), city, preferred language, short bio (optional),
   "I am 18 or older" tick, and accept Terms of Service, Privacy Policy and
   Community Guidelines.
4. Add and verify a phone number later from Profile (decision D3).
5. See the Level 1 badge once email and phone are both verified.
6. Switch view mode between Customer and Traveler (not a security role).
7. Edit the public profile; manage saved addresses (22-J).
8. Sign out; delete the account (removes profile, private data, saved
   addresses, photo and the Auth user).

Actions that need an account (post a trip, request an item, orders, profile)
open the sign-in screen first and return to the action afterwards.

## 3. Screens (all ar + en, RTL/LTR, loading / empty / error states, large text)

| Screen | Notes |
|---|---|
| Sign-in choice | Email, phone, Google, Apple buttons; links to the 3 policies |
| Email sign up / sign in | Form validation, show/hide password; one generic "wrong email or password" message (no account guessing) |
| Forgot password | Sends reset email (emulator shows the link) |
| Verify email | "I've verified" refresh, resend with cooldown |
| Phone number + code | Qatar +974 default, Arabic-keyboard digits accepted (BLM-D-0007) |
| Complete profile | Fields in section 2 step 3; cannot continue without 18+ and policy ticks |
| Policy pages | Draft text, clearly labelled "Draft, needs legal review" |
| Profile (signed in) | Name, photo, badge, view-mode switch, edit, saved addresses, account |
| Edit profile | Public fields only |
| Saved addresses | List, add, edit, delete; label + area + private details text (no map yet) |
| Account and security | Add/verify phone, change password, sign out, delete account (2-step confirm) |

## 4. Backend (emulator only)

New files: `firebase.json`, `.firebaserc` (demo-bilmarra), `firestore.rules`,
`storage.rules`, `firestore.indexes.json`, `functions/` (TypeScript, 2nd gen,
Node 22) with tests, and an emulator seed script for `app_settings`.
`.gitignore` gets `google-services.json`, `GoogleService-Info.plist`, `.env`.

### Callable Cloud Functions (Proposal)
All callables: signed-in users only, App Check enforced (debug provider only
in dev builds), per-user rate limits kept in server-only `rate_limits/{uid}`.

| Function | What it does | Limit |
|---|---|---|
| `createProfile` | Validates input; refuses if the profile already exists or 18+ is not ticked; creates `users/{uid}` and `user_private/{uid}`; stamps the policy versions read from `app_settings` (never from the app) and server time. Later policy updates add to the history, never change old entries. | 5 / hour |
| `refreshVerification` | Reads the Auth record; `verificationLevel = 1` when email AND phone are verified, else 0 | 10 / hour |
| `deleteMyAccount` | Needs a sign-in in the last 5 minutes (else asks to sign in again). Deletes `users`, `user_private`, saved addresses, the whole `users/{uid}/` Storage folder; writes an audit entry with no personal data; revokes tokens; deletes the Auth user last, so a retry is safe. | 3 / hour |

- Assumption: 2nd-gen functions have no "user deleted" trigger without
  Identity Platform, so deletion is a callable function.
- Open until a real project exists: Apple requires revoking the Sign in with
  Apple token on deletion (needs Apple keys).
- ADR 0005 lists what later collections (trips, orders, chats) must make
  anonymous when an account is deleted.
- Admin: no admin screens in Phase 2. The app only reads the `admin` custom
  claim from the ID token. No function can set it yet.
- `app_settings` becomes the source of truth for policy versions and limits;
  the safety flags (international, restricted) stay compile-time off in
  `AppConfig` as well, so they can never be switched on from the database alone.

### Security rules (Proposal)
- `users/{uid}`: read by signed-in users. The owner may update only
  displayName, photoPath, city, bio (`affectedKeys().hasOnly`, length checks,
  soft block on phone/email patterns in name and bio, `updatedAt ==
  request.time`). `photoPath` must be `users/{uid}/avatar.jpg`. Create,
  delete, verificationLevel, rating, completedOrders, isSuspended: server
  only. Email and phone are never in this document.
- `user_private/{uid}`: owner read only. Owner may update only
  preferredLanguage. Email, phone, policies, 18+ flag: server only (they come
  from Auth or `createProfile`).
- `saved_locations/{uid}_{0-9}`: owner only. Fixed document IDs enforce the
  limit of 10 in rules with no counter. Field and length checks, server time.
  Index: uid ASC, createdAt DESC.
- `app_settings/{doc}` read by everyone, `rate_limits` and audit: no client access.
- Storage `users/{uid}/avatar.jpg`: owner write, JPEG/PNG/WebP only, max
  2 MB; read by signed-in users. Photos are re-encoded in the app first, which
  removes location (EXIF) data.
- Everything else: denied.

## 5. Sign-in methods: what works where

| Method | In the emulator (this phase) | Real use needs |
|---|---|---|
| Email + password | Works fully | Real Firebase project |
| Email verification / reset | Works; links appear in the emulator log | Real project; email templates later |
| Phone + code | Works with emulator codes | Blaze + owner OK for SMS |
| Google | Debug builds only, through the emulator's test Google account. Assumption: the native Google flow can be pointed at the emulator; if not, a debug-only test button is used | Real project, SHA keys, OAuth client |
| Apple | Code path built; tested with the emulator's test Apple account | Apple Developer account + Mac build |

- Fact: if the iOS app offers Google sign-in, App Store Guideline 4.8 asks for
  an equivalent privacy-friendly option; Sign in with Apple meets it. This is
  why D1 keeps Google and Apple together.
- Fact: both stores require in-app account deletion. It is in this phase.

## 6. App changes

- Packages (latest on pub.dev, 15 Dec 2026, Fact): firebase_core 5.3.0,
  firebase_auth 7.2.0, cloud_firestore 7.3.0, cloud_functions 7.2.0,
  firebase_storage 14.2.0, firebase_app_check (latest at build time),
  image_picker 1.2.4, google_sign_in 7.2.0, sign_in_with_apple 8.2.0. npm:
  firebase-functions 7.4.0, firebase-admin 14.6.0,
  @firebase/rules-unit-testing 6.0.0. ADR 0005 adds these to ADR 0002's list.
- Emulator safety: the app uses the demo options and the emulators only when
  `!kReleaseMode && USE_EMULATORS=true` (`--dart-define`). The emulator host
  is also a dart-define (10.0.2.2 for the Android emulator, the PC's Wi-Fi
  address for the Redmi). A release build refuses to start with demo options.
  A unit test checks this. A debug-only Android network config allows the
  plain-HTTP emulator connection.
- Folders (SPEC 3): `features/authentication/` (sign-in flows,
  `AuthRepository`), `features/profile/` (`ProfileRepository` for users +
  user_private, `SavedLocationRepository`), `features/verification/` (Level 1
  badge logic). Each repository has a Firebase version and a fake for tests.
- Riverpod: `firebaseAuthProvider`, `firestoreProvider`, `functionsProvider`,
  `storageProvider`, overridden in `main.dart` like `sharedPreferencesProvider`.
  Auth state is a stream provider; "profile complete" is derived from it.
- GoRouter guard: listens to auth and profile; waits on splash while loading;
  sign-in, verify-email, complete-profile and policy routes are outside the
  guard (no loops); the return path is accepted only if it is an app route.
- View mode (customer / traveler) is kept on the device, not in Firestore: it
  is not security data.
- Sample trips stay sample data (labelled) until Phase 3/4. "You" on own
  trips becomes the signed-in user's name.
- About 60 new ARB strings in ar and en.

## 7. Tests (Proposal)

- Dart unit: email, password, phone (+974, Arabic digits), name, bio, address validators; auth state → route redirects.
- Widget (ar + en): sign-in choice, email sign up/in with errors, phone code,
  complete profile (blocked without 18+ / policies), profile, saved
  addresses, delete-account confirm. Large-text check on key screens.
- Rules tests (emulator, @firebase/rules-unit-testing): users, user_private,
  saved_locations (incl. 11th address refused), app_settings, storage avatar
  (too big, wrong type, other user's folder). Includes: a user cannot read
  another user's private data; cannot set verificationLevel; email/phone never
  in `users`.
- Functions tests (emulator): createProfile validation and no overwrite,
  refreshVerification levels, deleteMyAccount removes everything and needs a
  recent sign-in, rate limits, unauthenticated calls refused.
- Unit: release config never uses emulators or the App Check debug provider;
  router redirects; photo re-encode strips EXIF.
- Integration test (registration → sign out → sign in → delete) in
  `integration_test/`: written here, run on the owner's PC emulator, because
  the cloud machine has no Android SDK (BLM-R-0001).
- Assumption: the cloud machine can download and run the Firestore/Auth
  emulators (Java 21 is present; downloads come from storage.googleapis.com).

## 8. Docs and board

- ADR 0005 (auth design and package versions), docs/data-model.md (users,
  user_private, saved_locations, app_settings final), README (how to run the
  emulators on the PC), docs/PROGRESS.md, docs/board tasks and risks.
- New risk (Proposal): BLM-R-0007 "Real Google/Apple sign-in untested until a
  real Firebase project exists".

## 9. Build order and tasks (after the OK)

| ID | Task | Doer | Checker |
|---|---|---|---|
| BLM-T-0018 | Firebase emulator setup, demo options, packages, ADR 0005 | senior-flutter-developer | flutter-architect |
| BLM-T-0019 | Firestore + Storage rules, rules tests | firebase-backend-engineer | mobile-security-specialist |
| BLM-T-0020 | Cloud Functions (3 callables), App Check, rate limits + tests | firebase-backend-engineer | mobile-security-specialist, code-review-specialist |
| BLM-T-0021 | Auth repository, state, router guard | senior-flutter-developer | code-review-specialist, flutter-architect |
| BLM-T-0022 | Sign-in screens (email, phone, Google, Apple, reset, verify) | flutter-ui-developer | mobile-product-designer |
| BLM-T-0023 | Complete profile, policies, 18+ | flutter-ui-developer | mobile-product-designer, mobile-security-specialist |
| BLM-T-0024 | Profile, edit, view mode, Level 1 badge | flutter-ui-developer | mobile-product-designer |
| BLM-T-0025 | Saved addresses (22-J) | senior-flutter-developer | code-review-specialist |
| BLM-T-0026 | Delete account + sign out | senior-flutter-developer | mobile-security-specialist |
| BLM-T-0027 | Widget, unit and integration tests | senior-flutter-developer | mobile-qa-automation-engineer |

Then: full checks, company review, owner emulator check on the PC, commit.

## 10. Owner decisions (one card)

| ID | Question | Options | Recommendation |
|---|---|---|---|
| D1 | Which sign-in methods? | A) Email, phone, Google and Apple. B) Email and phone only. | **A**: easier sign-up helps growth. Real Google/Apple switch on later with a real project. |
| D2 | Can people look around without an account? | A) Yes, browse freely; sign in to post, request or chat. B) Sign in first. | **A**: more people try the app. |
| D3 | When must people add a phone number? | A) Before their first trip or request. B) At sign-up. | **A**: faster sign-up, fewer paid SMS later. Level 1 still needs email + phone. |

Not a decision now (Proposal): policy pages use draft text labelled for legal
review; the SMS choice is Firebase's own phone sign-in, to be switched on only
after the owner approves a real project and Blaze.

## 11. What Sami will need to do (later, one step at a time)

- Only at the end of the build: install the Firebase CLI on the PC and run the
  emulators to test on the Android emulator. Steps will be given one at a time.

## 12. Company review of this plan (15 Dec 2026)

| Reviewer | Verdict | Findings | Result |
|---|---|---|---|
| flutter-architect | CHANGES REQUESTED | 5 major, 7 minor | All applied in v2 (folders and repositories, Riverpod providers, router guard, data model, emulator safety, photoPath, index, acceptPolicies folded in, app_settings source, Google emulator = Assumption, deletion re-auth, ADR scope) |
| mobile-security-specialist | CHANGES REQUESTED | 5 major, 5 minor | All applied in v2 (App Check, rate limits + generic sign-in error, release-build guard, full deletion, EXIF strip, server policy versions, users rules, saved-address limit, Storage types, .gitignore). One item open by nature: Apple token revocation needs a real Apple setup. |

Both reviewers re-check the build against these points before Phase 2 is called done.
