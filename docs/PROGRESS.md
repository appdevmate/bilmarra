# Bilmarra progress

## Current phase
Phase 10 (security, testing, optimization): BUILT on 31 Dec 2026, on the
Firebase Emulator Suite only (nothing is deployed). Owner approved plan v2 on
31 Dec 2026 (BLM-D-0021): D1 old data goes by itself, D2 "To check" page and
nothing automatic, D3 a suspended person cannot join again for 12 months, D4
exact trip times only with a confirmed phone. Waiting for the owner check.
Plan: docs/plans/phase-10-plan.md. Branch `claude/project-thread-axeh85`.

Phase 9 (admin dashboard): DONE on 31 Dec 2026, on the Firebase Emulator
Suite only (nothing is deployed). Owner approved plan v2 on 29 Dec 2026 (BLM-D-0019): D1 dashboard
website on the owner's PC, no hosting; D2 one admin; D3 stop a trip, an open
request, or an order before purchase; D4 suspended people see the reason and
can write to support; D5 blocked words "refuse" and "check".
Company review: security, architecture, design and QA APPROVE (round 2), code
review APPROVE (round 3). Open Low findings are listed for Phase 10:
BLM-T-0100 to BLM-T-0106.
Owner check (BLM-T-0099) PASSED, 29 to 31 Dec 2026: sign-in, Overview, support answer,
suspend and lift, activity log, report, and Arabic work on the owner's PC and
phone; the dashboard also in dark mode. Small display fixes from it are done
(both reviewers APPROVE) and seen on the phone on 31 Dec 2026. Dark mode on
the phone showed one bug: the category names on Home stayed dark after a
change to dark mode. Fixed with a test, and seen on the phone on 31 Dec 2026.
The owner keeps the brand green in the phone app as it is (BLM-D-0020). Known
limit: white text on it has a contrast of 3.3:1, the guideline is 4.5:1.
Next: Phase 10, when the owner says.
Branch `claude/project-thread-kghsnf`.

Phase 8 (reviews and notifications): BUILT on 28 Dec 2026 on the Firebase
Emulator Suite. Owner approved plan v2 on 28 Dec 2026 (BLM-D-0018): D1
reviews open 7 days, hidden until both wrote; D2 trusted traveler badge; D3
no names or items on a locked screen, trip alerts off at the start; D4 push
built now and tested later; D5 invite code without reward. All 5
company reviewers APPROVE (round 2). Owner phone check PASSED 29 Dec 2026
(English and Arabic); small fixes after it (BLM-T-0093) are tested by the
automatic tests, not yet seen on the phone. Phase 8 is DONE, except real
push, which is NOT tested (BLM-T-0090, needs a real Firebase project).
Branch `claude/project-thread-f0sm5z`. Next: Phase 9 (admin), when the owner
says.

Phase 7 (orders and delivery): BUILT and company-reviewed on 22 Dec 2026,
on the Firebase Emulator Suite. Owner approved plan v2.1 on 22 Dec 2026
(BLM-D-0017): D1 time limits (confirm 12 hours, buy 12 hours after the trip
returns, hand over 72 hours, report 24 hours after delivery); D2 cancel only
before purchase; D3 6-digit delivery code with "I got it" as the backup; D4
a problem, or a block after purchase, puts the order on hold. All 5 company
reviewers APPROVE (round 2, plus a code review of the last small fixes).
Owner phone check PASSED 28 Dec 2026 after 4 small fixes. Phase 7 is DONE.
Branch `claude/project-thread-w0ker9`. Next: Phase 8 (reviews and
notifications), when the owner says.

Phase 6 (chat between the two people of a request): BUILT and
company-reviewed on 21 Dec 2026, on the Firebase Emulator Suite. Owner
approved plan v2.1 on 21 Dec 2026 (BLM-D-0016): D1 chat open from the
moment the request is sent, read-only after it closes; D2 limits (text
1-1000, caption 0-300, photo 5 MB, 20 messages a minute, 200 messages and
30 photos a day; numbers, emails and links typed in chat refused; Share my
number only after the fee is agreed); D3 block closes the chat and the
open and agreed requests between the two, the blocked person sees only a
neutral reason; D4 chat and receipt photos, re-encoded on the server.
All 5 company reviewers APPROVE (3 rounds). Owner phone check PASSED 22
Dec 2026 after 2 small fixes. Phase 6 is DONE. Branch `claude/project-thread-3s3v7e`.

Phase 5 (item requests and fee agreement): DONE. Owner phone check PASSED
21 Dec 2026. Built and company-reviewed on
20 Dec 2026, on the Firebase Emulator Suite. Owner approved plan v2 on 20
Dec 2026 (BLM-D-0014): D1 limits (quantity 1-20, item price and budget up
to 1000 QAR, fee 0-1000 QAR, offer note 150, 10 offers per request, an
offer lives 24 hours, 10 open requests per customer, 1 per trip, 20
waiting per trip, 20 new requests a day); D2 making an offer approves it,
the other side accepts; D3 the order is made in Phase 7 from the agreed
request; D4 one item photo seen by the two people only. All 5 company
reviewers APPROVE (security round 1 and 2, code review, architect and QA
round 2, designer round 3). Waiting for the owner phone check.
Branch `claude/project-thread-2eqval`.

Phase 4 (trip publishing and management): BUILT and company-reviewed on
16-19 Dec 2026, on the Firebase Emulator Suite. Owner approved plan v2 on
16 Dec 2026 with D1 limits (1-10 requests, 1-50 kg, fee 0-1000 QAR, notes
300, max 5 open trips, departure at most 30 days ahead, return at most 7
days after departure, 10 new trips a day), D2 listed places only, D3 guest
copy `trips_public` with rounded times, D4 unfinished trip on the phone
only. All 5 company reviewers APPROVE (round 2). Owner phone check
PASSED on 20 Dec 2026 after 1 fix (offline "no places"). Phase 4 is DONE.
Branch `claude/project-thread-8t34wl`.

Phase 3 (home and trip discovery): BUILT and company-reviewed on 15 Dec
2026, on the Firebase Emulator Suite. Owner approved plan v3 on 15 Dec 2026
(D1 trips from the Firestore emulator with seeded sample trips; D2 simple
built-in area map, no Google Maps; D3 "near you" from an area the user
picks, no GPS; D4 guests see times rounded to the hour on screen).
Owner emulator check PASSED on 16 Dec 2026 after 1 fix (see below).
Phase 3 is DONE.

