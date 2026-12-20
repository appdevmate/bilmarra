# Phase 5 plan: item requests and fee agreement

- Status: v2, company plan review APPROVE (section 10), waiting for the
  owner's OK. Nothing is built yet.
- Date: 20 Dec 2026
- Board: BLM-T-0059 (plan). Build tasks start only after the owner's OK.
  Carry-overs: BLM-T-0043 (favorites/report test gaps), BLM-T-0054 (move
  sample repositories to test/), BLM-T-0055 (Arabic edit at 2x test),
  BLM-T-0057 (places offline emulator test).
- Spec sections (SPEC 29 phase map): 10 (request an item), 11 (negotiation),
  12 (Terms note), 22-D (repeat requests), 22-E (multiple requests per trip).
- Exit check (Fact, from SPEC 29): the agreed fee is recorded only after
  both sides approve; offer history is stored; the capacity limit is
  enforced; no payment screens.
- Staff (doers): product-manager + business-analyst (plan),
  firebase-backend-engineer (callables, rules, Storage rules, triggers),
  senior-flutter-developer (data layer, controllers, carry-overs),
  flutter-ui-developer (request form, request pages, Requests tab),
  mobile-qa-automation-engineer (test plan, carry-over tests).
  Checkers: flutter-architect, mobile-security-specialist,
  code-review-specialist, mobile-product-designer,
  mobile-qa-automation-engineer (senior-flutter-developer checks QA's tests).

Labels: **Fact** = checked in the spec, repo or an official source.
**Assumption** = believed true, to be checked during the build.
**Proposal** = our recommendation, needs the owner's OK.

## 1. Cost and safety

- Fact: everything runs on the Firebase Emulator Suite (`demo-bilmarra`).
  No real project, no Blaze plan, no cost, no deploy.
- Fact: no payment or money feature. Item price, budget and fee are
  information only (QAR). No checkout, card, wallet or "pay" button.
- Fact: the Terms of Service text in the app already says payment is a
  private arrangement and Bilmarra is not a party to it (SPEC 12). It stays
  a draft until the owner's legal review (open owner item).
- Fact: restricted categories stay off (SPEC 21; `AppConfig` flag).
- Fact: chat is Phase 6, orders are Phase 7, notifications are Phase 8.

## 2. What the user will be able to do

Customer (the person asking):
1. On a trip page, tap "Ask Them to Bring It" (today it says "coming in the
   next update"). Guests sign in first; users without a phone add one first
   (Phase 2 decision D3, checked again on the server).
2. Fill in the request form (SPEC 10): item name, description, quantity,
   estimated item price, optional photo, optional product link, preferred
   brand, "a similar item is OK" switch, maximum budget, suggested fee,
   delivery choice (from the trip's delivery methods), special
   instructions. A short safety note: "Agree how and when you pay before
   the traveler buys. Bilmarra does not handle payments."
   A summary shows the total as information, for example
   "2 x Starbucks coffee: about 40 QAR + fee 15 QAR = about 55 QAR".
3. Tick "This item is allowed" (not on the prohibited list, with a link to
   the Community Guidelines). Send.
4. See "My requests" with the status of each request, and open a request
   page: details, offer history, Accept / Counter-offer / Cancel.
5. "Request again" on a past request: opens the form filled in, on an open
   trip to the same place (SPEC 22-D).

Traveler:
6. See "Requests for my trips" (new requests first), open a request, and
   Accept the fee, Counter-offer a different fee, or Decline (with an
   optional reason from a list).
7. A trip that is full (accepted requests = capacity) stops taking new
   requests and shows "Full" (SPEC 22-E, 22-F).

Both:
8. Every offer shows who made it, the fee, and when it expires. Expired
   offers cannot be accepted (SPEC 11).
9. When both have approved the same fee, the page shows "Fee agreed:
   15 QAR" and the next step text: "Agree how and when to pay. Chat opens
   in the next update." The agreed fee is recorded by the backend only.
10. Questions to the traveler ("ask questions", SPEC 10) come with chat in
    Phase 6. Phase 5 lets each offer carry a short note (up to 150
    characters, contact details refused).
11. Everything in Arabic RTL and English LTR, large text safe.

Where it lives (Proposal): the Orders tab (طلباتي) becomes "Requests" with
two lists: "Sent" (as customer) and "Received" (as traveler). In Phase 7
agreed requests also show their order progress here.

## 3. Request and offer statuses

Proposal (SPEC 13 steps 1-4 plus Rejected, Cancelled, Expired). Only the
backend changes a status (golden rule). The app never writes `status`,
offers, `agreedFeeQar` or the trip's accepted count.

| From | To | Who / when |
|---|---|---|
| (new) | submitted | customer, `createRequest`; the customer's suggested fee is offer 1 |
| submitted | reviewing | traveler opens the request (`markRequestSeen`), once |
| submitted / reviewing / negotiating | negotiating | the side that did NOT make the open offer, `makeOffer` (counter-offer); the open offer is closed as `countered`. The maker cannot replace their own offer; they wait, or cancel/decline |
| submitted / reviewing / negotiating | quote_accepted | the side that did NOT make the open offer, `acceptOffer` (see D2); offer still valid; trip still has room |
| submitted / reviewing / negotiating | rejected | traveler, `declineRequest` |
| submitted / reviewing / negotiating | cancelled | customer, `cancelRequest` |
| submitted / reviewing / negotiating | expired | system: the open offer expired with no new offer, or the trip left published/active (job and trip trigger) |
| any open | rejected (trip_full) | system: the trip became full; other open requests close with reason `trip_full` |
| any open | cancelled (system) | system: the trip was cancelled, or either user was suspended |
| quote_accepted | cancelled | either party, `cancelRequest` (reason `by_customer` / `by_traveler`); trip `acceptedRequests - 1` in the same transaction |
| quote_accepted | cancelled (system) | the trip was cancelled, either user was suspended or deleted the account; trip `acceptedRequests - 1` when the trip still exists |
| quote_accepted | (stays) | the trip expired or was completed: the agreed request stays as it is until Phase 7 turns it into an order (written in ADR 0008) |
| quote_accepted | (Phase 7) | becomes an order (see D3) |
| rejected / cancelled / expired | (none) | final |

Offer statuses: `open`, `accepted`, `countered`, `expired`, `closed`
(request ended). Only one open offer per request at a time.

Rules on every move (backend):
- Each move runs in one Firestore transaction that re-reads the request,
  the open offer and the trip, so two accepts, an accept and a cancel, or
  two requests filling the last place cannot both win (tested together).
- Every callable: caller signed in, has a profile, not suspended, and is a
  party of this request (customer or traveler).
- Accept checks: `offerId` sent by the app equals `openOfferId`, offer
  `open`, not expired (server time), offer made by the other side, other
  party not suspended or deleted, fee equals the offer fee sent by the app (stops accepting an
  offer that changed under you), trip published/active, `acceptedRequests <
  capacity.maxRequests`. Then: request `quote_accepted`, `agreedFeeQar` =
  offer fee, trip `acceptedRequests + 1`, all in the same transaction.
- At most 10 offers per request (D1); then only accept, decline or cancel.
- Duplicate calls (double tap, retry) do nothing the second time.
- The expiry job re-reads the offer inside its transaction and skips it
  when it is no longer open.
- After a decline, the same customer cannot send a new request on that
  trip (stops repeat spam).
- Every move is written to `audit_log` (requestId, tripId, from, to, actor
  type, offer fee). No item names, notes or personal data.
- Phase 4 rule added: a trip with an accepted request cannot be edited
  (fee, times, capacity), only cancelled or completed. Cancelling it marks
  the agreed requests `cancelled` with reason `trip_cancelled` (Phase 7
  will handle orders properly).

## 4. Backend (Cloud Functions, TypeScript, 2nd gen)

- New callables, all with `callableOptions` (App Check) and rate limits
  (Proposal, per day: create 20, offer 60, accept/decline/cancel 40,
  seen 200): `createRequest`, `makeOffer`, `acceptOffer`,
  `declineRequest`, `cancelRequest`, `markRequestSeen`.
- `createRequest`: signed-in, profile, not suspended, phone from Auth (not
  from the app); trip published/active with `expectedReturnAt` in the future, not
  the user's own trip, not full, not international, the customer was not
  declined on this trip before; strict key list (includes the "item is
  allowed" tick, stored with the guidelines version and server time);
  every field checked again (D1 limits, budget >= estimated price, delivery
  method offered by the trip); `hasContactOrLink` (validation.ts) on item
  name, description, brand, instructions and every offer note;
  open-request caps (per customer, per customer per trip, per trip
  waiting) counted inside the transaction. Writes the request with a copy
  of the trip summary (place, times, traveler display name, photo path,
  badge) and the customer summary (display name, photo path, badge only),
  plus offer 1. Phone, email and verification documents are never copied
  into requests, offers or `audit_log` (a test checks the stored keys).
- Product link (optional): `https://` only, at most 500 characters, no
  user@ part, no IP-address host, no port other than 443, no punycode
  host, `hasContactInfo` on the whole link, social and messaging domains
  refused (wa.me, t.me, instagram.com, snapchat.com, tiktok.com,
  linktr.ee, short-link services, and others in one list). The server
  never opens the link (no preview). The app shows only the host and asks
  before opening it in the outside browser. Notes are never made into
  links.
- `makeOffer` / `acceptOffer` / `declineRequest` / `cancelRequest` /
  `markRequestSeen`: party checks (customer or traveler of this request),
  follow the table in section 3 (all with the checks above).
- `requestLifecycle` (part of the existing 15-minute scheduled job): expires
  open offers past `expiresAt`, and their requests (Proposal: an open offer
  lives 24 hours, never past the trip's return time). Local run: the
  existing `npm --prefix functions run tick`.
- `onTripWritten` (existing trigger) also closes open requests when the
  trip leaves published/active or becomes full.
- `onUserProfileWritten` (existing): on suspension also cancels the user's
  open and agreed requests (both sides, lowering `acceptedRequests` in the
  same transaction). Refreshes the name/photo copies on open requests.
- Account deletion (existing `deleteMyAccount`, after the profile is
  deleted, same order as today): every open or agreed request of the user
  (either side) is cancelled (`acceptedRequests - 1` where the trip still
  exists); the deleted user's name and photo are removed from
  `tripSummary` / `customerSummary` ("Deleted user"); the free text they
  wrote (item text, instructions, offer notes) and the item photo are
  removed. Only ids, statuses, fees and times stay. Paged, not one batch.
  This retention rule goes in ADR 0008.
- Item photo (D4): the app uploads to one fixed slot
  `request_uploads/{uid}/pending.jpg` (owner write only, `image/jpeg`,
  at most 5 MB, active profile; location data removed in the app as in
  Phase 2). `createRequest` checks the file's metadata and copies it to
  `request_photos/{requestId}.jpg`, then clears the slot. Read rule:
  `request.auth.uid in firestore.get(trip_requests/$(requestId)).data.participantIds`;
  no client writes there. The 15-minute job clears slots older than a day.
  BLM-R-0008 (no server-side location removal) becomes a blocker before
  real users.
- Design record: docs/adr/0008-requests-and-offers.md (state table,
  transactions, capacity, expiry, photo access, where orders start).

## 5. Data model and security rules

- `trip_requests/{requestId}` (server writes only): tripId, customerId,
  travelerId, participantIds[2], item{name, description, quantity, brand,
  url, imagePath, altAllowed}, estimatedPriceQar, maxBudgetQar,
  deliveryMethod, instructions, status, closeReason, openOfferId,
  currentFeeQar, openOfferExpiresAt, agreedFeeQar, offerCount,
  allowedItemConfirmed{guidelinesVersion, at}, tripSummary,
  customerSummary, createdAt, updatedAt, agreedAt. ("Seen" is the
  `reviewing` status; no extra field.)
- `trip_requests/{id}/offers/{offerId}` (server writes only): byUid, byRole
  (customer/traveler), feeQar, note, status, expiresAt, createdAt,
  closedAt. History is never deleted while the request exists.
- Rules: get/list only for the two parties, written as
  `resource.data.customerId == request.auth.uid || resource.data.travelerId
  == request.auth.uid` so list queries filtered on `customerId` or
  `travelerId` pass; lists limited to 20; offers readable by the same two
  (read from the parent request); no client writes. A rules test for each
  list query (Sent, Received, per trip).
- Storage rules: see the item photo in section 4 (Assumption: cross-service
  rules with `firestore.get()` work in the Storage emulator; if not, the
  app gets the photo through a callable that returns a short-lived link).
- New indexes: trip_requests `customerId ASC, updatedAt DESC` (Sent),
  `travelerId ASC, updatedAt DESC` (Received), `travelerId ASC, tripId ASC,
  updatedAt DESC` (requests of one trip, for its owner), `status ASC,
  openOfferExpiresAt ASC` (expiry job). The old planned rows in
  data-model.md are replaced. The indexes test is updated.
- Fields go in docs/data-model.md as the first build step.

## 6. App changes

- Data (Phase 4 pattern): `RequestsRepository` for reads, a separate
  `RequestActions` for the callables (the only place that refreshes the
  lists), `RequestFormController`, `MyRequestsController` (Sent /
  Received, cursor paging), and a request-page provider (autoDispose,
  keyed by request id) listening to the request and its offers in real
  time. All can be swapped in tests.
- Routes: `/trips/:id/request` (form) and `/orders/requests/:id` (request
  page inside the Orders tab branch; works from a deep link; a user who is
  not a party sees "not available"). Both are added to
  `AppRoutes.isProtected` and `safeReturnPath`, with redirect tests.
- Screens: request form (validation, photo picker, safety note, total as
  information), request page (status, item, offer history timeline,
  actions with confirmation dialogs showing the fee), Requests tab with
  Sent / Received, "Request again". Loading, empty and error states.
- Trip page: "Ask Them to Bring It" works; hidden on your own trip; "Full"
  when no room; the trip owner sees "Requests (3)" for that trip (query on
  `travelerId` + `tripId`).
- Trip page and My trips: Edit hidden when the trip has an accepted request.
- Carry-overs: move `SampleTripRepository` and `SampleMyTripsRepository` to
  test/ (BLM-T-0054).
- About 90 new Arabic and English strings (Assumption, counted at build).

## 7. Tests

- Backend (emulators): createRequest happy path and each refusal (guest, no
  phone, own trip, full trip, ended trip, international, limits, caps, bad
  link (each link rule), contact details in each text field, bad photo,
  extra keys, declined before, suspended caller, rate limit); every
  allowed and blocked move in section 3, including the offer maker trying
  to counter or accept their own offer and cancel after agreement; races (two accepts, last place
  taken by two, accept vs cancel, accept vs expiry job); offer expiry;
  trip cancel/full/suspension/deletion side effects; audit entries; rules
  tests (parties only, no writes, list filters); Storage rules tests;
  indexes list.
- App: repository and controller unit tests; form validation; request page
  actions per status and role; Sent / Received states; English and Arabic
  at 2x text; no payment words or buttons (a test scans the new strings for
  "pay", "checkout", "card", "wallet", "دفع", "بطاقة", "محفظة"; only the
  safety-note keys are allowed to say "does not handle payments").
- e2e (client SDK against emulators): request -> counter -> accept ->
  agreed fee recorded and trip count +1; the second request on a 1-place
  trip is refused.
- Carry-overs: BLM-T-0043 favorites/report gaps, BLM-T-0055 Arabic edit
  flow at 2x text (widget), BLM-T-0057 places offline emulator test.
- Owner check on the PC emulators and Android phone (two accounts: one
  traveler, one customer), steps at the end of the build.

## 7a. Phase 5 exit check mapping

| Exit check | Where it will be tested |
|---|---|
| Agreed fee only after both approve | backend: accept by offer maker refused; accept of expired / countered offer refused; agreedFeeQar never set by any other path; rules: client cannot write it |
| Offer history stored | backend: offers kept after counter, accept, decline, cancel, expiry; app: timeline shows them |
| Capacity limit enforced | backend: race test on the last place; full trip refuses create and accept; other open requests close |
| No payment screens | app: string scan test + review by mobile-product-designer |

## 8. Decisions for the owner

- D1 Limits (Proposal, becomes a business rule): item name 2-60 characters,
  description 0-300, brand 0-40, instructions 0-300, quantity 1-20,
  estimated price 1-1000 QAR, maximum budget at least the estimated price
  and at most 1000 QAR (higher values are "high-value goods", a restricted
  category), fee 0-1000 QAR, offer note 0-150, at most 10 offers per
  request, an offer lives 24 hours, at most 10 open requests per customer,
  1 open request per customer per trip, at most 20 waiting requests per
  trip, at most 20 new requests a day.
- D2 Who approves last (Proposal): making an offer counts as approving it.
  The fee is agreed when the other side taps Accept on that offer (with a
  confirm dialog showing the fee and total). Example: customer offers 10,
  traveler counters 15, customer accepts 15: agreed at 15. If the traveler
  accepts the customer's first offer, it is agreed at once.
  Alternative: the customer always confirms at the end, even after the
  traveler accepts the customer's own fee (one more tap, slower).
- D3 Where the order starts (Proposal): in Phase 5 the agreed request
  holds `agreedFeeQar` and status `quote_accepted`. Phase 7 writes the order
  state machine (SPEC 13) and creates the order from the agreed request
  (order id = request id, so it cannot be made twice; `tripSummary` and
  `agreedAt` are kept for it).
  Alternative: create a small `orders` document now (before the state
  table is approved, so it would likely change).
- D4 Item photo (Proposal): allowed, one photo, seen only by the two
  people. Alternative: no photo in Phase 5 (simpler; link and description
  only).

## 9. Out of scope (later phases)

Chat and sharing a phone number (6), order progress, receipts, handover
and delivery code (7), notifications for new requests and offers (8),
admin view of requests and reports (9), blocking users (6), international
and restricted items (legal review).

## 10. Company plan review

| Reviewer | Verdict v1 | Applied in v2 |
|---|---|---|
| flutter-architect | CHANGES REQUESTED (3 high, 5 medium, 5 low) | list rule shape; photo copied to a path with the request id; way out of `quote_accepted`; only the other side counters; `openOfferExpiresAt` index; per-trip query on travelerId + tripId; deletion scrubs text; routes under `/orders`, protected and return path; Actions/Repository split; dropped "30 days old" and `seenByTraveler`; data-model rows; Phase 7 order id = request id (ADR 0008) |
| mobile-security-specialist | CHANGES REQUESTED (2 high, 5 medium, 5 low, 1 info) | one upload slot + server copy; strict link rules, never fetched; `hasContactOrLink` on every text field (BLM-R-0009 updated); suspension and party checks on every callable; deletion scrubs names, text, photo; list rule shape; exact summary fields and key test; no repeat after decline; agreed requests closed on suspension; accept takes `offerId`, job re-reads; "allowed" tick stored; Arabic payment words; BLM-R-0008 a blocker before real users |

Round 2 (v2): flutter-architect APPROVE, mobile-security-specialist
APPROVE. Low notes to apply during the build: exact route regexes and a
guest leaving sign-in from the form returns to the trip page; "Requests
(3)" count tested against the rules (or a server counter); a non-party
sees "not available", not an error; full Firestore path in the Storage
rule and no read when the photo was removed; check type, size, age and
generation before copying the photo; only a traveler decline blocks a
repeat request (system closes do not); ADR 0008 records the link
block-list limit and the single photo slot; audit_log without actor uid
logged as a risk for Phase 9 (BLM-R-0018).
