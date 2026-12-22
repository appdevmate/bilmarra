# Phase 7 plan: orders and delivery

- Status: v2.1, after the company plan review (section 10, both
  APPROVE). Approved by the owner on 22 Dec 2026
  (BLM-D-0017).
  Nothing is built yet.
- Date: 22 Dec 2026
- Board: BLM-T-0076 (plan). Carry-over: BLM-T-0073 (one helper for the chat
  checks). Base: branch `claude/project-thread-3s3v7e` (Phase 6).
- Spec sections (SPEC 29): 13 (orders), 15 (delivery confirmation), 19
  (meeting point only).
- Exit check (Fact, SPEC 29): state machine table approved; every allowed
  and blocked move tested; delivery code checked on the backend.
- The table is docs/order-state-machine.md. This plan does not repeat it.
- Doers: product-manager + business-analyst (plan), firebase-backend-engineer
  (functions, rules), senior-flutter-developer (data layer, controllers),
  flutter-ui-developer (screens). Checkers: flutter-architect,
  mobile-security-specialist, code-review-specialist,
  mobile-product-designer, mobile-qa-automation-engineer.

Labels: **Fact** = checked in the spec or repo. **Assumption** = to be
checked in the build. **Proposal** = needs the owner's OK.

## 1. Cost and safety

- Fact: emulators only (`demo-bilmarra`). No real project, no cost, no
  deploy, no new package expected.
- Fact: no payment feature. The order shows the agreed fee as information
  and the usual safety note. "Completed" says nothing about payment.
- Fact: no GPS and no live location. A meeting point is a listed public
  place or a typed address, seen by the two people only.

## 2. What the user will be able to do

Example: Customer asks for 2 coffees from Villaggio Mall, fee 15 QAR.

1. The fee is agreed. The request page becomes the order page, with a
   progress list and one main button for the person who acts next.
2. If the Customer accepted the Traveler's offer, the Traveler taps
   "I'll bring it". If the Traveler accepted, this step is already done.
3. Traveler taps "I'm shopping" (can be skipped), then "I bought it". The
   page then offers "Send the receipt photo" (opens the chat; optional).
4. Either person suggests a meeting point; the other taps "Agree".
5. Traveler taps "I'm here". The Customer taps "Show my code" and sees a
   6-digit code, for example 482 913, after checking the item.
6. Traveler types the code. The backend checks it. Status: Delivered.
7. Customer taps "I got it", or "Report a problem".
8. 24 hours after delivery the order becomes Completed by itself. Both
   profiles count one more completed order.

Also: cancel before purchase; report a problem after purchase; see every
step with its time. The Orders tab shows the order status and "Your turn"
on each row. Every button shows a loader while it works (owner rule, 22 Dec
2026).

## 3. Backend

New: `functions/src/order_moves.ts` (pure table and deadlines),
`functions/src/orders.ts` (callables, job, system moves).

| Callable | What it does |
|---|---|
| `acceptOffer` (changed) | Creates the order in the same transaction (order id = request id): M1 or M2 |
| `advanceOrder` | {orderId, fromStatus, toStatus}: M3-M6 |
| `cancelOrder` | {orderId, fromStatus, reason}: M11. `cancelRequest` now refuses an agreed request |
| `setMeetingPoint` / `agreeMeetingPoint` | Only from quote_accepted to ready_for_handover, with an open chat and no block; never while on hold. Changing it removes the other person's "Agree". Agree names the version it saw |
| `createDeliveryCode` | Customer only, status ready_for_handover. Makes a new code, replaces the old one, returns it once |
| `submitDeliveryCode` | Traveler only: M7 |
| `confirmReceipt` | Customer only: M8, M9, M17 |
| `openDispute` / `withdrawDispute` | M15, M16. Reason list plus a note (0-500, no contact details) |
| `addDisputeStatement` | The other person's side, once per problem |
| `resolveDispute` | M18, or closes the open record of an order that ended by M21. Needs the admin claim. No screen until Phase 9; tested on the emulator |

Every callable: App Check outside the emulator, strict key lists, active
profile, one `not-found` for "missing" and "not yours", rate limits.
`confirmReceipt` and `openDispute` stay available if the other person is
blocked or suspended.

Delivery code (SPEC 15):
- 6 random digits from the server's secure random source.
- Lives 10 minutes; 5 wrong tries kill it; at most 10 codes and 20 wrong
  tries per order. After that: "I got it" or "Report a problem".