Phase 2 (sign-in and accounts): BUILT and company-reviewed on 15 Dec 2026,
on the Firebase Emulator Suite (project demo-bilmarra). Owner approved the
plan on 15 Dec 2026 (D1 email + phone + Google + Apple, D2 browse without an
account, D3 phone needed before the first trip or request).
Owner emulator check PASSED on 15 Dec 2026 (see below). Phase 2 is DONE.
Phase 1: DONE (owner emulator check passed 15 Dec 2026).

## Done (Phase 10)
- Security: name, bio and photo only through functions, rejoin blocks, exact
  trip times, evidence photos, a check of every collection and file path
  with 7 kinds of person and of every function with a guest and a stranger,
  57 attacks. docs/security-review.md.
- Old data: job `dailyRetention`, docs/data-retention.md, ADR 0016.
- "To check" on the dashboard; "Your data" in the app.
- Speed and cost: docs/performance.md. Search, reminders and pictures better.
- 8 journeys through the real app in Chromium against the emulators.
- `tool/check_all.sh`: every check with one command (not run as a whole on
  31 Dec 2026; each step was run alone).

## What the SPEC asks and where it is (Phase 10)
| SPEC | Where |
|---|---|
| 21 Verified badges, report, block, suspension, disputes | Phases 6 to 9, tests `phase9`, `orders`, `chat` |
| 21 Fraud signals, monitoring | `signals.ts`, page "To check" |
| 21 Audit logs, rate limiting | `admin_audit_logs`, `audit_log`, `rate_limit.ts` |
| 21 Restricted categories off, public meeting places, payment tips | feature flags, meeting page, chat and order notes |
| 27 Sign-in, rules, rights, input checks | `security_rules.test.ts`, `security_callables.test.ts`, `attacks.e2e` |
| 27 Secrets | function secrets, scan of the git history |
| 27 App Check | on for every function outside the emulators; Firestore and Storage in Phase 11 |
| 27 Account deletion, privacy controls | `account.ts`, "Your data" |
| 28 Unit and widget tests | `test/unit`, `test/widget` |
| 28 Seven integration tests | `integration_test/journeys_test.dart`: account, order-en, order-ar, chat, cancel, problem, times, help |
| 28 Security tests | the same files as 27; phone number: `chat`, `attacks.e2e` |
| 28 Arabic and English | journey `order-ar`, `arabic_large_text_test.dart` |

## Last check run, Phase 10 (31 Dec 2026, final code)
- `dart format`: 0 changed. `flutter analyze`: No issues found. Backend lint:
  clean.
- `flutter test`: 756 passed, 0 failed.
- Backend tests in 4 parts: 1,008 passed. After the last small fixes the
  three files they touch ran again: 205 passed.
- `npm --prefix functions run test:e2e`: 88 passed (before the last small
  fixes).
- Journeys in Chromium: 8 of 8 passed. One run before it had 7 of 8: two
  journeys had made the same test phone number. The test tool was corrected.
- `npm --prefix functions run tick "--" months=7` on the emulators: 3 old
  chats and item details removed.
- Backend coverage, measured before the review fixes: 95 % of the statements,
  89 % of the branches. Lowest: `index.ts` (76 %, only wiring), `push.ts` and
  `images.ts` (86 %).

## Company review, Phase 10
| Reviewer | 10A round 1 | 10A and 10B | After the fixes |
|---|---|---|---|
| mobile-security-specialist | CHANGES NEEDED | CHANGES NEEDED (2 medium, 3 low) | APPROVE |
| code-review-specialist | CHANGES NEEDED | APPROVE (4 low) | APPROVE |
| flutter-architect | CHANGES NEEDED | CHANGES NEEDED (2 medium, 3 low) | APPROVE |
| mobile-qa-automation-engineer | CHANGES NEEDED | CHANGES NEEDED (5 medium, 3 low) | APPROVE, on condition that one test date is fixed and passes: done |
| mobile-product-designer | - | CHANGES NEEDED (3 medium, 5 low) | APPROVE |

All points are fixed or listed (BLM-T-0108, 0111, 0112, 0113). The last small
points (the second suspension of the same phone, the map with more pages, two
texts) were fixed after the last look and are checked by the tests only.

## Phase 10: what was not tested
- A real phone (owner check), an iPhone, a real Firebase project.
- Real push, SMS, Google and Apple sign-in, App Check.
- Speed in the real cloud and the frame rate on a phone.
- Low test gaps: BLM-T-0015, 0071, 0092, 0104. No direct test: the app opens
  its own closed trip without a phone, and falls back to the guest copy.
- The daily job on real old data: only with test dates.

## Done (Phase 9)
- Backend: 17 admin callables behind one guard, a log entry for every change
  and every look at private data, suspension with clean-up, reports of
  people, copies of photo evidence, blocked words, support, numbers.
- Dashboard (`lib/main_admin.dart`): sign-in, Overview, Reports, Problems,
  Users, Trips, Requests and orders, Support, Identity checks, Settings,
  Activity log. Arabic and English, light and dark, PC and tablet.
- App: Help page (12 questions and "Write to us"), banner for suspended
  people, "Report this person", identity check, "This is not allowed".

## Mocked (Phase 9)
- Identity check: `MockIdentityProvider`, emulators only, labelled "Test
  version". Nothing is really checked.

## Browser run by hand, Phase 9 (29 Dec 2026, cloud machine, Chromium)
Dashboard (web build) against the emulators; steps typed by a script that is
not in the repository. Worked: sign-in (wrong password, account without the
right, back to the address asked for), all pages, details, chart, deciding a
problem, answering support, suspending a person and the clean-up after it,
email and phone after a tap, filters in the address and the Back button,
Arabic, dark mode, 420 px width, reload keeps the sign-in, a new tab asks for
it again, no connection, a page that does not exist, own account hidden,
right taken away while signed in.
Bug found and fixed: in a browser the Firebase SDK adds " [403]" to each
error, so every server refusal showed "Something went wrong". Checked again
in Chromium after the fix: refusals and "no connection" show the right text.
The last small review fixes (round 2) were not run in a browser, only in the
automatic tests.

