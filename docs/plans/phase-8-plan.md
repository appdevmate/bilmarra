# Phase 8 plan: reviews and notifications

- Status: v2, after the company plan review (section 14). Approved by the
  owner on 28 Dec 2026 (BLM-D-0018).
  Built 28 Dec 2026; see docs/PROGRESS.md.
- Date: 28 Dec 2026
- Board: BLM-T-0084 (plan). Carry-over: BLM-T-0081 (Phase 7 leftovers),
  BLM-R-0025 (no push), BLM-R-0026 (fake orders between friends).
  Base: branch `claude/project-thread-w0ker9` (Phase 7, commit 7a49be5).
- Spec sections (SPEC 29): 17 (reviews), 18 (notifications), 22-C (trip
  alerts), 22-H (invites, no money rewards), 6 (Level 3 only).
- Exit check (Fact, SPEC 29): one review per completed order; ar/en
  notifications sent from the backend; trusted-traveler level computed on
  the backend.
- Doers: product-manager + business-analyst (plan), firebase-backend-engineer
  (functions, rules), mobile-integrations-specialist (push),
  senior-flutter-developer (data, controllers), flutter-ui-developer
  (screens). Checkers: flutter-architect, mobile-security-specialist,
  code-review-specialist, mobile-product-designer,
  mobile-qa-automation-engineer.

Labels: **Fact** = checked in the spec, repo or official docs.
**Assumption** = to be checked in the build. **Proposal** = needs the
owner's OK.

## 1. Cost and safety

- Fact: emulators only (`demo-bilmarra`). No real project, no cost, no
  deploy, no external account.
- Fact: one new app package, `firebase_messaging` 17.2.0 (official, needs
  firebase_core ^5.1.0; the app has ^5.3.0).
- Fact: no payment feature, no reward and no promo code. An invite code
  gives nothing; it only counts who joined.

## 2. What the user will be able to do

Example: the Customer got 2 coffees from the Traveler. The order is
Completed.

1. Both get the notification "How did it go? Leave a review."
2. The Customer gives stars for communication, reliability, timeliness and
   overall, and can write a few words.
3. The Traveler reviews the Customer the same way.
4. When both have written, or after 7 days, both reviews appear.
5. The Traveler's profile shows the new average and the reviews.
6. After enough good deliveries to different customers the profile shows
   "Trusted traveler".

Also: the bell on Home opens a notification list with an unread number; a
tap opens the right page; Settings has notification switches; saved
destinations can send trip alerts; "Invite a friend" shows a code.

## 3. Reviews (backend)

| Callable | What it does |
|---|---|
| `submitReview` | {orderId, scores{communication, reliability, timeliness, overall}, text}. Caller is one of the two people, order status is `completed`, within 7 days of `closedAt`. Doc id `{orderId}_{role}`, made with `create`, so a second one is refused |
| `reportContent` (extended) | targetType `review`; not your own review |
| `moderateReview` | Admin claim; hide or show a review; writes `admin_audit_logs`. No screen until Phase 9 |

- Each score is a whole number 1-5. Text 0-500, contact details refused
  (same filter as chat). No edit after sending.
- Hidden until both have written or the 7 days are over. The other person
  is not told that a review is waiting. The 15-minute job publishes late
  ones. Publishing is one transaction and happens once.
- An order that ended as cancelled or expired has no review. An order that
  an admin closed as completed has.
- Two separate averages: as a traveler (`ratingAvg`, `ratingCount`, already
  on trip cards) and as a customer (`customerRatingAvg`,
  `customerRatingCount`, shown to the traveler on a request). They use the
  `overall` score.
- Repeat pairs (BLM-R-0026): every review is shown, but one person counts
  once in another person's average. The newest review replaces the older
  score. Kept in `rating_votes/{toUid}_{role}_{fromUid}`, server only, with
  whole-number sums in `traveler_stats/{uid}` (server only).
- Publish, hide, show and delete work the vote out again from that pair's
  newest published review, so hiding a new review brings the older one back.
- Only published reviews can be reported. Waiting, hidden and missing give
  the same `not-found`, so nobody learns that a review is waiting. The
  report keeps a copy of the text, the scores and the writer's id.
- A block changes nothing here: same form, same answers, same publishing.
- If the other person deleted their account, no review can be sent or
  published about them.

## 4. Trusted traveler (SPEC 6, Level 3)

- Stored as `users.isTrustedTraveler`, not as `verificationLevel` 3.
  Reason: a "3" would suggest that the identity check (Level 2) was done,
  and Level 2 does not exist before Phase 9. Sample travelers with level 3
  are changed too.
