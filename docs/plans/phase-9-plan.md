# Phase 9 plan: admin dashboard

- Status: v2, after the company plan review (section 17). APPROVED
  by the owner on 29 Dec 2026 (BLM-D-0019).
- Date: 29 Dec 2026
- Board: BLM-T-0094 (plan). Carry-over: BLM-R-0021 (photo evidence),
  BLM-R-0024 (orders on hold have no screen),
  BLM-R-0030 (everyone can read a suspension), BLM-R-0009 and BLM-R-0019
  (moderation of text and links), BLM-R-0028 (review trading).
  Base: branch `claude/project-thread-f0sm5z` (Phase 8, commit d616a85).
- Spec sections (SPEC 29): 24 (dashboard), 21 (moderation), 22-K (help
  center), 6 (Level 2, mock provider only), 4 (role 3).
- Exit check (Fact, SPEC 29): admin claim required; every admin change
  logged; a normal user is blocked (test).
- Doers: product-manager + business-analyst (plan), firebase-backend-engineer
  (functions, rules), senior-flutter-developer (data, controllers),
  flutter-ui-developer (screens). Checkers: flutter-architect,
  mobile-security-specialist, code-review-specialist,
  mobile-product-designer, mobile-qa-automation-engineer.

Labels: **Fact** = checked in the spec, repo or official docs.
**Assumption** = to be checked in the build. **Proposal** = needs the
owner's OK.

## 1. Cost and safety

- Fact: emulators only (`demo-bilmarra`). No real project, no cost, no
  deploy, no hosting, no external account, no new app package planned.
- Fact: no payment feature. Fees stay information only.
- Fact: no admin action deletes a user, a chat or an order.

## 2. What the owner will be able to do

Example: a Customer reports a chat because the Traveler was rude.

1. Sami opens the dashboard in Chrome on the PC and signs in.
2. "Reports" shows 1 waiting. He opens it and reads the reason and the last
   messages.
3. He taps "Suspend", chooses a reason and writes a note.
4. The Traveler's open trips and requests close by themselves. The Traveler
   sees "Your account is suspended", and can write to support.
5. "Activity log" shows who did what, and when.

## 3. The dashboard app

- Flutter Web, same repo and stack: a second start file
  `lib/main_admin.dart`, code in `lib/features/admin/` (SPEC 3, ADR 0004),
  new folder `web/`.
- Its own start-up (Auth and Functions only) and its own router. It never
  imports `app.dart` or `app_router.dart`. The rest of the app never imports
  `lib/features/admin/` (a test checks it), so no admin screen is inside the
  store builds.
- Admin texts are in a second set of language files, so the phone app does
  not carry them. Assumption: gen-l10n can run twice with two settings files.
- Debug run only. Before any hosting (Phase 11, owner OK): a web App Check
  provider, a content security policy, no framing, two-step sign-in.
- Arabic and English, light and dark, made for a PC screen and usable on a
  tablet. Loading, empty and error state on every page; a loader on every
  action.
- Runs on the PC with `tool\run_admin.ps1` (Chrome, emulators).
- Pages: Overview, Reports, Problems, Users, Trips, Requests and orders,
  Support, Identity checks, Settings, Activity log.

## 4. Who is an admin

- Fact (official docs): custom claims are set only by the Admin SDK on a
  server, and reach the app only with a new ID token.
- `functions/scripts/make_admin.mjs` (owner-run) gives or removes the claim
  `admin: true`, ends the account's sessions and writes a log entry. It
  refuses any project that is not `demo-*`. There is no button and no
  callable for it.
- One guard `requireAdmin` for every admin callable. It checks: the claim in
  the token; then the live Auth record (claim, not disabled, session not
  revoked), so a removed admin is stopped at once; signed in less than 12
  hours ago; verified email. Each callable has a rate limit, and App Check
  outside the emulators.
- `resolveDispute` and `moderateReview` move to this guard.
- The admin account is a separate email account without a profile, and
  `createProfile` refuses it. `make_admin` also records Sami's own app
  accounts (`admin_accounts/{uid}`, server only): decisions and looks at
  private data are refused when one of them is a party. Test accounts for the
  owner check are not recorded.
- The dashboard keeps the session only while the browser tab is open.
- Two-step sign-in: Fact, app codes (TOTP) need the "Identity Platform"
  upgrade of a real project. Not possible now. New risk BLM-R-0032: must be
  on before real users.

## 5. How data reaches the dashboard

- Reads and writes both go through callables. firestore.rules and
  storage.rules stay closed for admins too: reports, evidence, logs. Reason:
  one guard, live check, and every look at private data can be logged.
