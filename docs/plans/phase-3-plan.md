# Phase 3 plan: home screen and trip discovery

- Status: DRAFT v3 (company plan review findings applied, see section 12),
  waiting for the owner's OK. Nothing is built yet.
- Date: 15 Dec 2026
- Board: BLM-T-0032 (plan). Build tasks BLM-T-0033 onwards start only
  after the OK.
- Spec sections (SPEC 29 phase map): 7 (home), 9 (discovery), 19 (maps,
  discovery part only), 22-A (favorite travelers), 22-B (favorite
  destinations), 22-F (traveler availability), 22-G (simple recommendations).
- Exit check (Fact, from SPEC 29): list and map views, filters, search,
  pagination on sample data; no exact location shown publicly.
- Staff: product-manager + business-analyst (plan), firebase-backend-engineer
  (trips read model, rules, indexes, seed), senior-flutter-developer (data
  layer, search state, pagination), flutter-ui-developer (screens),
  mobile-integrations-specialist (map approach), mobile-performance-engineer
  (list and pagination), mobile-qa-automation-engineer (test plan).
  Checkers: flutter-architect, mobile-security-specialist,
  code-review-specialist, mobile-product-designer,
  mobile-qa-automation-engineer.

Labels: **Fact** = checked in the spec, repo or an official source.
**Assumption** = believed true, to be checked during the build.
**Proposal** = our recommendation, needs the owner's OK.

## 1. Cost and safety

- Fact: everything runs on the Firebase Emulator Suite, project
  `demo-bilmarra`. No real project, no Blaze plan, no cost.
- Fact: Google Maps SDK for Android/iOS needs a Google Cloud project with
  billing turned on and an API key
  (developers.google.com/maps/documentation/android-sdk/usage-and-billing).
  That is an external account and a paid key, so it needs the owner (D2).
- Fact: no deploy, no store upload, no new external account in this phase.
- Fact: no payment or money feature. The fee filter only filters the
  "minimum service fee" that the traveler typed (information only, QAR).

## 2. What the user will be able to do

