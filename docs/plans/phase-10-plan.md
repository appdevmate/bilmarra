# Phase 10 plan: security, testing and optimization

- Status: v2, after the company plan review (section 13). APPROVED by the
  owner on 31 Dec 2026 (BLM-D-0021).
- Date: 31 Dec 2026
- Board: BLM-T-0107 (plan).
  Base: branch `claude/project-thread-kghsnf` (Phase 9, commit 63c712b).
- Spec sections (SPEC 29): 21 (safety and trust), 27 (security), 28 (testing).
- Exit check (Fact, SPEC 29): all test groups in section 28 pass; security
  review findings fixed or listed.
- Doers: firebase-backend-engineer, senior-flutter-developer,
  flutter-ui-developer, mobile-qa-automation-engineer (test runs),
  mobile-performance-engineer (measurements). Checkers: flutter-architect,
  mobile-security-specialist, code-review-specialist,
  mobile-product-designer, mobile-qa-automation-engineer
  (senior-flutter-developer checks the tests that QA wrote).

Labels: **Fact** = checked in the spec, repo or official docs.
**Assumption** = to be checked in the build. **Proposal** = needs the
owner's OK.

## 1. Cost and safety

- Fact: emulators only (`demo-bilmarra`). No real project, cost, deploy or
  external account.
- Fact: no payment feature. No new package in the phone app is planned.
- The automatic clean-up (section 4) deletes data. It runs only on the
  emulators until the owner approves a real project.

## 2. What was found before planning (31 Dec 2026)

| Finding (Fact) | Where | Plan |
|---|---|---|
| 718 of 718 app tests pass; 84.7 % of the app lines are run by them | `flutter test --coverage` | keep |
| The app code that talks to Firebase is almost not run by any test: orders, requests, support, trips and favorites repositories are at 0 to 1 %. The backend tests use their own client, not this code | coverage report | section 3 |
| Only 1 of the 7 journeys in SPEC 28 has an app integration test, and it needs a phone | `integration_test/` | section 3 |
| SPEC 21 asks for "fraud detection signals" and "suspicious activity monitoring". The dashboard shows numbers on one person's page, but nothing points the admin to that person | `admin_read.ts` | section 5 |
| Name and bio are written straight from the app: no limit on how often, and the blocked words are not checked. Each change can rewrite up to 5 trips, their copies and open requests | `firestore.rules`, `users` | section 6 |
| Nothing decides how long reports, evidence, problems, logs, support questions and old chats are kept | ADR 0014, data model | section 4 |
| 5 error messages are written to the phone log also in a release build; 3 hold the full error text. Server logs also hold full error texts | `trip_search_controller.dart` (2), `favorite_button.dart`, `report_trip_sheet.dart`, `identity_check_section.dart`; `jobs.ts`, `orders.ts`, `suspension.ts`, `trust.ts` | section 6 |
| The photo of an item is deleted before the evidence copy runs, and the copy refuses item photos | `account.ts`, `evidence.ts` | section 6 |
| The iPhone permission texts speak only of a profile photo, but photos are also used in requests and chat | `Info.plist` | section 6 |
| `npm audit`: 2 moderate findings, in development tools only | `functions/` | section 6 |

## 3. Testing (SPEC 28)

- **The real app in a real browser.** The phone app is started as a web page
  in Chromium on the cloud machine, against the emulators, with Flutter's
  `integration_test` and ChromeDriver (Fact: official way, docs.flutter.dev).
  This runs the real repositories, rules and functions together.
  Assumption: all plugins start in a browser. Push, camera and the photo
  picker do not count there; a photo is given by a test picker.
- First a small trial: start, sign in, link a phone, one callable, one
  upload. The Firebase web files come from the npm package (gstatic.com is
  blocked here, solved in Phase 9). Phone linking on the web needs reCAPTCHA:
  if that fails, the phone is linked through the Auth emulator and the gap is
  listed. How Android and iPhone read server answers stays a phone check.