- Lists: 25 per page, cursor, newest or oldest first as each queue needs.
- Every Firestore change and its `admin_audit_logs` entry (adminUid, action,
  target, before, after, reason, note, at) are in one transaction, through
  one helper. A repeat that changes nothing writes no entry. Entries hold
  ids, states and field names, never a bio, a message or a contact, and
  the note field warns not to type them.
- Looking at private data: the entry is saved first; if that fails, nothing
  is returned. This covers chat evidence, photos, problem statements,
  support text, typed addresses, email and phone, and a search by email or
  phone (the entry says "searched by phone", never the number).
- Email and phone are hidden until "Show" is tapped (30 a day).
- Each list and page returns a fixed set of fields. Lists never hold contact
  details, message text or addresses. Delivery codes, shared numbers and
  phone ids are never returned.
- `adminGetPhoto` takes {kind, document id, index}, never a path. The server
  reads the path from that document and checks it. Upload slots are always
  refused. No public or signed link is made.
- An admin can never act on their own content (see section 4), nor
  suspend an admin.

| Callable | What it does |
|---|---|
| `adminOverview` | Numbers for a date range |
| `adminList` / `adminGet` | One list or one item: reports, problems, users, trips, requests, support, identity checks, log |
| `adminGetPhoto` | One evidence, item or profile photo |
| `adminRevealContact` | Email and phone of one person |
| `decideReport` | {reportId, decision: resolved / dismissed, note} |
| `resolveDispute` (exists) | + required note |
| `moderateReview` (exists) | + required reason |
| `setSuspension` | {uid, suspended, reason, note} |
| `clearProfileContent` | Removes a bad photo or bio. The photo path is cleared and logged first, then the file is deleted |
| `adminCancelTrip`, `adminCancelRequest` | Section 7 |
| `decideIdentityCheck` | Section 9 |
| `answerSupport`, `closeSupport` | Section 10 |
| `updateBlockedWords`, `updateSettings` | Section 8, 11 |

## 6. Reports, problems and people

- Reports: status open, resolved, dismissed. Oldest first. The page shows
  the copy made at report time, the target today, and how many different
  people reported the same person, with the age of their accounts. A number
  never starts an action by itself.
- New report target `user` ("Report this person" on a profile): Fact, SPEC
  21 asks for "Report user"; today only trips, chats and reviews can be
  reported. Not yourself; a missing person gives "not found".
- From now on a trip report keeps the traveler's id and the trip's text. A
  script adds the id to older trip reports.
- Photo evidence (closes BLM-R-0021): when a chat is reported or an order
  goes on hold, a trigger with retry copies the photos of the last 30
  messages to `evidence/...` (server only, fixed names). Account deletion
  first copies photos named in open reports, open problems and saved
  evidence; if a copy fails, the deletion stops with an error before the
  chat data and the sign-in are removed, so the person can repeat it. How long evidence is kept is decided in Phase 10, as planned.
- Problems: every order with an open record, oldest first, also when a
  deleted account already ended the order. Both sides' words, the last chat
  messages, the order history, the agreed fee. Two buttons: "Completed" or
  "Cancelled". When the order had already ended: one button, "Close the
  problem". Both people get the existing "problem update" notification.
- User page: profile, level, badge, numbers (trips, orders, cancelled,
  problems opened by and against, reports against, times blocked by others,
  orders with the same person), sanctions so far. Facts only, no score, and
  nothing happens automatically (SPEC 6 and 21).
- User search: exact email, phone or id; or the start of the name.

Suspension:
- `isSuspended` moves from the profile, which everyone can read, to
  `account_status/{uid}` (server only). This closes BLM-R-0030. All
  functions and both rules files read it there. For other people a suspended
  profile and a missing profile are both denied, lists of `users` are
  refused, the profile photo follows the same check, and `setFavorite` and
  person reports answer "not found" for both. Tests compare the answers.
- A missing `account_status` means active. A script moves old values. A new
  trigger with retry, `onAccountStatusWritten`, starts the clean-up and the
  badge check.
- Fact: the backend can already cancel open trips and requests and put
  orders after purchase on hold. Nothing started it until now.
- Today this clean-up can stop half way after an error. New: it reads the
  status again in every step, can run twice, and the 15-minute job finishes
  it. The user page shows "clean-up finished" or "still running".
  `createRequest` refuses a trip of a suspended traveler.
- The suspended person can read, write to support, delete the account, stop
  sharing the phone number, block, and add their side to an open problem
  (new). Everything else is refused. The app shows a banner with the reason
  group. The note is only for admins.
- Lifting a suspension does not bring back closed trips or requests.
- The other people see only the neutral "closed", also for the trip.