## Last check run, Phase 9 (29 Dec 2026)
- `flutter analyze`: No issues found. `dart format`: 0 changed.
- `flutter test`: 717 passed, 0 failed. After the small fixes of the owner
  check: 716 passed and 1 failed (it looked for the old text); that test was
  corrected and its file `admin_test.dart` passed. After the dark mode fix
  (31 Dec 2026): 718 passed, 0 failed.
- Backend tests (run in 4 parts): 774 passed. `tsc` and `eslint`: clean.
- `npm --prefix functions run test:e2e`: 29 passed.

## Phase 9: what was not tested
- The dashboard on Windows with `tool\run_admin.ps1` (owner check).
- Two-step sign-in, web App Check, hosting: not built (Phase 11).
- Seed data has no reports or problems: they are made by using the app.

## Done (Phase 8)
- Backend: `submitReview`, `moderateReview` (admin, no screen until Phase 9),
  ratings (one person counts once), trusted badge, `notify()` in the same
  transaction as every change, push triggers with a test sender,
  `registerDevice` / `unregisterDevice`, reminders 2 hours before a limit,
  trip alerts, invite codes, new rules, account deletion of all new data.
- App: review form and reviews on profiles, report a review, badge,
  notification list with bell and unread number, banner, switches, push
  client (off on the emulators), question about phone notifications after
  the first request or trip, invite page, invite code at sign-up.
- Arabic name of the badge: "مسافر مجرّب" (designer's proposal; the owner can
  change it).
- Bugs found by the new tests and fixed: scrolled-away fields of "Complete
  your profile" were not checked (BLM-T-0088); the question about phone
  notifications closed together with the form and was never seen.

## Phase 8 exit check (SPEC 29) and what was not tested
- Tested on the emulators: reviews, ratings, badge, notification list,
  reminders, alerts, invites, and the exact push messages in two languages.
- NOT tested: real push, the phone's own permission question, a tap on a
  real push, `FcmPushSender`, `FirebasePushClient`, an Android or iOS build
  with the new push code, and the real scheduler.
- Leftover (Low): when the 7 days end while the review page is open, the
  form closes, but the other person's review shows only after the page is
  opened again.

## Owner phone check, Phase 8 (29 Dec 2026): PASSED
Real Android phone, Traveler and Customer accounts, English and Arabic.
Worked: invite code and joined friend, notification list and bell number,
opening from a notification, order from request to completed, reviews hidden
until both wrote and then shown together, rating on the profile,
notification switches. The Phase 7 fixes (BLM-T-0082, BLM-T-0083) worked too.
Not checked on the phone: real push, dark mode, the trusted traveler badge.
Fixes after it (BLM-T-0093; design and code review APPROVE, round 2; their last low
points were fixed after that, as they suggested):
- Status labels ("Sent" and all others) use dark text on a light tint, at
  least 4.5:1 in light and dark. One shared `StatusChip`. "Your turn" is now
  a solid tag.
- Space under "Mark all as read". Stars always below the name in the review
  form. "4 of 5" is no longer cut over two lines.
- Text a person typed keeps its own direction (`UserText`), so an English
  full stop is on the right side in the Arabic app.
- Arabic for a full trip is now "ممتلئة" ("مكتملة" reads as completed).
- The emulator `tick` command uses the Storage emulator.

## Company review, Phase 8
Round 1: security APPROVE (5 low findings); code review, architect, designer
and QA asked for changes. All fixed or listed. Round 2: all 5
APPROVE (code review, architect, designer, security, QA). Small leftovers are
BLM-T-0091 and BLM-T-0092. The designer could not judge colours and Arabic
line breaks without pictures: they are part of the owner phone check.

## Last check run, Phase 8 (28 Dec 2026, cloud machine)
- `dart format`: 213 files, 0 changed. `flutter analyze`: No issues found.
- `flutter test`: 627 of 627 passed (one full run, after all fixes).
- Backend: lint clean, 657 of 657 passed (12 files).
- End to end with functions: 23 of 23 passed (6 files).

## Last check run, fixes after the phone check (29 Dec 2026, cloud machine)
- `dart format`: 0 changed. `flutter analyze`: No issues found.
- `flutter test`: 633 of 633 passed (one full run). Functions lint clean.
- `tick` smoke run on the emulators: no storage warning.
- Backend and end-to-end tests not run again: no backend source changed
  (only the emulator script).

## Done (Phase 7)
- Backend (functions/src/orders.ts, order_moves.ts, order_writes.ts,
  delivery_code.ts): `advanceOrder`, `cancelOrder`, `setMeetingPoint`,
  `agreeMeetingPoint`, `createDeliveryCode`, `submitDeliveryCode`,
  `confirmReceipt`, `openDispute`, `withdrawDispute`,
  `addDisputeStatement`, `resolveDispute` (admin, no screen until Phase 9),
  and the order deadlines in the 15-minute job. Moves:
  docs/order-state-machine.md. Design: ADR 0010.
- Block, suspension, account deletion and trip cancel follow the "System
  events" table. The other person never sees the cause.
- App: order page (status, who acts next, time limit, progress, meeting
  point), buttons with a loader where the user tapped, delivery code
  (show / type), meeting point, report a problem / add your side / take it
  back, order status and "Your turn" in the Orders list, completed orders
  on the traveler profile. Arabic and English.
- Saved data is cleared from the phone at every sign-out, tried again at
  the next start if it failed, and left out of Android backups.
- BLM-T-0073 done: `chatAccess` is the one helper for chat open, receipt
  and share.

## Phase 7 exit check (SPEC 29) and what was not tested
| Exit check | Where it is tested |
|---|---|
| Every status move, by every role, allowed or refused | orders.test "every status x action x role"; order_moves.test compares the code with the document |
| Only the backend changes the status | firestore.rules.test orders block |
| Delivery code is checked by the backend, stored only as a hash | orders.test "delivery code (D3)" |
| Time limits | orders.test "deadlines and the job (D1)" |
| Agreed to completed, two real clients | e2e orders.e2e |
| Screens: loader, loading, error, Arabic, 200 % text | orders_test |
Not tested here (manual or later):
- A real phone (owner check below), above all: clearing saved data at
  sign-out and signing in again without a restart.
- iOS (no Mac). Android device or emulator (no Android SDK in the cloud).
- The real Cloud Scheduler and the real ORDER_CODE_SECRET (emulator only).
- Push notifications: Phase 8.
- Small open points: BLM-T-0081.

