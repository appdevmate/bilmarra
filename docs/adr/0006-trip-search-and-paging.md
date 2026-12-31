# ADR 0006: Trip search, filters and paging (Phase 3)

- Changed by ADR 0015 (Phase 10): who reads `trips` and `trips_public`.
- Changed in Phase 10 (BLM-T-0044, numbers in docs/performance.md): category
  and start area run on the server together (one more index), and "tomorrow"
  starts reading at trips that end tomorrow. When the first three pages have
  nothing that fits, the screen says that there are more trips instead of
  "No trips match". No paid search service.
- Status: Accepted for Phase 3 (owner approved plan v3 on 15 Dec 2026;
  company review results in docs/PROGRESS.md)
- Plan: docs/plans/phase-3-plan.md (decisions D1-D4)

## Context
Firestore has no full-text search, allows at most 30 disjunctions per
query, and needs a composite index for each mix of filters and order. The
rules cap trip lists at 20 documents (anti-scraping). The launch catalog is
small (Qatar, tens of places, hundreds of trips), and there is no paid
search service (no Algolia; owner rule: no new paid services without OK).

## Decision

### A few server filters, the rest on the device
- Every trips query: `status in [published, active]`,
  `expectedReturnAt >= now`, `orderBy(expectedReturnAt)`, `limit(20)`.
- On the server (`TripServerFilter.from`), either place ids alone (search
  text matched on the device against the places catalog, Arabic normalised:
  `PlaceSearch`), or category and start area, one or both (Phase 10).
- "Tomorrow" starts at `expectedReturnAt >= start of tomorrow` (Phase 10).
- Every other filter (day, time of day, rating, verified, fee range,
  accepting only, and category or area beside a search text) runs on the
  device (`TripQuery.matches`).

### Paging
- "Ending soonest" is the server order (`expectedReturnAt`), so it pages
  from the server with an opaque `TripCursor`. Device filters can empty a
  page, so one user action fetches at most 3 pages
  (`TripSearchController.maxFetchesPerAction`).
- Other sorts (newest, nearest, lowest fee, best rated) load a window of up
  to 100 trips (5 pages), then sort on the device. The screen says when the
  window is capped.
- The screen label for the default sort is "Ending soonest" (matches the
  server order), not "departure time".

### More than 15 matching places
- 2 statuses x 15 ids = 30 disjunctions, Firestore's limit, so place ids go
  in chunks of 15, at most 30 ids (2 queries). Each chunk is ordered by
  `expectedReturnAt` then document id; the pages are merged in that order
  (`mergeSortedChunks`, pure, unit tested) and the cursor keeps each
  chunk's own position, so paging continues without gaps or duplicates.
- If more than 30 places match, the first 30 are searched and the screen
  says "type more to narrow it down" (`TripSearchState.placesCapped`).

### Home
- Home runs three small queries together (not the Trips tab state): ending
  soonest, recently posted (`orderBy(createdAt desc)`, the "not over yet"
  check on the device), and trips from the chosen area. Sections (for you,
  near you, today, popular, recent) are computed from these on the device.
  It reloads on sign-in/out, when the area changes, and when the source
  changes (phone confirmed, profile made, suspension).

### Recommendations
- Rule-based, on the device (`Recommendations.forYou`): saved places,
  followed travelers, the chosen area and recent search categories. No
  data leaves the device; no ML service.

### Composite indexes (firestore.indexes.json)
- trips: status, expectedReturnAt
- trips: status, createdAt desc
- trips: status, destination.placeId, expectedReturnAt
- trips: status, category, expectedReturnAt (top-level `category`, copied
  from the destination so the index stays simple)
- trips: status, startArea.id, expectedReturnAt
- trips: status, category, startArea.id, expectedReturnAt (Phase 10)
- trips: travelerId, status, expectedReturnAt
- trips_public: the same seven
- `functions/test/indexes.test.ts` checks this list, because the emulator
  never enforces indexes. A real project still needs a check after deploy.

### Packages
- No new packages in Phase 3 (the map is a built-in CustomPaint outline;
  Google Maps waits for the owner, decision D2).

## Consequences
- Good: no cost, no new service, works with the rules' 20-document cap,
  privacy-friendly (search history and recommendations stay on the device).
- Limits: device filters can make a page look short; non-default sorts see
  only the first 100 trips; a search matching more than 30 places is cut.
  All are shown to the user. Revisit with a search service when the catalog
  grows (tracked on the board).