- Test only: no web version of the phone app is made or published.
- The 7 journeys of SPEC 28 as app tests: registration to login; traveler
  publishes a trip; customer creates a request; traveler accepts the request
  and makes an offer; customer approves; order steps; delivery code and
  "I got it". Then also: chat and Share my number, review, report, support,
  account deletion. English, and the main journey again in Arabic.
- The same files can run on the owner's phone or Android emulator.
- If the browser way fails for a repository, that repository gets a test
  against the emulators from another client, and the gap is listed.
- **A table of SPEC 21, 27 and 28** in PROGRESS.md: every line, the test or
  code that proves it, and the result. Also: restricted categories off,
  safe-payment tips, public meeting places.
- **Security tests as one matrix:** every collection and every storage
  path x guest, stranger, the two people, suspended person, admin claim,
  for get, list, create, update, delete. Generated from one list; a
  collection in the rules that is not in the list fails the test. The same
  for callables: every callable x guest, wrong person, unknown extra key,
  wrong type.
- Leftovers: BLM-T-0071, BLM-T-0092, BLM-T-0104, BLM-T-0015.
- Coverage of the backend is measured too (development tool
  `@vitest/coverage-v8`). No fixed percentage as a goal; each uncovered
  refusal or permission check is covered or listed.
- One script `tool/check_all` runs format, analyze, tests, backend and
  end-to-end. A GitHub Actions file is Phase 11 (Proposal), because it can
  use paid minutes.

## 4. How long data is kept (decision D1)

Fact: Qatar's Law 13 of 2016 says not longer than needed for the purpose,
and gives no number of days (secondary source, Chambers guide 2026; a lawyer must confirm). Fact:
Google Play allows keeping some data for safety after an account is deleted,
if users are told clearly.

| Data | Proposal |
|---|---|
| Closed chats: messages and photos | 6 months after the order or request ended |
| Item description, link, brand, instructions, offer notes, item photo | 6 months after the end |
| The trip, request and order itself (item name, fee, status) | 24 months after the end, for everyone. So a person sees 2 years of history |
| Report and problem with its evidence (also after an account deletion) | 12 months after the decision |
| Support questions | 12 months after they are closed |
| Suspension history of a deleted account | 12 months after the deletion |
| Admin log and status log | ids 24 months; notes written by the admin 12 months |
| Reviews, scores, badge data | until the account is deleted, as today |
| Invites, deletion record | 24 months |
| Saved addresses, favorites, identity check status | until the account is deleted, as today |
| Counters (limits, alerts, signals) | 30 days after the last use |
| Notifications 30 days, phones 60 days, push marks 2 days | as today |

- Correction (Fact): the meeting address is already cleared at the handover
  or the end of the order, so it needs no row.
- Never removed: anything named in an open report, an open problem or a
  running order. It waits until that is decided. A report open for more than
  90 days is marked on the dashboard.
- Every collection and storage folder gets a row in
  `docs/data-retention.md`; a test fails when one is missing.
- Built as a daily job `dailyRetention` in small pages; it can stop and
  continue. Not with Firestore's own TTL: Fact, TTL leaves subcollections
  behind and cannot check for an open report.
- Order of deletion: files and subcollections first, then the document. A
  trip goes only after its requests and orders. Fact: today a deleted trip
  closes its requests through a trigger; tests prove that the clean-up
  changes no status, sends no notification and changes no rating or badge.
- Clock: `order.closedAt`, else `request.closedAt`. Support gets a new
  `closedAt`. The job never changes `updatedAt` (lists sort by it).
- Shown in the app under Profile > "Your data" in simple words, with links
  to blocked people, notifications and delete account.
- The `tick` command gets an option to pretend that months have passed.
- Not decided here: accounts that nobody uses for years, and backups
  (Phase 11, with the lawyer).

## 5. Safety signals (SPEC 21, decision D2)

- New dashboard page "To check": people for whom one of these is true.