## Company review, Phase 7
| Reviewer | Round 1 | Round 2 |
|---|---|---|
| code-review-specialist | CHANGES REQUESTED | APPROVE, and APPROVE of the last small fixes |
| mobile-security-specialist | CHANGES REQUESTED | APPROVE |
| flutter-architect | CHANGES REQUESTED | APPROVE (also BLM-T-0073) |
| mobile-product-designer | CHANGES REQUESTED | APPROVE |
| mobile-qa-automation-engineer | CHANGES REQUESTED | APPROVE (condition: this file updated, done) |

## Last check run, Phase 7 (22 Dec 2026)
- `dart format --set-exit-if-changed`: 0 changed. `flutter analyze`: No
  issues found.
- `flutter test`: 538 passed.
- `npm --prefix functions run lint` and `build`: clean.
- Backend emulator tests: 550 passed. End-to-end: 22 passed.

## Owner check, Phase 7: PASSED (28 Dec 2026) after 4 small fixes

- The owner saw the new label as a picture and said OK; the 4 fixes were not
  run on the phone.
- Worked on the phone: change accounts without closing the app,
  request, accept, shop, buy, meeting point, delivery code (wrong and
  right), report a problem and take it back.
- Fixed (BLM-T-0082): "You both agreed." was hard to see; a new account
  kept the old customer/traveler choice; the reporter saw "You added your
  side.". 539 app tests pass; the 2 changed test files were run again after
  the review fixes (122 pass). code-review-specialist and
  mobile-product-designer: APPROVE.
- Fixed (BLM-T-0083): "I got it" could shorten the time a hold gave to
  report a problem. 551 backend tests pass. mobile-security-specialist and
  code-review-specialist: APPROVE.
- Arabic orders list and order page looked right on the phone.
Two accounts (Traveler, Customer): new trip and request, agree the fee,
confirm, shop, buy, meeting point, code, "I got it"; one order with a
problem that is taken back; sign out and sign in again without closing the
app.

## Done (Phase 6)
- Backend (callables, 2nd gen, functions/src/chat.ts): `sendMessage`,
  `markConversationRead`, `sharePhone`, `stopSharingPhone`, `blockUser`,
  `unblockUser`, `setProfilePhoto`; `reportContent` takes conversations
  (last 30 messages as evidence, never a number). Design: ADR 0009.
- `conversations/{requestId}` made with the request; every close path
  (decline, cancel, offer expiry, trip full, trip cancelled/ended, block,
  suspension, account deletion) makes it read-only and deletes shared
  numbers in the same transaction.
- Share my number: the verified number from Firebase Auth, stored only in
  `shared_phones`, only after the fee is agreed; Stop sharing removes it.
- Unread counts: `chat_state/{uid}` (tab badge, request rows, Chat button);
  read receipts ("Seen") from `lastReadAt`.
- Block and suspension close requests with the neutral reason "closed";
  the real cause is only in `audit_log.reason` (+ `actorUid`, closes
  BLM-R-0018).
- Photos: one upload slot per kind; the server checks, re-encodes with
  sharp (no EXIF/GPS, pixel limit, max 2048 px / avatar 512 px) and saves
  chat, item and profile photos (closes BLM-R-0020 and BLM-R-0008,
  BLM-T-0064 done). Chat photo files have a random part, so a seen photo
  can never be swapped; only the two people can read them.
- Rules: no client writes to any chat data; parties-only reads; blocks
  readable by the blocker only (list up to 200).
- App: chat screen (live messages, older pages, sending / Not sent /
  Retry / Discard, photos and receipt photos, day headers, Seen, safety
  note that scrolls away, read-only bar, connection banner), Share / Stop
  sharing with confirm (number shown left-to-right, Call and Copy), Block
  and Report from the menu, Blocked people in Profile, unread badges on
  the Orders tab, request rows and the Chat button. Arabic and English,
  plurals, large text.

## Phase 6 exit check (SPEC 29) and what was not tested
| Exit check | Where it is tested |
|---|---|
| Messages appear live for both people | e2e chat.e2e (two clients, listeners); widget chat_test send / live |
| Only the two people can read the chat | firestore.rules.test chat block, storage.rules.test chat photos; chat.test "stranger ... not-found" |
| Phone shown only when its owner shares it | chat.test "Share my number" (after agreement, from Auth, removed on stop and every close path and block); widget share tests (en + ar) |
| Chat read-only after close | chat.test "every close path ..." (decline, cancel, expiry, trip full, trip cancelled, suspension, block) |
| No payment screens | chat_logic_test "no payment words" in every chat string |
Not tested here (manual or later):
- Two accounts on a real phone (owner check below): live chat, Seen,
  badges, photo picker and camera, full-screen photo, `tel:` dialer,
  number alignment in Arabic.
- Push notifications: Phase 8 (the emulator suite has no FCM).
- iOS (no Mac); any Android device or emulator run (no Android SDK in
  the cloud).
- sharp on the real Cloud Functions Node 22 runtime (tested on Linux x64
  here; check on staging).
- Accepted lows (board BLM-T-0071): logger spy for the number; strict key
  list tests for every chat callable; audit checks for share / stop /
  unblock; storage rule `removed` field; huge-image test on the chat path;
  customer cannot see "Receipt photo" in the app; screen-reader label
  test.

## Owner check, Phase 6: PASSED (22 Dec 2026) after 2 small fixes
- Fact: steps 1-4 passed on Sami's phone: B sent "Hello" and a photo; A
  saw the Orders badge (2), "2 new" on the row, "Chat (2 new)", both
  messages, and accepted the fee (badge cleared after reading).
- Found and fixed (BLM-T-0074): the "Fee agreed" card still said "Chat
  is coming soon." Now "Next: agree how and when to pay in the chat." (en
  + ar), with a test that the old text is gone. mobile-product-designer
  APPROVE. `flutter test` 387 passed.
- Step 5: A shared the number; it showed after about 2 s with no loader.
  Added (BLM-T-0075): a thin progress bar under the title while share /
  stop sharing / block runs, and the menu is off meanwhile (no double
  tap). Test added; `flutter test` 388 passed. code-review-specialist
  APPROVE (designer view: standard Material pattern).
- After the update: the Customer saw the number with Call and Copy; Stop
  sharing removed it ("No longer shared"); "Seen" shows; the new "Fee
  agreed" text and the loading bar on share / stop sharing show on the
  phone. Not tried on the phone: block, report, Arabic (widget tests).