- Computed only by the backend: after an order completes, after a review is
  published or hidden, after a suspension, and by a separate daily job that
  pages over `traveler_stats`.
- Conditions: decision D2. `trust_pairs/{travelerId}_{customerId}` (server
  only, safe to write twice) makes each customer count once.
- Only customers and reviewers count who are Level 1 (email and phone
  verified), not suspended, and still have an account.
- An open problem reported by a person delays the badge but does not remove
  it. System holds and `account_deleted` records do not delay it.
- If a counted customer is suspended later, the badge can be lost. If a
  counted customer deletes their account, an existing badge stays.
- Badge given or removed is written to `audit_log`.

## 5. Notifications (backend)

One path for every event:

1. The transaction that changes something also creates
   `notifications/{fixed id}`, through one small file `notify.ts`. The id
   comes from the thing that happened: order version, offer id, problem id,
   meeting version, or deadline time. A repeat cannot create a second one.
2. A trigger on that document sends the push, in the person's
   `preferredLanguage`, to the person's phones. It claims the send in a
   transaction first, so a trigger that runs twice sends once.
3. New messages have no list entry, so a second trigger, on the message,
   sends their push the same way.
4. Just before sending, both triggers check again: the person is active, the
   phone is still theirs, the switch is on. For messages also: chat open and
   no block.

| Event (SPEC 18) | Who gets it | Group |
|---|---|---|
| New request | traveler | orders |
| Request accepted / rejected / closed | customer (closed: the other person) | orders |
| New counteroffer | the other person | orders |
| Trip starting (1 hour before) | the traveler, and customers with an order on it | orders |
| Your turn: the customer accepted your offer, please confirm (shows the real time limit) | traveler | orders |
| Meeting point suggested, changed or agreed | the other person | orders |
| Traveler confirmed, item purchased, traveler arriving (ready for handover) | customer | orders |
| Delivery completed (code correct) | customer | orders |
| The customer said "I got it" | traveler | orders |
| Order cancelled, expired, on hold, problem update | the other person, or both for system moves | orders |
| Time is running out (2 hours before a limit) | the person who acts next: open offer, quote_accepted, traveler_accepted, shopping, item_purchased, ready_for_handover. Not when the whole window is under 4 hours | orders |
| Leave a review, new review | both, the reviewed person | reviews |
| New message | the other person | messages |
| New trip to a saved destination | people who saved it and switched alerts on | tripAlerts |
| Your friend joined | the inviter | reviews |

- New messages send a push only, one per chat on the phone screen (a newer
  one replaces the older). They do not fill the list: the chat badge
  already shows them. Push never writes `chat_state` (BLM-R-0023).
- Neutral reasons stay neutral: a block and a normal close give the same
  notification, and no field holds the person who did it or the cause. The
  "stay + close" cases of docs/order-state-machine.md send nothing.
- `params` holds ids only. The app reads names and items from the request,
  so no name stays in another person's list after an account deletion.
  "Your friend joined" has empty `params` and a random id, so the inviter
  cannot find out who it was.
- Never in a push: phone number, address, meeting point, delivery code,
  message text, problem note or item name. Apple guideline 4.5.4 (Fact)
  forbids sensitive information in push.
- Trip alerts: at most 1 a day per destination and 5 a day per person; not
  between 22:00 and 08:00 (Qatar) as a push; not to the traveler; not
  between two people with a block; at most 500 people per trip, counted
  only among people with alerts on. The switch in Settings
  (`notificationPrefs.tripAlerts`) is the only one people see; the backend
  copies it to an `alerts` flag on their saved destinations. Sent
  only when a trip is created, not when it changes.
- No push to suspended or deleted people. No push when the document is
  older than 1 hour (a late trigger).
- The list keeps 30 days; the job deletes older ones.
- Reminders, "trip starting", review publishing and clean-up page with a
  cursor and catch errors per item, like the order job.

Phones (`push_devices/{hash of installation id}`, server only):
- Fact (official FCM docs, checked 28 Dec 2026): registration tokens are
  deprecated; new apps use the Firebase Installation ID (`register()`,
  `onRegistered`). firebase-admin 14.6.0 in the repo can send to one.
- `registerDevice` / `unregisterDevice`. One phone belongs to one account:
  signing in with another account moves it (written to `audit_log`, without
  the id). At most 10 phones per account. The id is never logged or
  returned; only the account that owns the phone can remove it.