- Only a hash is stored (HMAC with a server secret; a labelled test value on
  the emulator), in `order_secrets/{orderId}`, which no app can read. Change from the draft data model, which put the hash on
  `orders`: the Traveler can read `orders`, and could try all 1,000,000
  codes against a hash on their own phone.
- A wrong try is saved, then answered as a normal result with "tries left".
  (Throwing inside the transaction would undo the count.)
- The code is never in logs, events or audit_log. The app keeps it in memory
  only. While a code is live, the Customer's own chat text that contains it
  is refused (Arabic digits, spaces and dashes included). The Traveler's
  text is never checked: a refusal would tell them a guess was right.

Meeting point: a typed address only for "Deliver to customer", only by the
Customer, and only in item_purchased or ready_for_handover (so nobody collects addresses
and cancels). Address and note pass the contact filter. Deleted at delivery,
hold, block and end.

Changes to what exists:
- BLM-T-0073: one helper, `chatAccess(request, order, conversation, blocked)`, answers: chat open?
  receipt allowed? number sharing allowed? Used by sendMessage, sharePhone
  and the request close paths. Receipts and number sharing need an open
  chat, no block and an order that has not ended. A closed chat stays closed.
- `systemCancel`, `syncTripRequests`, `syncUserRequests`, `blockUser` and
  account deletion follow the "System events" table for agreed requests.
- `cancelTrip` is refused while the trip has an order after purchase, or on
  hold ("Finish your orders first"). Orders before purchase are cancelled.
- Trip expiry or completion does not touch orders.
- The 15-minute job also runs order deadlines, one transaction per order,
  paged with a cursor. A broken order is logged and skipped. The trip,
  request and order jobs run separately, so one failing cannot stop the rest.
- Account deletion always works (store rules). It clears the person's own
  dispute notes; open problems stay for the admin, with chat text evidence.
- `resolveDispute` refuses an admin who is one of the two people, and writes
  `admin_audit_logs`.
- No backfill: only emulator data exists (Fact).

Limits per person per day (Proposal): advanceOrder 100, cancelOrder 10,
setMeetingPoint 30, agreeMeetingPoint 30, createDeliveryCode 20,
submitDeliveryCode 40, confirmReceipt 20, openDispute 5, withdrawDispute 5,
addDisputeStatement 10.

## 4. Data model and rules