Steps (one at a time when asked):
1. Pull branch `claude/project-thread-3s3v7e`, run `flutter pub get`, then
   `npm --prefix functions install` (new package sharp).
2. Start the emulators, then `npm --prefix functions run seed`.
3. `.\tool\run_on_phone.ps1`. Account A publishes a trip; account B asks
   for an item (as in Phase 5).
4. B opens the request > Chat, sends "Hello" and a photo. A sees them,
   with a badge on Orders.
5. A agrees the fee; then Share my number from the chat menu. B sees Call
   and Copy. A stops sharing: the number goes away.
6. Optional: Block from the menu (the request closes for both), Report,
   Arabic.

## Company review (Phase 6)
| Reviewer | First verdict | Final verdict |
|---|---|---|
| mobile-security-specialist | CHANGES REQUESTED (1 medium-high, 3 medium, 4 low) | APPROVE round 2 (fixed; 4 and 7-8 on the board) |
| code-review-specialist | CHANGES REQUESTED (3 major, 7 minor) | APPROVE round 3 (last minor fixed after) |
| flutter-architect | APPROVE (2 medium, 6 low; fixed or on the board) | APPROVE |
| mobile-product-designer | CHANGES REQUESTED (2 high, 5 medium, 7 low) | APPROVE round 2 (lows on the board) |
| mobile-qa-automation-engineer | CHANGES REQUESTED (3 high, 6 medium, 6 low) | APPROVE round 2 (with the exit table above) |
Doers: firebase-backend-engineer, senior-flutter-developer,
flutter-ui-developer. Plan reviewers: flutter-architect,
mobile-security-specialist (plan v2.1, 2 rounds). Found by tests while
building: transaction read-after-write (fixed), safety note took half the
screen at 2x text (now scrolls with the messages), empty chat overflow at
2x (fixed).

## Last check run (21 Dec 2026, cloud machine, Phase 6 after review)
```
$ dart format --output=none --set-exit-if-changed lib test
Formatted 174 files (0 changed)
$ flutter analyze
No issues found!
$ flutter test
01:32 +386: All tests passed!
$ npm --prefix functions run lint      (clean)
$ npm --prefix functions run build     (clean)
$ firebase emulators:exec --project demo-bilmarra --only auth,firestore,storage "npm --prefix functions test"
 Test Files  8 passed (8)
      Tests  417 passed (417)
$ npm --prefix functions run test:e2e
 Test Files  5 passed (5)
      Tests  17 passed (17)
```

## Done (Phase 5)
- Backend (callables, 2nd gen, functions/src/requests.ts): `createRequest`,
  `makeOffer`, `acceptOffer`, `declineRequest`, `cancelRequest`,
  `markRequestSeen`. Strict key lists, D1 limits, no contact details or
  links in free text, phone needed, active profile, rate limits (create
  20, offer 60, accept/decline/cancel 40, seen 200 a day). Every move in a
  transaction, written to `audit_log` (no item text). Accept records
  `agreedFeeQar` and +1 on the trip; when the trip fills, its other open
  requests close as trip_full.
- Request statuses submitted, reviewing, negotiating, quote_accepted,
  rejected, cancelled, expired. Offer history in `offers` (open,
  countered, accepted, expired, closed). One open offer at a time; only
  the other side can counter or accept it (D2).
- 15-minute job also expires offers (24 h, never past the trip's return)
  and removes old photo upload slots. Trip close / suspension / account
  deletion close or scrub requests (names, text, notes, photo).
- Item photo (D4): the app removes location data and uploads to one slot;
  the server checks type, size, age and JPEG bytes, copies it (no download
  token) and only the two people can read it. Product link: https shop
  link only, host shown, "Copy link" (the app never opens it).
- Rules: `trip_requests` and `offers` read by the two people only (list
  limit 20), no client writes. 4 new composite indexes.
- App: request form (phone gate, trip check, optional details folded,
  scroll to the first wrong field, photo, safety note, "item is allowed"),
  request page (each side's actions, your-turn / waiting / expired / agreed
  banners, offer history, Request again for the same place), Orders tab
  is now "My requests" with "I asked" / "For my trips" and Load more, and
  a Requests button for the trip owner. Arabic + English, RTL, 2x text.
- Carry-overs: BLM-T-0054 sample repositories moved to test/helpers;
  BLM-T-0043 favorites messages, report note limit, favorite at limit-1
  and two saves at once; BLM-T-0055 Arabic edit flow at 2x (widget test).

## Phase 5 exit check (SPEC 29) and what was not tested
| Exit check | Where it is tested |
|---|---|
| Agreed fee only after both approve | backend requests.test "negotiation (D2 ...)", rules test "no client writes"; widget requests_test accept flows |
| Offer history stored | requests.test "history kept", e2e requests.e2e; widget "the offer history shows every offer" (en + ar) |
| Trip capacity limit | requests.test "capacity (SPEC 22-E)" incl. races; e2e trip-full |
| No payment screens | requests_logic_test "no payment wording" (scans ar + en strings) |
Not tested here (manual or later):
- The real app with two accounts on a device (owner check below).
- BLM-T-0057 places offline emulator integration test: needs an Android
  device or emulator (no Android SDK in the cloud). The Phase 4 widget
  test of the screen stands in.
- BLM-T-0055 publish integration test on a device (widget tests only).
- iOS (no Mac). Composite indexes: the emulator does not check them
  (indexes.test checks the file covers each query).
- Accepted lows: rate-limit tests for offer/accept/decline/cancel/seen
  (createRequest 19/20 is tested); e2e trigger waits use a sleep loop
  (no shared waitFor helper); audit log not checked for seen / trip_full
  / suspension moves; an open request with no expiry time (broken data
  only) is not expired by the job; decline/cancel write the offer status
  with merge (a missing offer gets a status-only stub, hidden by the app);
  download-token removal on copy checked only on the emulator (check on
  staging, security note).

## Owner check, Phase 5 (21 Dec 2026): PASSED after 2 small fixes
- Fact: on Sami's phone, steps 1 to 6 passed. Both A and B see "Fee
  agreed: 25 QAR" (offers 20 -> 25 with a note -> accepted), in the
  list and on the request page. Not tried: optional step 7 (decline,
  cancel, Arabic on the phone; covered by widget tests).
- Found and fixed (BLM-T-0065):
  - Request form: the Item name hint touched the Quantity label. Added
    the 12 px gap. Tests in English, and in Arabic at 2x text.
  - "100 km away" under "From Doha" read as distance from Doha. It is
    from the user's Home area (Al Shamal on Sami's phone, 100 km is
    right). Now: card "About 100 km from your area", details "About 100
    km from your area (Al Shamal)", new icon. Tests en + ar, card at 2x.
  - Reviews: code-review-specialist APPROVE (3 minor: 2 fixed, card
    test at phone width open as low); mobile-product-designer APPROVE
    round 2 (accepted low: the line stays under "From").
  - Check run: format 0 changed, analyze no issues, `flutter test`
    338 passed (01:27). Backend not changed.