| Signal | First value (Proposal) |
|---|---|
| Reported by different people | 3 in 30 days |
| Blocked by different people | 5 in 30 days |
| Problems opened against the person | 2 in 30 days |
| Orders cancelled by this person | 5 in 30 days, and more than half of all |
| Many completed orders with one person | 5 in 30 days, and more than half of all |
| Contact details or blocked words refused | 10 in 7 days |
| Wrong delivery codes | 10 in 7 days |

- Nothing happens automatically (SPEC 6 and 21, as in Phase 9). The admin
  opens the person, looks, and marks "Looked at" with a note, or suspends.
- Only different people with a confirmed phone count, each once, so fake
  accounts are less useful.
- `safety_signals/{uid}`: server only. Once a day the job starts from the
  recent reports, blocks, problems and orders, never from all users. The
  "refused" and "wrong code" numbers are small day counters without any text,
  written apart from the refused action.
- "Looked at" hides the person until new events pass the limit again.
- Not shown to the person or to others. Users are told in "Your data" that
  safety checks exist. Always deleted with the account.

## 6. Security work (SPEC 27)

- A full check of the app and backend against OWASP MASVS 2.1 (Fact: latest
  release) by mobile-security-specialist: storage, crypto, login, network,
  platform, code, privacy. Result in `docs/security-review.md`: each point
  passed, fixed, listed, or "needs a phone / real project".
- **Name, bio, area and removing the photo** go through new callables
  `updateProfile` (20 a day) and `removeProfilePhoto`. The rules then refuse
  every direct write to `users`. `createProfile` uses the same check:
  blocked words, contact details, links, handles. The app's
  `ProfileRepository` interface does not change.
- **Suspended people who come back (BLM-R-0033, decision D3).**
  - At a suspension the server saves a scrambled form (HMAC, key is a
    function secret with a version) of the confirmed phone, the verified
    email and the Google or Apple id. Never an unverified email.
  - `rejoin_blocks/{hash}`: server only; reason group and end date; the uid
    only while the account exists. At account deletion new
    hashes are added before any data goes; those saved at the suspension are
    never replaced (test: phone changed while suspended, then deleted). Ends 12 months after the deletion. If the sign-in was removed
    in another way, the daily job starts the 12 months.
  - Checked in `createProfile`, `refreshVerification`, `publishTrip` and
    `createRequest`, because a phone can be added later. A block that holds
    the caller's own uid is ignored: the normal suspension check applies.
  - Lifting the suspension removes it. The admin can remove it after a
    question (logged), because a phone number can get a new owner. The new
    person sees a neutral text and can write to support.
  - It is told on the delete screen and in the privacy policy. A lawyer must
    confirm it before launch. Limit: a new number with a new email is not
    recognised.
- **Exact trip times and notes (BLM-R-0015, decision D4).** Today every
  signed-in account reads them. New rule: the traveler's own trips, or a
  visible trip when the sign-in token has a confirmed phone, the person has a
  profile and is not suspended. Everyone else reads `trips_public`. The app chooses the
  collection by the token, refreshes the token after a phone is added, and
  once more after a refusal. Tests: no phone, just added, added on another
  phone, own trips, opened from an alert, followed traveler. Also: phone but no profile, and a suspended person with
  a phone. If the refusal stays after one refresh, the app uses
  `trips_public` for that session. Exact or rounded time labels follow the
  collection, not the sign-in. Limits: one confirmed phone can still collect
  trips; a blocked person who made a profile first and added the phone later
  can still read trips, but cannot publish or request.
- **Account takeover:** old phone numbers with a new owner, change of phone
  or email only after a fresh sign-in, a notice to the owner, "Sign out on
  all phones". Each is fixed or listed.
- **Every direct write of the app** (language and switches, saved places,
  read marks, upload slots) is listed with its worst cost: accepted or moved.
- Admin: BLM-T-0100 (item photo: copied when a report or problem is made, and
  again before the request data is deleted; a failed copy stops the
  deletion), BLM-T-0102 (report ids as an HMAC of reporter and
  target, so one report per person per target stays; hidden log rows).
