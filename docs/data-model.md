# Firestore data model

Status: users, user_private, saved_locations and app_settings are final for
Phase 2 (rules + rules tests in functions/test). Other rows are drafts,
finalised in the phase that adds them. Nothing is deployed.

Conventions:
- IDs are Firestore auto IDs unless noted. Times use `serverTimestamp()`.
- Every document has `createdAt`, `updatedAt` (server time).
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
| trips | Published trips | travelerId, travelerSummary (denormalised), destination{placeId, name{ar,en}, category}, startArea{id, name{ar,en}}, approxGeohash (area level only), departureAt, expectedReturnAt, deliveryMethods[], capacity{maxRequests, smallItemsOnly, noFragile, maxWeightKg}, minServiceFeeQar, acceptedRequests (server only), status (server only), isInternational=false, notes | via callable function (publish, edit before commitments) | signed-in users (published/active only) | 4 |
| trip_requests | Item requests on a trip | tripId, customerId, travelerId, item{name, description, quantity, brand, url, imagePath, altAllowed}, estimatedPriceQar, maxBudgetQar, status (server only). Offers live in the subcollection below. | create own; status via functions | customer + traveler of the trip | 5 |
| trip_requests/{id}/offers | Fee negotiation history | byUid, feeQar, expiresAt, status (server only) | create own offer via function | the two parties | 5 |
| orders | Accepted request → order | requestId, tripId, customerId, travelerId, agreedFeeQar (server only), status (server only), deliveryCodeHash, codeExpiresAt, codeAttempts, disputeWindowEndsAt (all server only) | none (functions only) | the two parties + admin | 7 |
| order_events | Audit of every status move | orderId, from, to, byUid, at, reason | none | the two parties + admin | 7 |
| conversations | One per request/order | requestId, participantIds[2], lastMessageAt, unread{uid: n}, phoneShared{uid: bool} | limited (read receipts) | participants only | 6 |
| conversations/{id}/messages | Chat messages | senderId, type(text/image/receipt/phone), text, imagePath, createdAt, readBy[] | create own | participants only | 6 |
| reviews | Two-way ratings | orderId, fromUid, toUid, role, scores{communication, reliability, timeliness, overall}, text | create once per order via function | signed-in users | 8 |
| notifications | In-app inbox | uid, type, params, read | mark read only | owner only | 8 |
| disputes | Order disputes | orderId, openedBy, reason, status (server only), resolution | create own | parties + admin | 7/9 |
| reports | Abuse reports (user, chat, trip) | reporterId, targetType, targetId, reason, status (server only) | create own | reporter + admin | 6/9 |
| favorites | Followed travelers / saved destinations | uid, type(traveler/destination), targetId | own | owner only | 3 |
| saved_locations | Saved delivery spots (22-J). Doc id `{uid}_{0-9}` (max 10, enforced in rules) | uid, label (1-40), areaId (Qatar municipality id), details (0-200, optional; exact map point added in Phase 3), createdAt, updatedAt | own | owner only | 2 |
| app_settings | Doc `public`: policy versions, feature flags, limits | policyVersions{terms, privacy, guidelines}, internationalTripsEnabled=false, restrictedCategoriesEnabled=false | none | everyone (read) | 2 |
| rate_limits | Per-user call counters (doc id = uid) | {action: {count, startedAt}} | none | none (server only) | 2 |
| account_deletions | Deletion audit, no personal data | deletedAt, method | none | none (server only) | 2 |
| admin_audit_logs | Every admin change | adminUid, action, target, before, after, at | none | admins only | 9 |

## Planned composite indexes (firestore.indexes.json, Phase 2-4)
- saved_locations: uid ASC, createdAt DESC (Phase 2)
- trips: status ASC, departureAt ASC
- trips: status ASC, destination.category ASC, departureAt ASC
- trips: status ASC, destination.placeId ASC, departureAt ASC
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