- Sign-out removes the phone before Firebase sign-out, and also turns push
  off on the phone itself. If that fails (offline, session ended by the
  server), the phone part is tried again at the next start; the record on
  the server then goes away by `UNREGISTERED` or the 60-day clean-up.
- Deleted at sign-out, at account deletion, on the answer `UNREGISTERED`,
  and after 60 days without a refresh.
- This replaces the draft `user_private.fcmTokens[]`.

## 6. How push is tested without a real project

- Fact: the Emulator Suite has no Cloud Messaging emulator.
- `PushSender` has two versions: `FcmPushSender` (real) and
  `EmulatorPushSender`. The second writes the exact message to `push_log`,
  clearly labelled as a test. It runs only when `FUNCTIONS_EMULATOR` is set.
- Tested now: who gets a push, language, text, switches, limits, no private
  data, dead phones removed (with a fake sender).
- Works on the owner's phone now: the list, the unread number, and a small
  banner when something arrives while the app is open. These come from
  Firestore, not from FCM.
- **Not tested, and labelled so:** a real push on a locked phone, the
  Android and iPhone permission question, tapping a push. The app's push
  part stays off in emulator mode, and Settings says "Phone notifications
  are not connected yet (test version)."
- To test it later: a real Firebase dev project (owner approval). For
  iPhone also a paid Apple Developer account, an APNs key and a Mac.

## 7. Invite a friend (SPEC 22-H)

- `getInviteCode` gives each person one 8-character code. A new person can
  type it once, while making their profile (optional field). The code is
  random and secure; a wrong code never blocks the profile and never shows
  who the inviter is.
- `referrals/{newUid}` (server only) keeps who invited whom, for the Phase 9
  numbers. The inviter sees only "3 friends joined", never names.
- No reward, no money. The text says so. Own code refused; wrong codes
  limited to 5 an hour. Switch `referralEnabled` in `app_settings/public`.
- Copy button only: there is no store link yet.

## 8. Data model and rules

| Collection | Read | Client write |
|---|---|---|
| `reviews/{orderId}_{role}`: orderId, fromUid, toUid, role, fromSummary, scores, text, state (waiting/published/hidden), revealAt, createdAt, publishedAt | signed-in when published; the writer always; lists at most 20 | none |
| `rating_votes`, `trust_pairs`, `traveler_stats`, `alert_counts`, `push_devices`, `push_log`, `invite_codes`, `referrals` | nobody | none |
| `notifications/{id}`: uid, type, group, params (ids only), readAt, createdAt | owner; lists at most 30 | `readAt` only, from null to server time |
| `user_private` | unchanged | + `notificationPrefs` {orders, messages, reviews, tripAlerts}, exactly these 4 booleans |
| `users` | unchanged | + customerRatingAvg, customerRatingCount, isTrustedTraveler, all server only |

- `fromSummary` holds the name and photo at writing time. Refreshed like
  trip summaries.
- The new average, the customer average and the badge are added to the
  summaries on trips and requests.
- Indexes: reviews (toUid, role, state, publishedAt desc), reviews (toUid,
  role, fromUid, state, publishedAt desc), reviews (state, revealAt),
  notifications (uid, createdAt desc).
- New ADR 0011 (reviews and trust) and 0012 (notifications and push).
- ADR 0002 gets `firebase_messaging`; docs/order-state-machine.md gets
  "notification" as a side effect.

Account deletion (new collections):

| Data | What happens |
|---|---|
| Phones, invite code | Deleted first |
| Reviews about the person | Deleted |
| Waiting reviews they wrote | Deleted |
| Published reviews they wrote | Stars stay; text, name and photo removed; writer id replaced by a random id, the same one as the vote |
| `rating_votes` they gave | Stay under that random id (one per pair, never linked to the old account), so averages do not jump and a hidden review can still be taken out; no longer count for a new badge |
| `rating_votes` they got, `traveler_stats`, `alert_counts` | Deleted |
| `trust_pairs`, `referrals` | Deleted in both directions |
| Their notifications | Deleted last, because the deletion itself moves orders |

No notification is created for a person without a profile.

Limits per person per day (Proposal): submitReview 20, registerDevice 60 (was 30, see ADR 0012),
getInviteCode 20, reviews reports inside the existing 10 an hour.

## 9. App

- New features `lib/features/reviews/` and `lib/features/notifications/`.
- Order page: "Leave a review" when completed, "You can review until
  4 Jan", "Your review is saved. It appears when both have written, or on
  4 Jan."
- Review form: 4 star rows (tap, 48 px, screen reader "4 of 5"), text,
  loader on Send.
