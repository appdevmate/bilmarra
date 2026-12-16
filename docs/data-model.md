# Firestore data model

Status: users, user_private, saved_locations and app_settings are final for
Phase 2; trips (read side), places, favorites, favorite_counts and reports
are final for Phase 3; trips (write side), trips_public and audit_log are
final for Phase 4 (rules + rules tests in functions/test). Other rows are drafts,
finalised in the phase that adds them. Nothing is deployed.

Conventions:
- IDs are Firestore auto IDs unless noted. Times use `serverTimestamp()`.
- Every document has `createdAt`, `updatedAt` (server time). Exceptions:
  `places` (static catalog), `favorite_counts` and `rate_limits` (counters).
- "Server only" = written only by Cloud Functions (Admin SDK). Rules deny
  client writes to these fields.
- Money fields are whole QAR, information only. No payment data is stored.
- Public documents never hold exact location, phone or email.
- Roles (admin, moderator) are Firebase Auth custom claims, set only by a
  Cloud Function or an owner-run admin script. They are never stored in a
  document the client can write. Customer/traveler is a view mode, not a role.

| Collection | Purpose | Key fields | Client can write | Read access | Phase |
|---|---|---|---|---|---|
| users | Public profile | displayName, photoPath (= users/{uid}/avatar.jpg), city, bio, ratingAvg (server only), ratingCount (server only), verificationLevel (server only), completedOrders (server only), isSuspended (server only) | own doc (displayName, photoPath, city, bio only) | signed-in users | 2 |
| user_private | Private profile (doc id = uid) | email, phone, country (server only, from Auth / createProfile), preferredLanguage, acceptedPolicies[{type, version, acceptedAt}] (server only, append-only), ageConfirmed18 (server only), fcmTokens[] (Phase 8) | own doc: preferredLanguage only | owner only (admins via functions) | 2 |
| traveler_verifications | Level 2 identity checks | uid, provider, providerRef, status (server only), reviewedBy, reviewedAt. No document images. | create request only | owner + admin | 9 |
| trips | Published trips | travelerId, travelerSummary{displayName, photoPath, ratingAvg, ratingCount, verificationLevel} (denormalised, server only), destination{placeId, name{ar,en}, category, areaId, areaName{ar,en}, point (the public place, GeoPoint)}, category (top level, copy of destination.category; Phase 4 publish must write both the same), startArea{id, name{ar,en}}, departureAt, expectedReturnAt, deliveryMethods[], capacity{maxRequests, smallItemsOnly, noFragile, maxWeightKg}, minServiceFeeQar, acceptedRequests (server only), status (server only), isInternational=false, isSample, notes, createdAt, updatedAt | none (callables publishTrip, updateTrip, cancelTrip, completeTrip; status moves also by the tripLifecycle job) | signed-in users: get and list for status published/active (lists filter on those statuses, at most 20); the owner can read all own trips in any status. Guests: no access (they read trips_public) | 3 read / 4 write |
| trips_public | Guest copy of a visible trip (doc id = trip id). Written only by the onTripWritten trigger, removed when the trip leaves published/active | travelerId, travelerSummary, destination, category, startArea, deliveryMethods, capacity, minServiceFeeQar, acceptedRequests, status, isInternational, isSample; departureAt rounded down and expectedReturnAt rounded up to the hour; createdAt rounded down; timesRounded=true. No notes, no updatedAt. The tripLifecycle job also removes stale copies | none | everyone incl. guests: get and list for status published/active, at most 20 | 4 |
| places | Destination catalog (public places only) | name{ar,en}, category, areaId, areaName{ar,en}, point (GeoPoint), isSample | none | everyone; lists at most 100 | 3 |
| trip_requests | Item requests on a trip | tripId, customerId, travelerId, item{name, description, quantity, brand, url, imagePath, altAllowed}, estimatedPriceQar, maxBudgetQar, status (server only). Offers live in the subcollection below. | create own; status via functions | customer + traveler of the trip | 5 |
| trip_requests/{id}/offers | Fee negotiation history | byUid, feeQar, expiresAt, status (server only) | create own offer via function | the two parties | 5 |
| orders | Accepted request → order | requestId, tripId, customerId, travelerId, agreedFeeQar (server only), status (server only), deliveryCodeHash, codeExpiresAt, codeAttempts, disputeWindowEndsAt (all server only) | none (functions only) | the two parties + admin | 7 |
| order_events | Audit of every status move | orderId, from, to, byUid, at, reason | none | the two parties + admin | 7 |
| conversations | One per request/order | requestId, participantIds[2], lastMessageAt, unread{uid: n}, phoneShared{uid: bool} | limited (read receipts) | participants only | 6 |
| conversations/{id}/messages | Chat messages | senderId, type(text/image/receipt/phone), text, imagePath, createdAt, readBy[] | create own | participants only | 6 |
| reviews | Two-way ratings | orderId, fromUid, toUid, role, scores{communication, reliability, timeliness, overall}, text | create once per order via function | signed-in users | 8 |
| notifications | In-app inbox | uid, type, params, read | mark read only | owner only | 8 |
| disputes | Order disputes | orderId, openedBy, reason, status (server only), resolution | create own | parties + admin | 7/9 |
| reports | Abuse reports (Phase 3: trips; later users, chats). Doc id `{uid}_trip_{tripId}` (one per user per trip) | reporterId, targetType, targetId, reason (prohibited_item/scam/contact_info/offensive/other), note (0-300), status (server only), createdAt | none (only the `reportContent` callable) | none from the app (admin via functions, Phase 9) | 3/9 |
| favorites | Followed travelers / saved destinations. Doc id `{uid}_{type}_{targetId}` | uid, type(traveler/destination), targetId, createdAt, updatedAt | none (only the `setFavorite` callable) | owner only (query must filter uid == own uid) | 3 |
| favorite_counts | Per-user favorites counter (doc id = uid), max 100 | count | none | none (server only) | 3 |
| saved_locations | Saved delivery spots (22-J). Doc id `{uid}_{0-9}` (max 10, enforced in rules) | uid, label (1-40), areaId (Qatar municipality id), details (0-200, optional; exact map point added in Phase 3), createdAt, updatedAt | own | owner only | 2 |
| app_settings | Doc `public`: policy versions, feature flags, limits | policyVersions{terms, privacy, guidelines}, internationalTripsEnabled=false, restrictedCategoriesEnabled=false | none | everyone (read) | 2 |
| rate_limits | Per-user call counters (doc id = uid) | {action: {count, startedAt}} | none | none (server only) | 2 |
| audit_log | Trip status moves, no personal data | type=trip_status, tripId, from, to, actor (owner or system), at | none | none (server only; admin view Phase 9) | 4 |
| account_deletions | Deletion audit, no personal data | deletedAt, method | none | none (server only) | 2 |
| admin_audit_logs | Every admin change | adminUid, action, target, before, after, at | none | admins only | 9 |