- Owner note: the first status change after the emulators start is
  slower (function cold start). Expected on the emulator.

Steps (one at a time when asked):
1. Pull branch `claude/project-thread-2eqval`, run `flutter pub get`.
2. Start the emulators, then `npm --prefix functions run seed`.
3. `.\tool\run_on_phone.ps1`. Account A: sign up, add a phone, publish a
   trip. Sign out.
4. Account B: sign up, add a phone, open A's trip, Ask, fill the form, send.
5. Sign out, sign in as A: Orders > For my trips: open it, offer another fee.
6. Sign in as B: accept. Both see "Fee agreed".
7. Optional: decline / cancel, and the same in Arabic.

## Company review (Phase 5)
| Reviewer | First verdict | Final verdict |
|---|---|---|
| mobile-security-specialist | APPROVE (6 low) | APPROVE round 2 (all fixed; R-0020 added) |
| code-review-specialist | CHANGES REQUESTED (2 medium, 10 low) | APPROVE round 2 (minors fixed or listed above) |
| flutter-architect | CHANGES REQUESTED (2 medium, 4 low) | APPROVE round 2 (3 lows fixed after) |
| mobile-product-designer | CHANGES REQUESTED (6 medium, 8 low) | APPROVE round 3 |
| mobile-qa-automation-engineer | CHANGES REQUESTED (11 medium, 7 low) | APPROVE round 2 (with this section) |
Doers: firebase-backend-engineer, senior-flutter-developer,
flutter-ui-developer. Plan reviewers: flutter-architect,
mobile-security-specialist (plan v2). Found by tests while building: the
form changed provider state in initState (fixed), offers-left count (fixed).

## Last check run (20 Dec 2026, cloud machine, Phase 5 after review round 2)
```
$ dart format --output=none --set-exit-if-changed lib test
Formatted 162 files (0 changed)
$ flutter analyze
No issues found!
$ flutter test
01:17 +332: All tests passed!
$ npm --prefix functions run lint      (tsc + eslint: no errors)
$ npm --prefix functions run build     (no errors)
$ firebase emulators:exec --project demo-bilmarra --only auth,firestore,storage "npm --prefix functions test"
 Test Files  7 passed (7)
      Tests  344 passed (344)
$ npm --prefix functions run test:e2e
 Test Files  4 passed (4)
      Tests  14 passed (14)
```
Not run here: Android or iOS builds, `flutter test integration_test`.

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

## Done (Phase 4)
- Backend (callables, 2nd gen): `publishTrip`, `updateTrip`, `cancelTrip`,
  `completeTrip`. Each checks sign-in, an active profile, the D1 limits, a
  strict key list, listed places only, no contact details or links in
  notes, international off (BLM-T-0042). Publish also needs a phone and
  counts open trips inside a transaction. Rate limits per day: 10 / 30 /
  20 / 20. Every status move is in a transaction and written to
  `audit_log` (no personal data).
- Scheduled job `tripLifecycle` (every 15 min, Asia/Qatar): published ->
  active at departure, open -> expired after return; removes stale guest
  copies. Locally: `npm --prefix functions run tick`.
- Guest copy `trips_public` (D3, closes BLM-R-0011): written only by
  `onTripWritten` inside a transaction; times rounded to the hour, no
  notes. Guests can no longer read `trips`.
- `onUserProfileWritten` refreshes the traveler summary on open trips and
  cancels open trips on suspension (closes BLM-R-0010). Account deletion
  removes the user's trips, guest copies and other users' follows of them
  (BLM-T-0041).
- App: the trip wizard publishes through the backend and opens the new
  trip; phone gate; unfinished trip saved on the phone per user (D4),
  resume or start again; edit a published trip (opens on review); My trips
  on the Post tab (open count "x of 5", open and past); Edit / Mark as done
  / Cancel with confirmations on the trip page.
- Map: overlapping pins join a group; tap zooms in (BLM-T-0046).
- Signed out with a message when the account no longer exists, for example
  after an emulator restart (BLM-T-0045).
- Sample data banner on Favorites and the traveler profile (BLM-T-0040).
- AuthFailure renamed AppFailure; SessionStatus in its own file
  (BLM-T-0031).
- Android backup leaves out device preferences (trip draft, searches).
- About 60 new Arabic and English strings. Design: ADR 0007.

## Phase 4 exit check (SPEC 29) and what was not tested
| Exit check | Where it is tested |
|---|---|
| Wizard publishes a trip | widget: trip_wizard_test "a trip can be published through all 10 steps"; phase4_review_test "a trip can be published in Arabic at large text"; e2e trips.e2e "publish, guest copy, My trips ..." |
| Status rules | backend trips.test "cancelTrip and completeTrip (state table)", "updateTrip", "review round 1 additions" (races, suspension); rules tests |
| Scheduled expiry | backend trips.test "scheduled trip job" (pure moves, idempotent, pages, race with cancel, stale guest copies) |
Not tested here (manual or later):
- The real app against the emulators on a device (owner check below).
  `integration_test/` still covers only the sign-in flow.
- Android build with the new backup rules (no Android SDK in the cloud);
  before release run `adb shell bmgr backupnow` and check prefs are left
  out (store-readiness item).
- Cloud Scheduler on a real project (needs Blaze, owner decision).
- App Check on the new callables (off on emulators).
- `npm --prefix functions run tick` by hand (the code it runs is tested).
- Full Arabic edit flow at 2x text (Arabic My trips + owner actions at 2x
  and Arabic publish at 2x are tested). Open finding for the owner.
