# Firestore data model

Status: users, user_private, saved_locations and app_settings are final for
Phase 2; trips (read side), places, favorites, favorite_counts and reports
are final for Phase 3; trips (write side), trips_public and audit_log are
final for Phase 4; trip_requests and offers are final for Phase 5;
conversations, messages, shared_phones, chat_state and blocks are final for
Phase 6; orders, events, order_secrets and disputes are final for Phase 7;
reviews, notifications and the server-only collections of Phase 8, and the
Phase 9 collections (account_status, sanctions, support, moderation, admin
log, identity check, evidence files) are final; rejoin_blocks is final for
Phase 10
(rules + rules tests in functions/test). Other rows are drafts,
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
| users | Public profile | displayName, photoPath (= users/{uid}/avatar.jpg), city, bio, ratingAvg (server only), ratingCount (server only), verificationLevel (server only), completedOrders (server only); Phase 8, server only: customerRatingAvg, customerRatingCount, isTrustedTraveler | none since Phase 10 (callables createProfile, updateProfile, setProfilePhoto, removeProfilePhoto) | get: signed-in users, not when suspended (the owner always); no lists | 2 |
| user_private | Private profile (doc id = uid) | email, phone, country (server only, from Auth / createProfile), preferredLanguage, acceptedPolicies[{type, version, acceptedAt}] (server only, append-only), ageConfirmed18 (server only), suspension{reason, at} (Phase 9, server only, for the banner), notificationPrefs{orders, messages, reviews, tripAlerts} (4 booleans, Phase 8) | own doc: preferredLanguage and notificationPrefs only | owner only (admins via functions) | 2 |
| traveler_verifications | Level 2 identity checks (doc id = uid; Phase 9: MOCK provider only, ADR 0014) | uid, status (pending/approved/rejected/revoked), reason (group), createdAt, decidedAt (all server only). `/private/review`: provider, reference, admin id, note. No document images | none (requestIdentityCheck, decideIdentityCheck) | the person, get only; `/private` nobody | 9 |
| trips | Published trips | travelerId, travelerSummary{displayName, photoPath, ratingAvg, ratingCount, verificationLevel, isTrustedTraveler (Phase 8)} (denormalised, server only), destination{placeId, name{ar,en}, category, areaId, areaName{ar,en}, point (the public place, GeoPoint)}, category (top level, copy of destination.category; Phase 4 publish must write both the same), startArea{id, name{ar,en}}, departureAt, expectedReturnAt, deliveryMethods[], capacity{maxRequests, smallItemsOnly, noFragile, maxWeightKg}, minServiceFeeQar, acceptedRequests (server only), status (server only), isInternational=false, isSample, notes, createdAt, updatedAt | none (callables publishTrip, updateTrip, cancelTrip, completeTrip; status moves also by the tripLifecycle job) | signed-in people with a confirmed phone, a profile and no suspension (Phase 10, D4): get and list for status published/active (lists filter on those statuses, at most 20); everyone else reads trips_public. The owner can read all own trips in any status. Guests: no access | 3 read / 4 write |
| trips_public | Copy of a visible trip with rounded times, for guests and for everyone who may not read `trips` (Phase 10, D4) (doc id = trip id). Written only by the onTripWritten trigger, removed when the trip leaves published/active | travelerId, travelerSummary, destination, category, startArea, deliveryMethods, capacity, minServiceFeeQar, acceptedRequests, status, isInternational, isSample; departureAt rounded down and expectedReturnAt rounded up to the hour; createdAt rounded down; timesRounded=true. No notes, no updatedAt. The tripLifecycle job also removes stale copies | none | everyone incl. guests: get and list for status published/active, at most 20 | 4 |
| places | Destination catalog (public places only) | name{ar,en}, category, areaId, areaName{ar,en}, point (GeoPoint), isSample | none | everyone; lists at most 100 | 3 |
| trip_requests | Item requests on a trip (Phase 5, ADR 0008) | tripId, customerId, travelerId, participantIds[2], item{name, description, quantity, brand, url, imagePath, altAllowed}, estimatedPriceQar, maxBudgetQar, deliveryMethod, instructions, status, closeReason, declineReason, openOfferId, openOfferBy, currentFeeQar, openOfferExpiresAt, agreedFeeQar, acceptedOfferId, orderStatus (copy of the order's status for lists, Phase 7; null before the fee is agreed), offerCount, allowedItemConfirmed{guidelinesVersion, at}, tripSummary{placeId, placeName, category, departureAt, expectedReturnAt, traveler{person summary}}, customerSummary{person summary} where person summary = displayName, photoPath, verificationLevel, and since Phase 8 isTrustedTraveler, ratingAvg, ratingCount, customerRatingAvg, customerRatingCount; after account deletion only empty values and deleted=true, isSample, createdAt, updatedAt, agreedAt, closedAt (all server only). Never phone, email or documents | none (callables createRequest, makeOffer, acceptOffer, declineRequest, cancelRequest, markRequestSeen; job and triggers) | the customer and the traveler only (rule names customerId / travelerId); lists at most 20 | 5 |
| trip_requests/{id}/offers | Fee negotiation history, never deleted while the request exists | byUid, byRole (customer/traveler), feeQar, note (0-150), status (open/countered/accepted/expired/closed), expiresAt, createdAt, closedAt (all server only) | none (callables) | the two parties (read from the parent request); lists at most 20 | 5 |
| orders | The agreed request on its way (doc id = request id = conversation id; Phase 7, ADR 0010). Item, names and photos stay on the request | requestId, tripId, customerId, travelerId, participantIds[2], deliveryMethod, agreedFeeQar, status, version, deadlineAt, tripDepartureAt, tripReturnAt, purchasedAt, deliveredAt, closedAt, closeReason, meetingPoint{type (place/address), placeId, placeName, areaName, address, note, meetAt, byRole, agreed, version} or null, meetingVersion, dispute{id, byRole, reason, fromStatus, openedAt, statements{customer, traveler}} or null, disputeCounts{customer, traveler}, createdAt, updatedAt (all server only). The meeting point is deleted at delivery, hold, block and end | none (callables advanceOrder, cancelOrder, setMeetingPoint, agreeMeetingPoint, createDeliveryCode, submitDeliveryCode, confirmReceipt, openDispute, withdrawDispute, addDisputeStatement, resolveDispute (admin); job) | the customer and the traveler; lists at most 20 | 7 |
| orders/{id}/events | One document per status move (doc id = order version, so a move is never written twice) | version, from, to, byRole, reason (neutral), at (all server only) | none | the two parties (from the parent order); lists at most 50 | 7 |
| order_secrets | Delivery code state (doc id = order id). Deleted when the order ends | codeHash (HMAC with ORDER_CODE_SECRET), expiresAt, wrongTries, codesMade, wrongTotal, savedEvidence (chat text, and since Phase 10 a row of kind `item` with the item name and photo path, kept for a possible problem after an account deletion; written once, a second deletion run never replaces it) | none (createDeliveryCode, submitDeliveryCode, every move, account deletion) | nobody | 7 |
| conversations | One per request (doc id = request id, ADR 0009). Made with the request; read-only once the request closes | requestId, tripId, customerId, travelerId, participantIds[2], state (open/read_only), closedReason, lastMessage{preview (0-80), kind, senderId}, lastMessageAt, unread{uid: n}, lastReadAt{uid: time}, phoneShared{uid: bool}, createdAt, updatedAt (all server only) | none (callables sendMessage, markConversationRead, sharePhone, stopSharingPhone, blockUser) | the two participants: get, and list at most 20 | 6 |
| conversations/{id}/messages | Chat messages. Doc id `{uid}_{clientMessageId}` (UUID v4, so a resend is not stored twice); phone messages use an auto id | senderId, kind (text/photo/receipt/phone), text (text 1-1000, caption 0-300), photoPath (chat_photos/{requestId}/{messageId}_{12 hex}.jpg), deleted, createdAt (all server only). A phone message holds no number | none (sendMessage, sharePhone) | the two participants (from the parent); lists at most 50 | 6 |
| conversations/{id}/shared_phones | A number its owner shared (doc id = owner uid). Deleted on Stop sharing and when the chat closes | uid, phone (from Firebase Auth, never typed), sharedAt | none (sharePhone, stopSharingPhone) | the two participants; lists at most 2 | 6 |
| chat_state | Unread totals for one person (doc id = uid). One listener feeds the tab badge and the rows | unreadTotal, unreadBy{requestId: n} | none | owner get only | 6 |
| blocks | Who a person blocked. Doc id `{uid}_{blockedUid}` | uid, blockedUid, blockedSummary{displayName}, createdAt | none (blockUser, unblockUser) | the blocker only (get, list at most 200); the blocked person never sees it | 6 |
| reviews | Two-way ratings (Phase 8, ADR 0011). Doc id `{orderId}_{role of the writer}` | orderId, fromUid, toUid, byRole, toRole, fromSummary{displayName, photoPath, deleted}, scores{communication, reliability, timeliness, overall} (1-5), text (0-500, null after the writer deleted their account), state (waiting/published/hidden), revealAt, createdAt, publishedAt, isSample (seeded sample reviews only) (all server only) | none (submitReview, moderateReview (admin); job) | signed-in users when published; the writer always; lists at most 20 | 8 |
| rating_votes | One score per pair and role. Doc id `{toUid}_{toRole}_{fromUid}` | toUid, toRole, fromUid, score, reviewId, updatedAt, goneAs (only while an account is being deleted: the random stand-in id that then replaces fromUid) | none | nobody | 8 |
| traveler_stats | Whole-number sums behind the averages (doc id = uid) | traveler{sum, count}, customer{sum, count}, updatedAt | none | nobody | 8 |
| trust_pairs | One per traveler and customer with a completed order | travelerId, customerId, lastAt | none | nobody | 8 |
| notifications | In-app list, kept 30 days (ADR 0012). Doc id = id of the event | uid, type, group, params{requestId, tripId, deadlineAt} (ids and times only), readAt, createdAt | `readAt` only, once, server time | owner only; lists at most 30 | 8 |
| push_devices | Phones. Doc id = sha256 of the installation id | uid, installationId, platform, seenAt | none (registerDevice, unregisterDevice) | nobody | 8 |
| push_claims | "This push was sent" marks, kept 2 days. Doc id = a hash, so it holds no user id | at | none | nobody | 8 |
| push_log | EMULATOR ONLY: the exact test messages | the message | none | nobody | 8 |
| alert_counts | Trip alerts per person per day (doc id = uid) | day, places[], updatedAt | none | nobody | 8 |
| invite_codes | Doc id = the code | uid, createdAt | none (getInviteCode) | nobody | 8 |
| referrals | Who invited whom (doc id = new uid) | inviterUid, createdAt | none (createProfile) | nobody | 8 |
| disputes | One problem of an order. Doc id `{orderId}_{order version}` | orderId, customerId, travelerId, openedBy, byRole, reason, note (0-500), status, resolution, times (all server only) | none (openDispute, withdrawDispute, resolveDispute; job) | the opener only, get only (admin through functions) | 7/9 |
| disputes/{id}/private | `evidence` and `evidence_at_deletion` (last 30 chat messages, never a phone number, and since Phase 10 a row of kind `item`: item name and photo path) and `statement_customer` / `statement_traveler` (the other side) | uid, reason, note; messages[] | none (addDisputeStatement) | nobody (admin through functions) | 7/9 |
| reports | Abuse reports (Phase 3: trips; Phase 6: conversations; Phase 8: reviews; Phase 9: people, and requests by the word list: doc id `system_{type}_{id}_{hash of the text}`, one per text, source `system`, words[]). Doc id since Phase 10: a keyed hash of reporter, type and target (ID_HASH_SECRET), so the id names nobody and there is still one report per user per target | reporterId, targetType (trip/conversation/review/user/request), targetId, reportedUid (all; trip reports before Phase 9 have none), evidence[] (conversation: last 30 messages, and since Phase 10 the item photo as a row of kind `item`: id, senderId, kind, text, photoPath, createdAt; a word-list report has only kind and photoPath; never a phone number), reason (prohibited_item/scam/contact_info/offensive/other), note (0-300), status, decidedAt (server only), createdAt | none (only the `reportContent` callable) | none from the app (admin via functions, Phase 9) | 3/9 |
| favorites | Followed travelers / saved destinations. Doc id `{uid}_{type}_{targetId}` | uid, type(traveler/destination), targetId, alerts (destination only, Phase 8, server only), createdAt, updatedAt | none (only the `setFavorite` callable) | owner only (query must filter uid == own uid) | 3 |
| favorite_counts | Per-user favorites counter (doc id = uid), max 100 | count | none | none (server only) | 3 |
| saved_locations | Saved delivery spots (22-J). Doc id `{uid}_{0-9}` (max 10, enforced in rules) | uid, label (1-40), areaId (Qatar municipality id), details (0-200, optional; exact map point added in Phase 3), createdAt, updatedAt | own | owner only | 2 |
| app_settings | Doc `public`: policy versions, feature flags, limits | policyVersions{terms, privacy, guidelines}, internationalTripsEnabled=false, restrictedCategoriesEnabled=false, referralEnabled (Phase 8) | none | everyone (read) | 2 |
| rate_limits | Per-user call counters (doc id = uid) | {action: {count, startedAt}} | none | none (server only) | 2 |
| audit_log | Status moves and chat safety events, no personal data | type (trip_status/request_status/order_status/chat/trust/push_device), ids, from, to, actor (type), actorUid, reason (e.g. blocked), at | none | none (server only; admin view Phase 9) | 4 |
| account_deletions | Deletion audit, no personal data | deletedAt, method | none | none (server only) | 2 |
| admin_audit_logs | Every admin change, and every look at private data (ADR 0013) | adminUid, action, target (a path), targetUid, targetUids[] (the people it is about: both people of an order, for a report only the reported person; note becomes null when one of them deletes the account), hiddenFor[] (Phase 10: people whose own dashboard must not show the row, a reporter), before, after, reason, note, at | none | nobody (adminList) | 9 |
| admin_accounts | The admin's own app accounts (doc id = that uid): decisions about them are refused | adminUid | none (make_admin.mjs) | nobody | 9 |
| account_status | Suspended or not (doc id = uid). Missing = active | suspended, reason, cleanupDone, updatedAt | none (setSuspension) | nobody | 9 |
| rejoin_blocks | Suspended people who try to come back (Phase 10, D3, ADR 0015). Doc id `v1_{keyed hash}` of the confirmed phone, the verified email or the Google / Apple id | uid (only while the account exists), group (random id since the deletion: all blocks of one person), reason (group), until (null while the account exists, then 12 months after its deletion), prior ({until, group, reason} of a deleted person's block that this suspended account took over; put back when the suspension is lifted, null after a deletion), createdAt | none (setSuspension, deleteMyAccount, removeRejoinBlock, dailyCleanup) | nobody | 10 |
| safety_signals | Who an admin should look at (Phase 10, D2, ADR 0016). Doc id = uid. Written once a day; nothing happens to the person by itself | uid, status (open/looked), signals[{kind, count, of}], openedAt, updatedAt, lookedAt | none (job; lookedAtSignal) | nobody (adminList, adminGet) | 10 |
| safety_counts | Refused texts and wrong delivery codes per day, without the text (doc id = uid) | refusedTexts{day: n}, wrongCodes{day: n}, updatedAt | none | nobody | 10 |
| sanctions | History of suspensions | uid, action (suspended/lifted), reason, note (removed when the account is deleted), adminUid, at | none | nobody (adminGet) | 9 |
| moderation | Doc `words`: blocked words (ADR 0014) | refuse[], check[] (at most 500 each), updatedAt | none (updateBlockedWords) | nobody | 9 |
| support_requests | Questions to the team | uid, topic, orderId, status (waiting/answered/closed), messageCount, createdAt, updatedAt | none (createSupportRequest, replySupport, answerSupport, closeSupport) | the person; lists at most 20 | 9 |
| support_requests/{id}/messages | The texts | byRole (person/admin), text (1-1000), createdAt | none | the person; lists at most 50 | 9 |

## Composite indexes (firestore.indexes.json; checked by functions/test/indexes.test.ts)
- saved_locations: uid ASC, createdAt DESC (Phase 2)
- trips: status ASC, expectedReturnAt ASC (Phase 3)
- trips: status ASC, createdAt DESC (Phase 3, Home "recently posted")
- trips: status ASC, destination.placeId ASC, expectedReturnAt ASC (Phase 3)
- trips: status ASC, category ASC, expectedReturnAt ASC (Phase 3)
- trips: status ASC, startArea.id ASC, expectedReturnAt ASC (Phase 3)
- trips: travelerId ASC, status ASC, expectedReturnAt ASC (Phase 3)
- trips: status ASC, category ASC, startArea.id ASC, expectedReturnAt ASC (Phase 10)
- trips_public: the same 6 status-based indexes as trips (Phase 4, 10), and travelerId, status, expectedReturnAt (Phase 10)
- trips: travelerId ASC, departureAt DESC (Phase 4, My trips)
- trips: status ASC, departureAt ASC (Phase 4, tripLifecycle job)
- trip_requests: customerId ASC, updatedAt DESC (Phase 5, Sent)
- trip_requests: travelerId ASC, updatedAt DESC (Phase 5, Received)
- trip_requests: travelerId ASC, tripId ASC, updatedAt DESC (Phase 5, one trip's requests)
- trip_requests: status ASC, openOfferExpiresAt ASC (Phase 5, offer expiry job)
- trip_requests: detailsKept ASC, endedAt ASC (Phase 10, dailyRetention)
- admin_audit_logs and sanctions: hasNote ASC, at ASC (Phase 10, dailyRetention)
- safety_signals: status ASC, openedAt both ways (Phase 10, To check)
- reviews: toUid, toRole, state ASC, publishedAt DESC (Phase 8, profile)
- reviews: toUid, toRole, fromUid, state ASC, publishedAt DESC (Phase 8, one pair)
- reviews: state ASC, revealAt ASC (Phase 8, publishing job)
- notifications: uid ASC, createdAt DESC (Phase 8)
- Phase 9, lists of the dashboard: reports, disputes, trip_requests and
  traveler_verifications (status, createdAt both ways); support_requests
  (status, updatedAt both ways) and (uid, updatedAt); reports (reportedUid,
  createdAt); trip_requests (orderStatus / customerId / travelerId,
  createdAt); trips (travelerId / isSample, createdAt); orders (status,
  closedAt), (customerId / travelerId, status); users (isSample, createdAt);
  admin_audit_logs (targetUids, at); account_status (suspended, updatedAt)
Planned:
- orders: none. The job uses the single field deadlineAt (automatic); the
  Orders tab lists trip_requests (Phase 7)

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
  is refused by the functions, which write it.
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
- Guests, and people without a confirmed phone, read only trips_public with rounded times (closes BLM-R-0011).

## Phase 5 notes
- Built 20 Dec 2026 from plan v2 (docs/plans/phase-5-plan.md). Design:
  ADR 0008.
- Limits (owner decision D1): item name 2-60, description 0-300, brand
  0-40, instructions 0-300, quantity 1-20, price 1-1000 QAR, budget >=
  price and <= 1000, fee 0-1000, offer note 0-150, 10 offers per request,
  offer lives 24 h (never past the trip's return), 10 open requests per
  customer, 1 per customer per trip, 20 waiting per trip, 20 new a day.
- Storage: request_uploads/{uid}/pending.jpg (owner only) and
  request_photos/{requestId}.jpg (the two parties only, server written).
- `trips.acceptedRequests` is now kept by acceptOffer / cancel paths.
- Account deletion scrubs the person's name, text and photo on requests.
- audit_log also holds type=request_status (requestId, tripId, from, to,
  actor type, feeQar).

## Phase 6 notes
- Built 21 Dec 2026 from plan v2.1 (docs/plans/phase-6-plan.md). Design:
  ADR 0009. Owner decisions D1-D4 (BLM-D-0016).
- Limits (D2): text 1-1000, caption 0-300, photo 5 MB, 20 messages a
  minute, 200 messages and 30 photos a day. Phone numbers, emails and links
  typed in chat are refused. Share my number only after the fee is agreed.
- Storage: chat_uploads/{uid}/pending.jpg and avatar_uploads/{uid}/pending.jpg
  (owner only, one slot). The server checks, re-encodes (sharp: no EXIF/GPS,
  max 2048 px, avatar 512 px) and writes chat_photos/{requestId}/{messageId}.jpg
  (the two parties, not for deleted messages) and users/{uid}/avatar.jpg.
  No composite index is needed for chat queries. chat_state.unreadBy and
  the per-uid maps on conversations are exempt from indexing.
  Item photos (request_photos) are re-encoded the same way now.
- `users.photoPath` is set by setProfilePhoto and cleared by removeProfilePhoto.
- Every close path (decline, cancel, expiry, trip end, block) makes the
  chat read-only and deletes shared_phones in the same transaction.
- Account deletion scrubs the person's messages (text and photo removed,
  marked deleted), deletes their chat photos, shared number, chat_state,
  blocks (both ways) and upload slots, and makes their chats read-only. Report evidence is kept for moderation 
  as text, and since Phase 9 also the photos (ADR 0014).
- Block and suspension close requests with the neutral reason "closed";
  the cause is in audit_log only.

## Phase 7 notes
- Built 22 Dec 2026 from plan v2.1 (docs/plans/phase-7-plan.md). Design:
  ADR 0010. Moves: docs/order-state-machine.md. Decisions BLM-D-0017.
- `trip_requests.orderStatus` is a copy of the order status for the lists.
- `users.completedOrders` goes up by 1 for both people when an order is
  completed (server only, exactly once).
- Limits (D1-D3): confirm 12 hours, buy 12 hours after the trip returns,
  hand over 72 hours, report 24 hours after delivery; code 6 digits, 10
  minutes, 5 tries, 10 codes and 20 wrong tries per order; address 5-200,
  meeting note 120, problem note 500, 2 problems per person per order.
- audit_log type=order_status holds orderId, from, to, actor type, the
  real cause and actorUid.
- Problem records are kept after account deletion for the admin; how long
  is decided with report retention in Phase 10.

## Phase 8 notes
- Built 28 Dec 2026 from docs/plans/phase-8-plan.md. Design: ADR 0011 and
  0012. Decisions BLM-D-0018.
- `travelerSummary` on trips also holds `isTrustedTraveler`; the summaries on
  requests also hold the ratings.
- `favorites` of type destination hold an `alerts` flag, a copy of
  `notificationPrefs.tripAlerts`.
- `app_settings.referralEnabled` switches invite codes on or off.
- Account deletion: the table in section 8 of the plan.
- `reports` accepts targetType `review` and keeps a copy of the text, the
  scores and the writer's id.

## Phase 9 notes
- Built 29 Dec 2026 from docs/plans/phase-9-plan.md. Design: ADR 0013 and
  0014. Decisions BLM-D-0019.
- `trips.cancelledBy` (admin/system) is written by the server when the
  traveler did not cancel the trip. The traveler can read it on the own trip;
  it is never in `trips_public`.
- Storage: `evidence/{reports|disputes}/{id}/...` holds copies of photos.
  `evidence/orders/{orderId}/...` holds the photos of a delivered order whose
  person deleted the account; the 15-minute job removes them 48 hours or more
  after they were made, once the order has ended.
  Nobody can read it by rules; the dashboard gets a photo through
  `adminGetPhoto`.
- Admins have no extra rights in the rules files.
- Different from the plan: orders have no `isSample` field (sample travelers
  cannot sign in, so they have no orders); no scripts for old data (there is
  no real project, and the emulators start empty).

## Phase 10 notes
- Built from docs/plans/phase-10-plan.md. Design: ADR 0015 and 0016.
  Decisions BLM-D-0021.
- How long each collection and folder is kept: docs/data-retention.md.
- Fields for the clean-up job: `trip_requests.endedAt` (when the request or
  its order ended) and `detailsKept` (false once the chat and the private
  texts are removed), `conversations.messagesRemoved`,
  `support_requests.closedAt`, `rate_limits.updatedAt`,
  `sanctions.accountDeletedAt`, and `hasNote` on `sanctions` and
  `admin_audit_logs`.
- The app writes nothing on `users` any more. What it still writes itself:
  user_private (language, switches), saved_locations, notifications.readAt
  and the three upload slots in Storage.
- `functions/test/security_rules.test.ts` holds one row for every collection
  and storage path here. A new one without a row fails the test.