## Composite indexes (firestore.indexes.json; checked by functions/test/indexes.test.ts)
- saved_locations: uid ASC, createdAt DESC (Phase 2)
- trips: status ASC, expectedReturnAt ASC (Phase 3)
- trips: status ASC, createdAt DESC (Phase 3, Home "recently posted")
- trips: status ASC, destination.placeId ASC, expectedReturnAt ASC (Phase 3)
- trips: status ASC, category ASC, expectedReturnAt ASC (Phase 3)
- trips: status ASC, startArea.id ASC, expectedReturnAt ASC (Phase 3)
- trips: travelerId ASC, status ASC, expectedReturnAt ASC (Phase 3)
- trips_public: the same 5 status-based indexes as trips (Phase 4)
- trips: travelerId ASC, departureAt DESC (Phase 4, My trips)
- trips: status ASC, departureAt ASC (Phase 4, tripLifecycle job)
Planned:
- trip_requests: travelerId ASC, status ASC, createdAt DESC
- trip_requests: customerId ASC, createdAt DESC
- orders: customerId ASC, updatedAt DESC / travelerId ASC, updatedAt DESC

## Phase 1 note
The app uses in-memory sample data (MOCK) that mirrors the `trips` shape.
Model: lib/features/trips/domain/trip.dart.

## Phase 2 notes
- Built 15 Dec 2026 from plan v2 (docs/plans/phase-2-plan.md). Design: ADR 0005.
- `users.city` and `saved_locations.areaId` use Qatar municipality ids:
  doha, al_rayyan, al_wakrah, al_khor, al_shamal, umm_salal, al_daayen,
  al_shahaniya (firestore.rules `isArea`, functions/src/config.ts,
  lib/features/profile/domain/qatar_area.dart).
- `users` never holds email or phone; public text with phone/email patterns
  is refused by rules and functions.
- View mode (customer/traveler) stays on the device.

## Phase 3 notes
- Built 15 Dec 2026 from plan v3 (docs/plans/phase-3-plan.md). Search and
  paging design: ADR 0006.
- `approxGeohash` was dropped: distances use the public place point and the
  centre of the user's chosen area (no GPS, decision D3).
- Guests see trip times rounded to the hour on screen only; the document
  still holds exact times (risk BLM-R-0011; Phase 4 adds a rounded public
  copy).
- `travelerSummary` on trips can go stale when a profile changes or is
  deleted (risk BLM-R-0010; Phase 4 trigger).
- Account deletion removes the user's favorites and favorite_counts. Other
  users' favorites pointing to the deleted user stay (the app shows "not
  available"); cleanup with the BLM-R-0010 trigger.
- International trips are hidden by the app; the rules do not check
  `isInternational` (Phase 4 publish callable refuses them while the flag
  is off).

## Phase 4 notes
- Built 16 Dec 2026 from plan v2 (docs/plans/phase-4-plan.md). Trip
  lifecycle design: ADR 0007.
- Trip states: published, active, completed, cancelled, expired. Only
  callables and the scheduled job change them; every move is written to
  audit_log.
- Limits (owner decision D1): 1-10 requests, 1-50 kg, fee 0-1000 QAR,
  notes 0-300, max 5 open trips, departure at most 30 days ahead, return at
  most 7 days after departure, at most 10 new trips a day.
- `travelerSummary` is refreshed by onUserProfileWritten (closes
  BLM-R-0010). A suspended traveler's open trips are cancelled.
- Account deletion removes the user's trips, trips_public copies and other
  users' favorites that follow them.
- Guests read only trips_public with rounded times (closes BLM-R-0011).