- iOS (no Mac). On iOS, preferences go into iCloud/device backups
  (BLM-R-0016).
- Places repository: "empty and from cache" (no connection) becomes an
  error. The screen side is tested; the Firestore check itself needs an
  emulator integration test (BLM-T-0057).
- Owner check found (20 Dec 2026): with the phone unplugged the wizard
  said "no places" instead of a connection error. Fixed: an error with
  "Try again"; Trips search retry also reloads the places. Code review
  APPROVE.

## Owner check, Phase 4 (20 Dec 2026): PASSED after 1 fix
- Sami's Android phone (USB, emulators on his PC). Checked with
  screenshots: publish a trip (Trip published, trip page with Edit and
  Cancel); edit fee 15 -> 20 and time/start area (Trip updated); cancel a
  trip (Cancelled in Past trips); My trips "Open trips: 1 of 5"; after
  departure Edit hides and Mark as done shows; `npm run tick` moved the
  trip to Ended, "Open trips: 0 of 5".
- Fix found: with the phone unplugged the wizard said "no places"
  (commit 8b2bd1f). Also seen: the emulators had restarted and lost the
  seed; re-seeding fixed it (normal emulator behaviour).
- Not checked on the device: guest view with rounded times, Arabic
  publish, map pin groups, open-trip limit 6th trip (all covered by
  automatic tests), iOS.

### Owner check steps (kept for later phases)
Steps (one at a time when asked):
1. Pull branch `claude/project-thread-8t34wl`, run `flutter pub get`.
2. Start the emulators, then `npm --prefix functions run seed`.
3. `flutter run` (or `.\tool\run_on_phone.ps1`). Sign up, add a phone.
4. Post tab > I'm Going: publish a trip; it opens. Edit it; cancel one;
   publish 5 and see the 6th refused.
5. Sign out: the trip shows to the guest with rounded times.
6. `npm --prefix functions run tick` after a departure time: the trip
   becomes active; after the return time: expired.
7. Repeat a publish in Arabic.

## Company review (Phase 4)
| Reviewer | First verdict | Final verdict |
|---|---|---|
| code-review-specialist | CHANGES REQUESTED (3 major, 7 minor) | APPROVE (round 2; 5 minors fixed after) |
| mobile-security-specialist | CHANGES REQUESTED (1 medium, 3 low, 2 info) | APPROVE (guest copy transaction; risks BLM-R-0014/15/16 for the owner) |
| flutter-architect | CHANGES REQUESTED (2 medium, 8 minor) | APPROVE (3 low: sample repo move in Phase 5, safety-net comment added, R-0014 owner acceptance) |
| mobile-product-designer | CHANGES REQUESTED (1 high, 4 medium, 7 low) | APPROVE (all 12 fixed) |
| mobile-qa-automation-engineer | CHANGES REQUESTED (8 major, 4 minor) | APPROVE with conditions: this section (done), double-send test fixed (done), Arabic edit at 2x listed for the owner |
Doers: firebase-backend-engineer, senior-flutter-developer,
flutter-ui-developer. Plan reviewers: flutter-architect,
mobile-security-specialist (plan v2).

## Done (Phase 3)
- Home: area chooser, search field, category strip, sections For you,
  Near you, Today, Popular places, Recently posted (three small queries);
  the "I'm Going" button shrinks while scrolling (BLM-T-0016).
- Search screen: place suggestions (Arabic normalised), recent searches
  (device only, cleared on sign-out), categories.
- Results: list and simple map view, filter sheet (category, area, day,
  time of day, rating, verified, fee range, accepting only), 5 sorts,
  infinite scroll and "Load more", pull-to-refresh, notes when a list is
  capped. Design: ADR 0006.
- Trip details: traveler, times (guests: rounded), capacity, delivery,
  fee (information only), availability, privacy and safety notes, Ask
  button (guests sign in first; signed in: "coming in the next update"),
  report trip.
- Traveler public profile (signed-in users), favorites (follow travelers,
  save places, max 100) through the `setFavorite` callable; reports through
  `reportContent` (one per user per trip, rate limited).
- Backend: rules for trips (guest read of published/active, lists <= 20),
  places, favorites (owner read), reports and favorite_counts (no client
  access); 6 trip indexes; seed script (`npm --prefix functions run seed`,
  demo projects only); account deletion also removes favorites.
- About 120 new Arabic and English strings; Arabic wording gender-neutral.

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
- Phase 3: 18 places, 10 travelers and 40 trips are SAMPLE data seeded in
  the emulator (isSample: true, "Sample data" banner on Home, results,
  map, details, traveler trips, Favorites and the traveler profile).
- Phase 4: publishing is real (callables on the emulator). The trip job
  runs only with `npm --prefix functions run tick` on the emulator (no
  Cloud Scheduler until a real project). `SampleTripRepository` and
  `SampleMyTripsRepository` are test-only mocks, now in test/helpers
  (Phase 5, BLM-T-0054). The map is a simple outline of Qatar, not Google Maps (D2).
- Phase 5: requests are real (callables on the emulator). Requests on
  sample trips show the "Sample data" banner and tag. Chat after an
  agreement says "coming soon" (Phase 6).
- Phase 2 runs on the Firebase emulators only. The "Test server" banner shows
  on every sign-in screen. No real SMS, Google or Apple sign-in yet: test
  accounts are used (the SMS code is in the Emulator UI).
- Policy texts (terms, privacy, guidelines) are drafts, version
  2026-12-15-draft. Legal review needed before release.
- Sample trips, travelers, places and areas: seeded by `functions/scripts` (test copy in `test/helpers/sample_data.dart`).
- Google Places search: not connected (sample place list).
- Phase 8 push: a labelled test sender writes the exact messages to
  `push_log` and sends nothing. In the app `NoPushClient` is used and
  Settings says phone notifications are not connected.

## Not in Phase 1
Firebase, sign-in, Cloud Functions, maps, flavors (dev/staging/prod).

## Last check run (19 Dec 2026, cloud machine, Phase 4 after review round 2)
```
$ dart format --output=none --set-exit-if-changed lib test
Formatted 148 files (0 changed)
$ flutter analyze
No issues found!
$ flutter test
00:52 +262: All tests passed!   (20 Dec, after the offline places fix)
$ npm --prefix functions run lint      (tsc + eslint: no errors)
$ npm --prefix functions run build     (no errors)
$ firebase emulators:exec --project demo-bilmarra --only auth,firestore,storage "npm --prefix functions test"
 Test Files  6 passed (6)
      Tests  207 passed (207)
$ npm --prefix functions run test:e2e  (client SDK against all emulators)
 Test Files  3 passed (3)
      Tests  11 passed (11)
```
Not run here: Android or iOS builds, `flutter test integration_test`.