- Profile page: average, reviews list with paging, report, "Trusted
  traveler" badge with an explanation.
- Notification page: list, unread dots, "Mark all as read", empty, error.
  Texts are made in the app from `type`, so they follow the app language.
- A request links to the other person's profile, with their reviews as a
  traveler and as a customer.
- A tap on a push while the app is closed: the target waits until the
  session is ready, then opens with `context.go` (the splash page would lose
  it today).
- Settings: 4 switches. The list on the page always works, also with
  switches off.
- The phone permission question comes only after the first request or trip,
  with our own explanation first. The app works fully without it.
- New routes `/notifications`, `/orders/requests/:id/review`,
  `/profile/notifications`, `/profile/invite`: in `isProtected` and
  `safeReturnPath`, with tests. A tap on a push uses `safeReturnPath` too.
- Leftovers of BLM-T-0081 are done in this phase.

## 10. Tests

- Reviews: every order status x every role; twice; two at once; after 7
  days; blind until published; stranger; averages after publish, replace,
  hide, deletion.
- Trust: each condition one below and one at the limit; same customer 5
  times counts once; email-only, suspended and deleted customers do not count.
- Notifications: every event in the table gives exactly one document to the
  right person; job run twice; block and normal close look identical; a
  scan that no push holds a number, address, code or item name; Arabic and
  English texts exist for every type.
- Devices: account change on one phone, sign-out, sign-out offline, session
  ended by the server, someone else's phone id, dead phone.
- Account deletion: every row of the table in section 8; then an admin
  hides a review whose writer deleted their account, and the average changes.
- Job: more than one page of reminders, one broken item.
- Rules: list, single read, `readAt` only, other fields refused.
- e2e: complete an order, both review, averages change, notifications read.
- App: unit and widget tests in English and Arabic, 200 % text, loaders.
- Owner phone check: also the 4 Phase 7 fixes (BLM-T-0082, BLM-T-0083).

## 11. Decisions for the owner

- **D1 Reviews (Proposal).** Open for 7 days after Completed. Hidden until
  both have written, or 7 days are over, so nobody writes a revenge review.
  No edit after sending.
- **D2 Trusted traveler (Proposal).** All of: email and phone verified;
  account at least 30 days old; deliveries to 5 different customers;
  traveler average 4.5 or more from at least 3 people; no open problem
  reported by a person.
  Removed when the average falls below 4.0, on suspension, or
  when suspended customers bring the count below 5.
- **D3 Notifications (Proposal).** No names and no item names on the locked
  screen. All groups on at the start, except trip alerts, which the person
  switches on. A reminder 2 hours before a time limit.
- **D4 Push test (Proposal).** Build push now, test it later with a real
  Firebase project. The other way is to create a real Firebase project now.
- **D5 Invite a friend (Proposal).** Include the code now, with no reward.

## 12. Risks

- New BLM-R-0027: real push is untested until a real project exists. Bugs
  are found late.
- New BLM-R-0028: friends with many accounts can still trade reviews. One
  person counts once, and the badge counts only people with a verified
  phone, but it is not impossible. Admin tools in Phase 9.
- New BLM-R-0029: trip alerts for a very popular place cost many writes.
  Limits in section 5; watch after launch.

- New BLM-R-0030: every signed-in user can read `users.isSuspended`, which
  weakens the neutral reasons. Move it to a server-only document in
  Phase 10.
- Before launch: add the installation id, reviews and invites to the store
  privacy forms (Phase 11).

## 13. Not in this phase

Admin screens for reviews and problems (9); identity check, Level 2 (9);
email or SMS notifications; answers to reviews; rewards; alerts for
followed travelers.

## 14. Company plan review

| Reviewer | Verdict v1 | Applied in v2 |
|---|---|---|
| flutter-architect | CHANGES REQUESTED (4 high, 7 medium, 4 low) | Missing events; ids per event; votes worked out again; deletion order; job paging; reminder rules; trip alert flag and counts; daily trust job; summaries; tap on a closed app; send once; indexes |
| mobile-security-specialist | CHANGES REQUESTED (3 high, 6 medium, 4 low) | Shared phone; badge counts only verified people; deletion table; no leak of waiting reviews; block sends nothing extra; checks before sending; phone id protected; report evidence; exact rules; suspension risk listed |

Round 2: both confirmed their round 1 findings, except one reminder rule,
and found two contradictions in the new text (votes after an account
deletion; the inviter could learn who joined). All fixed as they wrote.
Both said that no further round is needed once these fixes are in; the
orchestrator checked that the text is in.