## 7. Trips, requests and orders

- Lists with filters: status, date, traveler or customer.
- `adminCancelTrip`: for a trip that breaks the rules. Refused if items were
  already bought (then: suspend, or handle each problem). The traveler gets
  "Your trip was removed".
- `adminCancelRequest`: an open request, or an order before purchase. New
  move M22 in docs/order-state-machine.md, in `order_moves.ts` and in the
  table test (decision D3). After purchase nothing is cancelled by hand:
  only through a problem on hold.
- The other person sees only "closed", by the system: M22 is checked as
  `admin`, but the event shows `system`, the reason is `closed`, and both
  people get the usual "request closed" notification. The real cause and the
  admin's id are only in the two logs. A trip stores who cancelled it on the
  server side, so customers are not told that the traveler did it. A test
  reads every field that the other person can see.

## 8. Prohibited items (SPEC 4 and 21)

- Fact: today only the customer's tick box "this item is allowed" protects.
- `moderation/words` (server only): Arabic and English words, each with
  "refuse" or "check".
- "Refuse": `createRequest`, `publishTrip` and `updateTrip` answer "This is
  not allowed on Bilmarra". "Check": it goes through, and a system report
  (`system_{type}_{id}`, no reporter, new target `request`) is made in the
  same transaction.
- Checked text: item name, description, brand, instructions; trip notes.
- Whole words only, after removing Arabic marks, letter forms, "ال" and "و",
  and capital letters. A word list can be bypassed and can hit a harmless
  item; the admin can edit it at any time.
- The company drafts the first list from SPEC 21 (drugs, weapons, alcohol,
  tobacco, vapes, prescription medicine, counterfeit). It is not legal
  advice; the owner checks it.

## 9. Identity check, Level 2 (mock only)

- `IdentityProvider` interface with one version: `MockIdentityProvider`,
  labelled "Test version", works only on the emulators. No real provider is
  chosen (owner decision later).
- App: "Confirm your identity" after Level 1. It asks for no document and no
  photo. The callable `requestIdentityCheck` makes
  `traveler_verifications/{uid}` with status pending.
- Dashboard: approve or reject with a reason. Approve sets
  `verificationLevel` 2 and the person is notified. Taking it back works out level 0 or 1 again.
- In a build without the emulators the button is not shown, and both
  `requestIdentityCheck` and `decideIdentityCheck` refuse (tested).

## 10. Help center (SPEC 22-K)

- App: Profile > Help. About 12 questions and answers, Arabic and English,
  open also to guests. The texts are in the app, so they work offline.
- "Write to us": topic, text 10-1000, an order if it is about one. Signed-in
  people only, also suspended ones.
- `support_requests/{id}` and `messages`: read by the person only. Up to 3
  open, 5 new a day, 20 messages each. The answer comes in the app with a
  notification without the text, from "Bilmarra support", never with the
  admin's id. An order id must be the person's own.
- People who cannot sign in cannot write here. A support email address is
  needed before launch (owner, Phase 11).

## 11. Overview and settings

| Number | Meaning |
|---|---|
| Total registered users | Finished profiles today |
| Active travelers | Different people who published a trip in the last 30 days |
| Published trips | Trips open now, and new ones in the range |
| Completed orders | In the range |
| Open problems, reports, support | Waiting now, with the age of the oldest |
| New users | Per day and per week |
| Joined by invite | How many new users used a code |

- All numbers are counted live, for the last 7, 30 or 90 days (Qatar time).
  Fact: a count of up to 1000 entries costs one read. A later account
  deletion can make an old number a little smaller; looked at in Phase 10.
- Sample data is left out. Fact: real profiles and orders have no `isSample`
  field, so profiles are "all minus sample", and orders get the field from
  their trip.
- Settings: invite codes on or off; the blocked words. International trips
  and restricted categories are shown as "off, needs legal review" and the
  backend refuses to switch them on. Policy versions are shown only.

## 12. Data model and rules

| Collection | Read by the app | Client write |
|---|---|---|
| `support_requests/{id}`, `/messages` | the person; lists at most 20 / 30 | none |
| `traveler_verifications/{uid}`: status, reason group, times | the person | none |
| `/private` under both: admin id, notes, provider reference | nobody | none |
| `account_status/{uid}`, `sanctions/{id}`, `admin_accounts`, `moderation/words` | nobody | none |
| `users/{uid}` | signed-in, not when suspended; the owner always | as today |
| `user_private` | + `suspension{reason group, at}` for the banner | not that field |
| `reports`, `disputes/private`, `audit_log`, `admin_audit_logs` | unchanged: nobody | none |