## Last check run (15 Dec 2026, cloud machine, Phase 3 after review fixes)
```
$ dart format --output=none --set-exit-if-changed lib test integration_test
Formatted 136 files (0 changed)
$ flutter analyze
No issues found!
$ flutter test
00:43 +209: All tests passed!
$ npm --prefix functions run lint      (tsc + eslint: no errors)
$ npm --prefix functions run build     (no errors)
$ firebase emulators:exec --project demo-bilmarra --only auth,firestore,storage "npm --prefix functions test"
 Test Files  5 passed (5)
      Tests  90 passed (90)
$ npm --prefix functions run test:e2e  (client SDK against all emulators)
 Test Files  2 passed (2)
      Tests  7 passed (7)
$ firebase emulators:exec ... "npm --prefix functions run seed"
Seeded app_settings/public, 18 places, 10 sample travelers and 40 sample trips in demo-bilmarra (emulator)
```
Not run here: `flutter test integration_test` and any Android or iOS build
(no Android SDK in the cloud, no Mac). The emulator never checks composite
indexes: `functions/test/indexes.test.ts` checks the list instead; a real
project needs a check after the first deploy.

## Owner emulator check, Phase 3 (15-16 Dec 2026): PASSED after 1 fix
- Sami's Windows PC, Android emulator (Pixel 10 Pro XL), seeded emulators.
- Passed (owner screenshots): Home sections and banner; search "mall" and
  "villaggio" to results; map pins and trip panel; trip details as a guest
  (rounded times, area only, fee information only, full trip button off);
  sign-up from a trip returns to the trip (after the fix); exact times when
  signed in; follow a traveler, Favorites list, traveler profile; report a
  trip, second report refused; Arabic RTL results; larger text on Home.
  Distances matched the chosen area (Al Shamal).
- Not checked on the device: typing Arabic in the emulator (PC keyboard;
  covered by tests), paging past 20 trips by hand, the largest font size
  on the trip page (covered by 2x widget tests), iOS (no Mac).
- Found for later: after the emulators restart, the phone keeps the old
  signed-in user (INVALID_REFRESH_TOKEN) until sign-out (BLM-T-0045); map
  pins near Doha overlap (BLM-T-0046).
- Bug found and fixed: a guest who tapped Follow and signed up landed on
  the Trips map, not the trip. Cause: sign-in was opened with
  `context.push`, so the sign-in guard saw the old location and lost
  `from`. Now opened with `go` (`AppRoutes.signInFrom`); leaving sign-in as
  a guest returns to the trip (`guestReturnPath`). Tests added (failed
  before the fix). Code review: APPROVE. Known side effect: after sign-in
  the screen under the trip is the plain Trips list (filters reset).
- Steps:
1. Pull branch `claude/project-thread-ol6jm7`, run `flutter pub get`.
2. Start the emulators, then seed: `npm --prefix functions run seed`.
3. `flutter run`. Check, in English and then Arabic:
   - Home sections show sample trips; choose another area; pull to refresh.
   - Search "mall" and "فيلاجيو"; open a result; recent searches show.
   - Trips tab: filters, each sort, scroll past 20 trips (more load),
     list/map switch, tap a map pin.
   - Trip details as a guest (times "about ..."), then signed in (exact).
   - Save a place, follow a traveler, see them in Profile > Favorites.
   - Report a trip once; a second report says "already reported".
   - Large text (phone settings) on Home and details.

## Company review (Phase 3)
| Reviewer | First verdict | Final verdict |
|---|---|---|
| code-review-specialist | CHANGES REQUESTED (3 major, 11 minor) | APPROVE (round 3; all fixed, one test-depth item on BLM-T-0043) |
| flutter-architect | CHANGES REQUESTED (3 major, 6 minor) | APPROVE (plan text note added) |
| mobile-security-specialist | APPROVE (5 low/info) | APPROVE (race fixed in a transaction; home area cleared on sign-out) |
| mobile-product-designer | CHANGES REQUESTED (3 major, 8 minor) | APPROVE (sample banner on Favorites deferred: BLM-T-0040, owner to accept) |
| mobile-qa-automation-engineer | CHANGES REQUESTED (4 major, 7 minor) | APPROVE with condition: this PROGRESS section and the owner checklist |
Doers: senior-flutter-developer, flutter-ui-developer, firebase-backend-engineer.
Plan reviewers: flutter-architect, mobile-security-specialist (plan v3).

## Last check run (Phase 2, 15 Dec 2026, cloud machine, after review fixes)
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
- Real push (BLM-T-0090): a real Firebase project; for iPhone also an Apple
  Developer account, an APNs key, the push entitlement and a Mac.
- Turn on email-enumeration protection in Firebase Auth.
- Storage rules: first deploy grants the Storage-to-Firestore permission.
- Arabic text for the iOS photo and camera permission messages (InfoPlist.strings).

## Open questions for the owner
- Phase 6 open items: report photo evidence is not kept after account
  deletion (BLM-R-0021, Phase 9); other people's messages and shared
  numbers sit in the phone's Firestore cache (BLM-R-0022); profile photos
  uploaded before Phase 6 were not re-encoded (emulator only today,
  BLM-T-0072 before launch).
- Phase 5 open item: the product link block list can be bypassed
  (BLM-R-0019, the app only shows the host and copies it). Item photos are
  now re-encoded on the server (BLM-R-0020 closed).
- Phase 4 open findings to accept or fix later: guests see the traveler's
  name and photo on trip cards (BLM-R-0014); any signed-in user sees exact
  trip times and notes (BLM-R-0015); on iOS, phone preferences go into
  iCloud backup (BLM-R-0016); full Arabic edit flow at large text not
  covered by an automatic test.
- Wording: Arabic "مسافر" for the traveler mode. The designer proposes
  "موصّل" (the person who delivers). Keep or change?
- Final app ID before the first store upload (temporary: com.bilmarra.app).
- Firebase region and Blaze plan (only when you want real users; the
  scheduled trip job also needs Blaze).
