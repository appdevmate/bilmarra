# Phase 4 plan: trip publishing and management

- Status: v2, company plan review APPROVE (section 11), waiting for the
  owner's OK.
  Nothing is built yet.
- Date: 16 Dec 2026
- Board: BLM-T-0047 (plan). Build tasks BLM-T-0048 onwards start only after
  the OK. Carry-overs from Phase 3: BLM-T-0031, 0040, 0041, 0042, 0043, 0045,
  0046; risks BLM-R-0010, BLM-R-0011.
- Spec sections (SPEC 29 phase map): 8 (post a trip), 20 (international:
  data fields only, feature off).
- Exit check (Fact, from SPEC 29): the wizard publishes a trip; status rules
  and scheduled expiry are tested.
- Staff (doers): product-manager + business-analyst (plan),
  firebase-backend-engineer (callables, triggers, scheduled job, rules),
  senior-flutter-developer (data layer, wizard wiring, sign-out fix),
  flutter-ui-developer (My trips, edit, pin groups),
  mobile-qa-automation-engineer (test plan, test gaps).
  Checkers: flutter-architect, mobile-security-specialist,
  code-review-specialist, mobile-product-designer,
  mobile-qa-automation-engineer (senior-flutter-developer checks QA's tests).

Labels: **Fact** = checked in the spec, repo or an official source.
**Assumption** = believed true, to be checked during the build.
**Proposal** = our recommendation, needs the owner's OK.

## 1. Cost and safety

- Fact: everything runs on the Firebase Emulator Suite (`demo-bilmarra`).
  No real project, no Blaze plan, no cost, no deploy.
- Fact: Google Places search needs a paid API key (SPEC 8 note), so it stays
  off. The wizard uses the places list in Firestore (seeded in Phase 3).
- Fact: no payment or money feature. The minimum service fee stays
  information only (QAR).
- Fact: international trips stay off (SPEC 20; `AppConfig` flag). Only the
  data fields exist, always `isInternational: false`.

## 2. What the user will be able to do

1. "I'm Going" wizard (10 steps, already built in Phase 1) now publishes a
   real trip through the backend. Before publishing:
   - a guest is asked to sign in (already works);
   - a user without a verified phone is asked to add one first (Phase 2
     decision D3; not enforced yet, Fact: no check in the wizard today).
   - Step 1 lists places from Firestore (Arabic and English search). Only
     listed places (D2).
2. Unfinished trip is kept on the phone (see D4) and offered again
   ("Continue your trip?") when the wizard opens.
3. My trips (on the Post trip tab, under the "I'm Going" button): my
   upcoming, active and past trips, each with its status. Loading, empty and
   error states.
4. Trip details for my own trip: Edit, Cancel trip, Mark as done.
5. Edit a trip: same steps, filled in. Allowed while no request is accepted
   (Fact: requests come in Phase 5, so in Phase 4 every open trip can be
   edited). Departure cannot move into the past.
6. Cancel a trip (with confirmation). It disappears from search at once.
7. Mark as done: allowed once the trip has started (status active).
8. Trips end by themselves: the backend marks a trip expired after its
   return time. Expired, done and cancelled trips leave search.
9. Everything in Arabic RTL and English LTR, large text safe.

## 3. Trip statuses (SPEC 8)

Proposal: the first version of the trip state table. Only the backend
changes a status (golden rule). The app never writes `status`.

| From | To | Who / when |
|---|---|---|
| (new) | published | `publishTrip` callable |
| published | active | scheduled job, when `departureAt` is reached |
| published / active | cancelled | traveler, `cancelTrip` |
| active | completed | traveler, `completeTrip` |
| published / active | expired | scheduled job, when `expectedReturnAt` has passed |
| published (departure passed) | completed | traveler, `completeTrip` (job may lag 15 min) |
| published / active | cancelled | system, the traveler is suspended (stays cancelled if the suspension is lifted) |
| any | (document removed) | system, the traveler deletes the account |
| cancelled / completed / expired | (none) | final, no way back |

- Draft: kept on the device only (D4), so no server `draft` status is
  written. The enum value stays for later.
- Phase 5 adds: no new requests after expiry (SPEC 8) and no edit or cancel
  that breaks an accepted request. The table keeps room for that.
- Every allowed and blocked move gets a backend test.
- Every status move runs in a Firestore transaction that re-reads the
  current status first, so the scheduled job and a cancel cannot overwrite
  each other (tested together).

## 4. Backend (Cloud Functions, TypeScript, 2nd gen)

- All new callables use `callableOptions` (App Check) and get rate limits
  in `RATE_LIMITS` (Proposal: publish 10 a day, update 30 a day, cancel and
  complete 20 a day).
- `publishTrip` (callable): signed-in user with a profile, not suspended,
  and a phone number read on the server from Auth (never from the app); checks every field again (place exists, category matches the
  place, times in the future and in order, start area is a Qatar area,
  limits from D1, departure at most 30 days ahead, return at most 7 days
  after departure, notes without phone numbers, emails, links, `wa.me`,
  @handles or app names like WhatsApp (the same check on every free-text
  field); refuses
  `isInternational: true` while the flag is off (BLM-T-0042); refuses when
  the user already has the maximum open trips (D1). The open-trip count and
  the profile check run inside a transaction, so two calls at once cannot
  pass the cap and nothing is published while the account is being deleted. Writes
  `status: published`, `travelerSummary` from the profile, `category` and
  `destination.category` the same, `isSample: false`, server times.
- `updateTrip` (callable): owner only, not suspended; only published trips
  with no accepted request; strict list of allowed keys (like
  `parseCreateProfileInput`): `status`, `travelerId`, `travelerSummary`,
  `isSample`, `isInternational`, `createdAt` are refused (tested one by
  one); same checks as publish; writes `updatedAt`.
- `cancelTrip`, `completeTrip` (callables): owner only; follow the table.
- `tripLifecycle` (scheduled, every 15 minutes, time zone Asia/Qatar,
  Proposal): moves published to active and published/active to expired,
  in pages, one transaction per trip. Fact: on a real project scheduled
  functions use Cloud Scheduler and need the Blaze plan (owner decision,
  already listed).
  Assumption: the Functions emulator does not run schedules by itself, so
  the logic is a plain function with tests, plus a dev-only script
  (`npm --prefix functions run tick`) to run it on the emulators.
  Until a run, the app also hides trips whose return time has passed.
- `onUserProfileChanged` (Firestore trigger on `users/{uid}`): copies the new
  name, photo, rating and level onto the user's open trips (BLM-R-0010).
  When the user is suspended, the system cancels their open trips (and
  refuses cancel/complete/publish/update from a suspended user). Does nothing when the profile was deleted.
- Account deletion (existing `deleteMyAccount`): pages through the user's
  trips and deletes them (no requests exist yet, so no name stays behind),
  and removes other users' favorites that point to the user, in pages, not
  one batch (BLM-T-0041, BLM-R-0010).
- Guest copy of times (BLM-R-0011, D3): see section 6.
- Audit entry for every status change: tripId, from, to, actor type
  (owner or system) only. No names, no notes.
- Design record: docs/adr/0007-trip-lifecycle.md (state table, scheduler,
  transactions, guest copy, repository split).

## 5. Security rules

- `trips`: still no client writes (only functions). New: the owner can read
  their own trips in any status (`resource.data.travelerId ==
  request.auth.uid`, lists limited to 20, paged with a cursor). With D3,
  guests can no longer read `trips`.
- `trips_public`: get and list for everyone, status published/active,
  lists limited to 20, no writes.
- New indexes: trips `travelerId ASC, departureAt DESC` (My trips) and
  `status ASC, departureAt ASC` (scheduled job). The indexes test is updated.
- The 5 status-based trips indexes are copied to `trips_public`.
- Rules tests: owner reads own cancelled trip; others cannot; nobody writes;
  guests are refused on `trips` and allowed on `trips_public`.

## 6. Guest privacy of trip times (BLM-R-0011)

Fact: today a guest's app gets the exact times in the trip document and only
rounds them on screen. Firestore cannot hide single fields, so a real fix
needs a second place to read from.

Proposal (D3): the backend also keeps `trips_public/{tripId}` with the same
card fields but departure rounded down and return rounded up to the hour
(so the "still open" filter keeps working), and no notes, no exact
created/updated times. One trigger on `trips/{id}` is the only writer: it
copies a published/active trip and deletes the copy for any other status
or when the trip is removed,
so the copy never drifts. Guests read only `trips_public`; signed-in users
read `trips`. A provider that watches the sign-in state picks the
collection (can be swapped in tests). Fields go in docs/data-model.md. Rules:
guests lose read access to `trips`. This changes deployed-to-be rules and
the Phase 3 read path, so it needs the owner's OK.

## 7. App changes

- Data: a new `MyTripsRepository` (publish, update, cancel, complete, my
  trips) calls the callables, kept apart from the discovery reads.
  `SampleTripRepository` stays only for tests; the publish MOCK note goes.
- Routes: `/post/my-trips` and `/trips/:id/edit`. Edit loads the trip by id
  (works from a deep link); a user who is not the owner goes back to the
  trip details, with no redirect loop.
- Wizard: real publish with a progress state and clear errors (no
  connection, limit reached, phone needed); edit mode; draft on device,
  stored per user, cleared on sign-out and account deletion, never logged.
- Map: group pins that overlap (simple grid grouping, no package), tap a
  group to see its trips (BLM-T-0046).
- Sign-out when the account no longer exists (invalid or revoked refresh
  token): sign out, show a short message, go to Home (BLM-T-0045).
- "Sample data" banner on Favorites and the traveler header, through
  `PublicProfile.isSample` (BLM-T-0040). Proposal: yes (owner had not
  answered).
- Clean-up: move `SessionStatus` to its own file, rename `AppFailure` items
  (BLM-T-0031).
- About 60 new Arabic and English strings (Assumption, counted at build).

## 8. Tests

- Backend (emulators): publish happy path and each refusal (no phone,
  international, bad place, past time, return before departure, limits,
  open-trip limit, rate limit, contact info in notes); update, cancel,
  complete per table; every blocked move; scheduled job (active, expired,
  batch, idempotent); profile trigger; deletion cleanup; rules tests;
  indexes list.
- App: repository and controller unit tests; wizard publish/edit widget
  tests (English and Arabic); My trips states; cancel confirmation; pin
  grouping; sign-out on invalid token; banner on Favorites.
- e2e (client SDK against emulators): publish, then the trip shows in
  search; cancel, then it is gone; guest reads `trips_public` only (if D3).
- BLM-T-0043 test gaps from Phase 3.
- Owner check on the PC emulator and Android phone (checklist at the end of
  the build).

## 9. Decisions for the owner

- D1 Form limits (Proposal, becomes a business rule): 1-10 requests per
  trip, 1-50 kg, fee 0-1000 QAR, notes up to 300 characters, at most 5 open
  trips per person, departure at most 30 days ahead, return at most 7 days
  after departure, at most 10 new trips a day.
- D2 Places (Proposal): only places on the list for now. A typed place has
  no map point and could be a home address. Later (Phase 9): users suggest
  a place and an admin approves it. Alternative: allow a typed place name
  now (no map pin, text checked). Not recommended by the company.
- D3 Guest privacy (Proposal): guests read a backend copy with rounded times
  (section 6). Alternative: keep rounding on screen only (risk stays open).
- D4 Unfinished trip (Proposal): saved on the phone only, not on the server.

## 10. Out of scope (later phases)

Requests and fee offers (5), chat (6), orders (7), notifications about trips
(8), admin moderation of trips and places (9), Google Places and Google Maps
(need a paid key and the owner's OK), international trips (legal review).

## 11. Company plan review

| Reviewer | Verdict v1 | Applied in v2 |
|---|---|---|
| flutter-architect | CHANGES REQUESTED (4 major, 5 minor) | single trigger writes `trips_public`; fields, rules, indexes, rounding; D2 now list only; ADR 0007; transactions; state table rows; repository split + provider; routes; My trips rule and indexes |
| mobile-security-specialist | CHANGES REQUESTED (4 high, 5 medium, 2 low) | transactions for cap and status; allowed-key list; suspended users; deletion in pages, trips deleted; phone from Auth; rate limits; link/handle check; 30-day / 7-day limits; rules for owner and `trips_public`; draft per user; audit without personal data. Recommends D3 |

Round 2 (v2): flutter-architect APPROVE, mobile-security-specialist
APPROVE. Their small notes are applied above; the exact `trips_public`
field list goes into docs/data-model.md as the first build step.