- Phone: BLM-T-0091 (push on and off in order), BLM-T-0030 (saved data after
  account deletion), no error text in release logs or server logs (codes
  and ids only, a test blocks new cases), right iPhone photo
  texts, BLM-R-0016 (iPhone backup) prepared but not tested without a Mac.
- App Check: Fact, on for every callable outside the emulators; a test
  checks it for each one. Firestore and Storage enforcement is a switch in
  the Firebase console: goes on the Phase 11 list, with: protection against
  guessing emails, SMS only for Qatar with a daily limit, password policy,
  App Check for sign-in.
- Secrets: a scan of the whole git history. Packages: `npm audit fix`,
  `flutter pub outdated`; no major upgrades without a reason.
- Attack test: a script with a normal user's token tries 30 known attacks
  on the emulators (own rating, foreign chat, skipped status, foreign
  upload slot, guessed ids). It stays in the repo as a test.

## 7. Speed and cost (optimization)

- Measure first, then change. Script with 2,000 trips, 2,000 people, 5,000
  requests on the emulators; counts document reads and writes for: Home,
  search, trip page, orders list, opening a chat, sending a message,
  a profile change, the 15-minute jobs, the dashboard overview.
- Fact: emulator times say little about the real cloud. Numbers of reads
  and writes are the same and decide the cost, so these are the goal.
- Search (BLM-T-0044, BLM-R-0012): the numbers decide between keeping
  today's search or adding one more server filter. No paid search service.
- App: Trips, Orders and chat with long lists, looked at with a profile
  run in the browser; pictures loaded at screen size. A real frame rate
  needs the owner's phone (part of the owner check).
- Start of the functions: Fact, loading all code takes about 0.55 s on this
  machine. Assumption: loading only what a function needs makes the first
  call faster; done only if the measurement shows it.
- Result in `docs/performance.md`, with an estimate of reads and writes for
  1,000 active users. Prices are checked in Phase 11.

## 8. Small leftovers

BLM-T-0103, BLM-T-0105 (cause of the dark mode bug), BLM-T-0106 (dark mode
greys, Arabic plurals, spacing, dark mode check of five screens with
pictures). The brand green stays (BLM-D-0020).

## 9. Order of work

**Part 10A (security):** browser trial, matrix, journeys, `updateProfile`,
D3, D4, evidence, security review. Then company review and commit.

**Part 10B (data and speed):** clean-up job (first a dry run that only
counts), signals, "Your data", measurements, optimization, leftovers. Then
company review, commit and the owner check on the phone and dashboard.

## 10. Decisions for the owner

- **D1 How long data is kept (Proposal):** the table in section 4.
- **D2 Safety signals (Proposal):** a list for the admin, never an automatic
  punishment.
- **D3 Suspended people (Proposal):** after deleting the account, the same
  phone or email cannot come back for 12 months. After that it can.
- **D4 Exact trip times and notes (Proposal):** only for people with a
  confirmed phone.
- BLM-R-0014 (guests see the traveler's name and photo): Proposal, keep it.
  It helps growth, and guests cannot open profiles.

## 11. Risks

- The browser is not a phone. Android and iPhone behaviour still needs a
  phone (BLM-R-0001, BLM-R-0002).
- A clean-up job with a bug deletes too much. Answer: a dry run that only
  counts, tests at one day before and after each limit, and an open report
  always wins.
- The legal text and the times need a lawyer before launch.

## 12. Not in this phase

Real push, Crashlytics and Analytics, release signing, store texts, the web
page for account deletion (Fact: Google Play asks for one), two-step admin
sign-in, hosting, CI: Phase 11. Download of one's own data in the app: until
then by a support question.

## 13. Company plan review

| Reviewer | Verdict v1 | Applied in v2 |
|---|---|---|
| flutter-architect | CHANGES REQUESTED (5 high, 6 medium, 1 low) | all 12 |
| mobile-security-specialist | CHANGES REQUESTED (4 high, 7 medium, 1 low) | all 12 |

Round 2: both APPROVE, on condition that 6 small text additions go in. All
were added; the orchestrator checked that the text is in.