1. Home (SPEC 7): logo, current area, notification icon (still "Coming
   soon", Phase 8), avatar, "Where are you going today?", search bar,
   9 categories, and these sections:
   - For you (22-G, simple rules, see section 6)
   - Trips near you (same or neighbour area as the user's chosen area)
   - Happening today
   - Popular destinations (places with the most open trips)
   - Recently posted
   - International travelers: hidden while the feature flag is off (SPEC 20).
2. Search (screen 8) and Search results (screen 9):
   - Search places by name in Arabic or English (destination search, e.g.
     "Villaggio" shows trips to Villaggio Mall).
   - Filters: category, start area (city), date (today / tomorrow / pick a
     day), time of day (morning / afternoon / evening / night), minimum
     traveler rating, verified travelers only, fee range (QAR), only trips
     still accepting requests.
   - Sort: ending soonest, newest, lowest fee, highest rating, nearest (by area).
   - Recent searches kept on the device only (max 10, clear button).
3. Trips tab: the same results with list view and map view, pull to refresh,
   load more while scrolling (pages of 20).
4. Trip details (screen 10, SPEC 9): destination, approximate start area,
   departure and expected return time, traveler card (name, photo, rating,
   badge), available capacity, delivery methods, minimum fee (information
   only), notes, availability (22-F), save destination, follow traveler,
   report trip (through a backend function, kept for Phase 9 moderation),
   and the
   "Ask Them to Bring It" button. The button opens "Coming in the next
   update" until Phase 5 builds requests. It still asks to sign in first.
5. Traveler public profile (signed-in users): name, photo, badge, rating,
   member since, upcoming trips, follow button. No phone, email or exact
   location. Guests see a placeholder avatar and are asked to sign in;
   profile photos stay readable by signed-in users only (as today).
6. Favorites (screen 22, 22-A and 22-B): followed travelers and saved
   destinations, in Profile. Signed-in users only.
7. Availability (22-F): every card and details page shows "Accepting
   requests", "Full" or "Closed" (closed = not published/active, or the
   expected return time has passed).

## 3. Screens and states

Every screen: loading, empty, error (with retry), Arabic RTL and English
LTR, large text (200 %), screen-reader labels, start/end layout only.

| Screen | New / changed |
|---|---|
| Home | Changed: real sections, "For you", area chooser in the header |
| Search | New: search field, recent searches, place suggestions, categories |
| Search results / Trips tab | Changed: filter sheet, sort menu, list / map switch, pagination, filter chips with "clear all" |
| Map view | New: see decision D2 |
| Trip details | New (route `/trips/:tripId`, also works as a deep-link path later) |
| Traveler profile | New (route `/travelers/:uid`) |
| Favorites | New (Profile > Favorites, two tabs) |

Routing fix (Fact: `lib/core/routing/app_routes.dart` matches exact paths
only): the sign-in guard and "return after sign-in" will match route
patterns (`/travelers/:uid`, `/profile/favorites`, `/trips/:tripId`), with
redirect tests. After signing in from "Ask Them to Bring It" the user comes
back to the same trip.

Backlog items placed in Phase 3: BLM-T-0016 (shrink "I'm Going" button while
scrolling) and BLM-T-0031 (move SessionStatus, AppFailure naming).

## 4. Data and backend (emulator only)

### Trips read model (Proposal, decision D1)
- The app reads `trips` from the Firestore emulator. A seed script
  (`npm --prefix functions run seed`, already exists, extended) writes about
  40 sample trips and 10 sample travelers. Every seeded doc has
  `isSample: true` and the app shows the "Sample data" banner for them.
- Publishing a trip is Phase 4. Until then the "I'm Going" wizard keeps its
  in-memory sample publish (labelled), and a trip published there shows only
  on that device.
- `trips` fields as in docs/data-model.md, plus (Proposal):
  - `travelerSummary`: name, photo path, rating, rating count, level only
    (no phone, email, bio or city; checked by a test). Copied by the seed
    now; Phase 4 adds a backend trigger that refreshes it when the profile
    changes, and hides the trips of deleted or suspended accounts.
  - Text shown to guests (notes, place names) passes the existing
    contact-detail check (`hasContactInfo`), with a test.
  - `startArea.id` only. No geopoint, no geohash below area level.
- Destinations (`places` collection, read-only, seeded): id, names ar/en,
  category, area id, public map point of the place itself (a mall, not a
  person). Real Google Places search stays off until the owner approves
  a key.

### Queries and indexes
- Base query: `status in [published, active]`, `expectedReturnAt >= now`
  (so trips already on the way still show), order by `expectedReturnAt`,
  page size 20, cursor pagination. The cursor is an app type, not a
  Firestore object, so screens do not depend on Firestore.
- Search text: the places list is small, so it is searched on the device
  (Arabic letter normalisation, partial words, ar + en). The trip query then
  uses `destination.placeId in [...]`, at most 15 ids per query, because
  `status in [2 values]` times the place ids must stay within Firestore's
  30-disjunction limit. More matches are split into chunks and merged
  (with a test).
- Note (after the build): docs/adr/0006-trip-search-and-paging.md
  replaces the sort and index details below. Built: "ending soonest" is
  shown by expected return time (same as the server); the category index
  uses top-level `category`; no favorites index; an extra
  status + createdAt desc index for Home "recently posted".
- One server filter only: place ids, or category, or start area. The
  other two then run on the device.
  Rating, verified, fee, time-of-day and "accepting" run on the device.
  Automatic "load more" is capped at 3 fetches per user action.
- Sort: "ending soonest" pages from the server (by expected return); each
  page is shown by departure time, and the label says the order is
  approximate. Other sorts (newest, lowest fee,
  highest rating, nearest) sort a capped window of up to 100 trips, and
  the screen says so. Assumption: fine for launch volume in Qatar;
  revisit in Phase 10 with real numbers.
- Home sections use their own small queries, not the Trips tab state.
- ADR 0006 records this search and paging approach and the exact
  composite indexes, written before the build starts:
  - trips: status ASC, expectedReturnAt ASC
  - trips: status ASC, destination.placeId ASC, expectedReturnAt ASC
  - trips: status ASC, destination.category ASC, expectedReturnAt ASC
  - trips: status ASC, startArea.id ASC, expectedReturnAt ASC
  - trips: travelerId ASC, status ASC, expectedReturnAt ASC (traveler profile)
  - favorites: uid ASC, type ASC, createdAt DESC
- Fact: Firestore allows up to 10 range/inequality fields per query, but
  each one adds index reads and cost
  (firebase.google.com/docs/firestore/query-data/multiple-range-fields).
  We keep one range field (expectedReturnAt) to keep reads low.
- Indexes added to `firestore.indexes.json` for each query shape above.

### Security rules (with rules tests)
- `trips`: read when status is published or active, for everyone,
  including guests (Phase 2 decision D2: browse without an account).
  Lists must filter by status and ask for 20 or fewer
  (`request.query.limit <= 20`) to slow down scraping. No client writes
  (Phase 4 adds a callable function).
- App Check will be enforced for Firestore in real projects (SPEC 27);
  debug provider in dev only. Nothing to switch on in the emulator.
- `places`: read for everyone, no client writes.
- `users/{uid}` (traveler profile): signed-in users only, as today. Guests
  see the traveler summary on the trip, then are asked to sign in to open
  the full profile.
- `favorites`: doc id `{uid}_{type}_{targetId}`, type `traveler` or
  `destination`, read and list by the owner only. Written only by a
  callable `setFavorite` (rate-limited, App Check, target must exist,
  max 100 per user kept by a server counter, since rules cannot count).
- `reports` (trip reports only in this phase): no client read or write.
  Created only by a callable `reportContent`: rate limit, reporter from
  the sign-in, target must exist, reason from a fixed list plus optional
  300-character note, doc id `{uid}_trip_{tripId}` (one report per trip
  per user).
- Tests: guest read allowed for published, denied for draft/cancelled;
  guest list without the status filter or with more than 20 denied;
  every client write to `trips`, `places`, `favorites`, `reports` denied;
  favorites owner-only read; callables: limit, duplicate, missing target,
  signed-out.

## 5. Location privacy (SPEC 19, golden rule)
- Fact: a trip stores only an area (municipality) and the public place.
  The traveler's home, live location or exact start point is never stored
  in `trips`.
- Proposal (D3): "near you" uses an area the user picks (default: profile
  city, or Doha for guests). No GPS permission in Phase 3. Device location
  can come later, rounded to an area, only with the owner's OK.
- Distance shown as "about N km" between area centre and place, rounded
  to whole km.
- Proposal (D4): guests see departure and return time rounded to the hour
  ("about 5 PM"), signed-in users see the exact time. Fact: in Phase 3 this
  is screen-only, because a guest can still read the full trip document.
  The real fix is a rounded public copy for guests, written by the backend
  when trips are published (Phase 4). Recorded as board risk BLM-R-0011.
- Recent searches stay on the device, are cleared on sign-out and account
  deletion, and are never sent to Analytics.

## 6. Simple recommendations (22-G)
Rule-based, on the device, no tracking sent anywhere:
score = saved destination (+3), followed traveler (+3), same area (+2),
category the user searched recently (+1), departs within 24 h (+1).
Show the top 10 accepting trips. Explained in the UI as "Based on your
saved places and searches".

## 7. Code structure (flutter-architect to check)
- `lib/features/trips/`: `data/firestore_trip_repository.dart`,
  `domain/trip_query.dart` (filters + sort), `application/trip_search_controller.dart`
  (paged state), `presentation/search/`, `presentation/details/`,
  `presentation/map/`.
- `lib/features/favorites/` (data, application, presentation).
- `lib/features/travelers/` (public profile).
- `TripRepository` gains `watchTrip(id)`, `searchTrips(query, cursor)`;
  the sample repository stays for widget tests only. One provider chooses
  Firestore or sample, overridable in tests.
- `TripQuery` has value equality, so the paged controller can be a
  Riverpod family keyed on it.
- Recent searches go behind a small repository interface.
- New packages: none planned for list views. Map: see D2.

## 8. Tests (mobile-qa-automation-engineer to check)
- Unit: query builder, client filters, sort, recommendation scores,
  availability state, distance rounding, recent searches limit.
- Widget: home sections, search, filter sheet, results empty/error,
  pagination "load more", details page, favorites, map view;
  each in Arabic RTL and English LTR, one at 200 % text.
- Rules: section 4 list.
- Emulator e2e: seeded trips load, paginate without duplicates, guest
  can read a trip, guest cannot favorite.
- Owner device check on Sami's PC (Android emulator): one short click path.

## 9. Decisions for the owner
| # | Question | Proposal |
|---|---|---|
| D1 | Where do trips come from in Phase 3? | Firestore emulator with seeded sample trips (real queries, rules and paging). The wizard still saves in memory until Phase 4. |
| D2 | Map view | A simple built-in map of Qatar areas and places, no external service, no key, no cost, labelled "Simple map". Real Google Maps later, when you approve a Google Cloud billing account and key. |
| D3 | "Near you" | Use the area the user picks. No GPS permission now. |
| D4 | Trip times for guests | Rounded to the hour on screen now; a rounded guest copy on the backend in Phase 4. |
| Carry-over | Arabic name for traveler mode | Keep "مسافر" for now. Designer suggests "موصّل". Your choice. |

## 10. Out of scope (later phases)
Publishing and editing real trips and trip expiry (4), requests and offers
(5), chat (6), orders and meeting points (7), trip alerts and notifications
(8, 22-C), moderation of reports (9), real Google Maps / Places (owner OK).

## 11. Exit check for this phase
- List and map views, filters, search, sort and pagination work on the
  seeded emulator data, in Arabic and English.
- No exact location, phone or email in any trip, place or traveler screen
  (rules test + widget test).
- Format, analyze (0 issues), all tests pass, with real output.
- Company review: all reviewers APPROVE; owner device check passes.

## 12. Company plan review (v1 to v2)
| Reviewer | Verdict on v1 | Applied in v2 |
|---|---|---|
| flutter-architect | CHANGES REQUESTED (5 major, 5 minor) | Query on expectedReturnAt; capped sort window and load-more; route-pattern guard; opaque cursor and TripQuery equality; favorites via callable; reports callable only; on-device place search with placeId in; one repository provider; data-model + ADR 0006 to update |
| mobile-security-specialist | CHANGES REQUESTED (4 major, 5 minor) | Reports callable only, one per trip; favorites via callable with server counter; list limit 20 + status filter in rules, App Check noted; guest avatar placeholder (no Storage change); summary field test, contact check on notes, recent searches cleared, guest time rounding (D4) |

Data-model update (in the build): trips readable by guests, remove
`approxGeohash`, add `places`, reports read = none, new indexes.

Round 2 (v2 to v3): flutter-architect CHANGES REQUESTED (1 major: 30
disjunction limit; 4 minor), mobile-security-specialist CHANGES REQUESTED
(D4 is screen-only; 2 minor). All applied in v3 (final check: both APPROVE; 2 small text fixes made): placeId chunks of 15,
range field text, "ending soonest" label, table layout, index list,
D4 made honest with risk BLM-R-0011, stale summary risk BLM-R-0010.