- Correction to the draft data model: admins read `admin_audit_logs`
  and `disputes` through functions, not by rules; the app never writes
  `traveler_verifications`.
- Indexes: reports (status, createdAt), (reportedUid, createdAt); disputes
  (status, createdAt); orders (status, closedAt), (status, createdAt);
  trip_requests (status, createdAt), (customerId, status, createdAt),
  (travelerId, status, createdAt); support_requests (status, updatedAt),
  (uid, updatedAt); traveler_verifications (status, createdAt);
  admin_audit_logs (adminUid, at), (target, at). The count queries that
  leave out sample data get theirs in the build.
- Account deletion: support requests and the identity check are deleted.
  `account_status` is deleted last, after the sign-in account, and
  `createProfile` refuses a suspended id, so a deletion that failed half way
  is no way back in. The job skips people without a profile.
  Sanctions keep the id, reason group and dates, without the note; how long
  is decided in Phase 10. Reports about the person and evidence stay (as
  today).
- ADR 0013 (admin access and audit) and 0014 (moderation).

## 13. Tests

- Every admin callable, made from one list: guest, normal user, old token,
  removed admin, sign-in too old, unverified email: refused, nothing
  written. Admin: works, exactly one log entry. A new callable that is not
  in the list fails the test.
- Rules: an admin token reads nothing more than a normal user.
- Suspension with open trip, open request, and an order at every status; an
  error half way, then the job; lifting during the clean-up; an exact list
  of what a suspended person can do.
- Report or hold, then delete the account at once: photos are kept.
- Photo callable: a path, an upload slot, someone else's file: refused.
- Private reads: when the log cannot be written, nothing comes back.
- Word list: Arabic forms, English capitals, harmless words that contain a
  blocked word.
- Overview numbers on a day border in Qatar time; sample data left out.
- e2e: report, suspend, log; problem on hold, resolve; support question and
  answer; identity check.
- Dashboard: unit and widget tests in English and Arabic, wide and narrow.
  In the cloud also a real run in Chromium against the emulators, with
  pictures. Assumption: the Firebase web files, normally loaded from
  gstatic.com (blocked here), can be served from the npm package in the test.
- Owner check: dashboard in Chrome on the PC, app on the phone; also
  BLM-T-0093 and dark mode.

## 14. Decisions for the owner

- **D1 Where the dashboard lives (Proposal).** A website made with Flutter,
  run on Sami's PC for now. Putting it online waits for his OK (SPEC 24).
- **D2 Who is admin (Proposal).** One role, "admin", only Sami at the start.
  Given only by a script on the PC, never by a button.
- **D3 What an admin can stop (Proposal).** A trip, an open request, or an
  order before the item is bought. After purchase: only an order on hold can
  be ended, as Completed or Cancelled.
- **D4 Suspended people (Proposal).** They see that they are suspended and
  the reason group. They can still write to support, add their side to a
  problem, and delete the account. Other people are not told.
- **D5 Blocked words (Proposal).** Clear words are refused at once; unclear
  ones go through and are shown to the admin.

## 15. Risks

- New BLM-R-0032: admin sign-in has no second step until a real project
  exists. Must be on before real users.
- New BLM-R-0033: a suspended person can delete the account and join again
  with a new account. The old sanction stays, but is not linked.
  Decide in Phase 10 with the retention rules (legal question).
- New BLM-R-0034: one admin only; if Sami is away, orders on hold wait. A
  problem on an order of Sami's own account needs a second admin.

## 16. Not in this phase

Hosting; a real identity provider; moderator role; bans by phone number;
editing FAQ texts in the dashboard; email to users; evidence retention
time (10); exports.

## 17. Company plan review

| Reviewer | Verdict v1 | Applied in v2 |
|---|---|---|
| flutter-architect | CHANGES REQUESTED (4 high, 7 medium, 1 low) | Suspension finishes by job; photo copy outside transactions; sample data; private sub-documents; web start-up; folder; suspended person's rights; log wording; admin cancel; word flow; indexes; nightly numbers job removed |
| mobile-security-specialist | CHANGES REQUESTED (4 high, 7 medium, 1 low) | Suspension hidden from others; Sami's own accounts; photo input; private reads logged first; neutral cancel; sanctions kept; stronger guard; mock guarded on the server; input limits; log content |

Round 2: flutter-architect APPROVE, on condition that 4 small text additions
go in. mobile-security-specialist: 3 medium points left, "if that text is
added as written, I have no other objection". All were added (hidden
suspension, deletion that stops safely, `account_status` rules, M22 texts);
the orchestrator checked that the text is in.