| Collection | Fields (all server only) | Read | Client write |
|---|---|---|---|
| `orders/{requestId}` | requestId, tripId, customerId, travelerId, participantIds, agreedFeeQar, status, version, deadlineAt, tripReturnAt, deliveredAt, purchasedAt, closeReason, meetingPoint{type, placeId, placeName, address, note, meetAt, byRole, agreed, version}, dispute{id, byRole, reason, fromStatus, openedAt, otherAnswered} or null, disputeCounts{customer, traveler}, createdAt, updatedAt | the two people; lists at most 20 | none |
| `orders/{id}/events/{version}` | from, to, byRole, reason (neutral), at | the two people; lists at most 50 | none |
| `order_secrets/{orderId}` | codeHash, expiresAt, wrongTries, codesMade, wrongTotal (deleted when the order ends) | nobody | none |
| `disputes/{orderId}_{version}` | orderId, openedBy, reason, note, status, resolution, times | the opener only | none |
| `disputes/{id}/private/{doc}` | `evidence` (last 30 chat messages, never a number) and `statement` (the other person's side) | nobody (admin in Phase 9) | none |
| `trip_requests` | + orderStatus; updatedAt on every move | unchanged | none |

- The other person sees the reason of a problem, not the note.
- Item, names and photos stay on the request; the order does not copy them.
- Index: the job uses one field (`deadlineAt`), which is automatic. The two
  planned `orders` list indexes are dropped: the Orders tab keeps listing
  `trip_requests`.
- New ADR 0010 (orders and delivery); data-model.md updated.

## 5. App

- New feature folder `lib/features/orders/` (domain, data, application,
  presentation) with `OrdersRepository` and `OrderActions`.
- Order page = the request page once the fee is agreed. Same route
  `/orders/requests/:id`, so old links and chat links keep working.
- `requests` screens use `orders`; `orders` never imports `requests` screens.
  Cancelling an agreed request leaves `RequestOptions`.
- New routes, added to `isProtected` and `safeReturnPath` with tests: `.../handover` (show or type the
  code), `.../meeting`, `.../problem` (report, and the state of a report).
  A screen that no longer fits the status goes back to the order page.
- Sign-out and account deletion clear the data Firestore saved on the phone
  (addresses, messages, shared numbers). This closes BLM-R-0022.
  Assumption: works without an app restart; checked in the build.
- Progress list with times; the main action; deadline line, for example
  "Confirm before 6:30 PM"; secondary actions in a menu.
- Code screen: large digits, left-to-right in Arabic too, countdown, "New
  code", and "Give this code only after you have the item."
- Typing the code: Arabic and English digits, tries left, needs internet.
- Meeting point: public place from the list first; for "Deliver to
  customer" only the Customer types the address (0-200). Safety tip: meet
  in public.
- Traveler profile shows completed orders.
- All text in ARB (ar + en), RTL, 2x text, screen reader labels.

## 6. Tests

- Generated from the table: every status x every action x every role
  (customer, traveler, stranger, admin, system). Allowed moves pass; every
  other combination is refused and writes nothing.
- Code: right, wrong, 5th wrong try, expired, replaced, reused, Traveler
  asks for the code, stranger, two submits at once; the hash is unreadable
  and the plain code is in no document.
- Traveler chat text with the live code gets the normal answer; a meeting
  point cannot be written while on hold; an M21 record can be closed.
- Chat text is copied before deletion after delivery; a typed address is
  refused before purchase.
- Races: cancel and purchase, trip cancel and purchase, code and job,
  double tap, completed counted once.
- Deadlines: one minute before and after each one, job run twice.
- Block, suspension, deletion and trip cancel at every status (the whole
  "System events" table); neutral reasons identical for M14 and M20; no
  address, number or open chat left after a block.
- Rules: stranger and guest cannot read; nobody can write.
- e2e on emulators: agree to completed; code cannot be used; problem opened
  and withdrawn; cancel gives the place back.
- App: unit and widget tests in English and Arabic, large text, loaders on
  each action, "order changed" reload.
- Not testable in the cloud: real phones (owner check), push (Phase 8).

## 7. Decisions for the owner

- **D1 Time limits (Proposal).** Traveler confirms within 12 hours, or by
  the trip's return if that is sooner (always at least 2 hours). Not bought 12 hours after the trip's return:
  order expires. Bought but not handed over within 72 hours: on hold.
  After delivery: 24 hours to report a problem, then Completed.
- **D2 Cancel (Proposal).** Either person can cancel until the item is
  bought. After that nobody cancels alone, because someone may have spent
  money; they use "Report a problem". A trip with a bought item cannot be
  cancelled.
- **D3 Delivery code (Proposal).** 6 digits, 10 minutes, 5 tries. If the
  code cannot be used, the Customer can tap "I got it" instead.
- **D4 Problems and block (Proposal).** A reported problem puts the order on
  hold. The person who reported it can take it back, unless the other
  person has added their side. An admin decides the rest (admin screens are Phase 9). Block before purchase cancels the
  order; block after purchase puts it on hold. This changes Phase 6 D3,
  where block always cancelled an agreed request.

## 8. Risks

- New BLM-R-0024: until Phase 9 there is no admin screen, so an order on
  hold that nobody takes back stays on hold. Only a problem if real users
  come before Phase 9.
- New BLM-R-0025: no push until Phase 8, so a person sees "your turn" only
  when they open the app; the 12-hour limit is tighter without push.
- BLM-R-0005 (unchanged): a dispute about payment cannot be proven in the
  app, because payment is outside it.

- New BLM-R-0026: two friends could make fake orders to raise "completed
  orders". The number is only shown, not used, in Phase 7. Phase 8 must
  handle repeat pairs before it counts for trust levels.
- How long problem records are kept: decided with report retention in
  Phase 10.

## 9. Not in this phase

Push and inbox, reviews (8); admin dispute screens (9); cancel by both
people together after purchase; changing the fee after agreement; Google
Maps; GPS.

## 10. Company plan review

| Reviewer | Verdict v1 | Applied in v2 |
|---|---|---|
| flutter-architect | CHANGES REQUESTED (4 high, 6 medium, 2 low) | "System events" table; finished orders safe from old close paths; tries never reset; late-action column; dispute id and counts; list order; job paging; 2-hour minimum; routes; feature direction |
| mobile-security-specialist | CHANGES REQUESTED (4 high, 9 medium, 2 low) | Deletion cannot hide a problem; the other person's statement; hold not undone after a block; address and numbers removed; address only after purchase; no "bought" before departure; code refused in chat; same neutral fields; server-only evidence; limits; saved data cleared. Fake orders: risk BLM-R-0026 |

Round 2: both CHANGES REQUESTED (8 findings, 5 distinct topics: code guessing
through chat refusals, meeting point during a hold, records after account
deletion, chat helper inputs, deadline conditions). All applied. Round 3
check of those fixes: both APPROVE.
