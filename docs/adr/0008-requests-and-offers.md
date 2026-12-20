# ADR 0008: Item requests and fee agreement (Phase 5)

- Status: Accepted for Phase 5 (owner approved plan v2 and decisions D1-D4
  on 20 Dec 2026; company review results in docs/PROGRESS.md)
- Plan: docs/plans/phase-5-plan.md

## Context
Customers ask a traveler to bring an item and the two agree a service fee
(SPEC 10, 11). Golden rules: no payments; the app never writes status or
the recorded agreed fee. Exit check: the agreed fee is recorded only after
both sides approve, offer history is stored, capacity is enforced.

## Decision

### Writes only through callables
`createRequest`, `makeOffer`, `acceptOffer`, `declineRequest`,
`cancelRequest`, `markRequestSeen` (2nd gen, App Check in real projects).
Every callable checks sign-in, an active profile and that the caller is a
party of the request; a stranger gets "not found". Rate limits per day:
create 20, offer 60, accept / decline / cancel 40, seen 200.

### State table
See functions/src/requests.ts (top comment) and plan section 3. Requests:
submitted, reviewing, negotiating, quote_accepted, rejected, cancelled,
expired. Offers: open, countered, accepted, expired, closed. One open offer
at a time; only the side that did not make it can counter or accept it
(owner decision D2: making an offer approves it). At most 10 offers.

### Transactions and capacity
Each move runs in one transaction that re-reads the request, the open offer
and the trip. Accept checks the offer id and fee the app showed, expiry
(server time), the other party, and `acceptedRequests < maxRequests`; it
writes `agreedFeeQar`, the request status and the trip's count together.
When the trip becomes full, its other open requests close as
`rejected/trip_full` in the same transaction. Cancelling an agreed request
(either party, suspension, deletion, trip cancel) gives the place back.
Repeated calls return the same result and change nothing.

### Expiry
An offer lives 24 hours, never past the trip's return time. The existing
15-minute job also expires open requests whose offer expired (index
`status, openOfferExpiresAt`), re-reading each one in a transaction.

### Trips and profiles
`onTripWritten` closes requests when a trip leaves published/active:
cancelled trip -> open and agreed requests cancelled; expired or completed
trip -> open requests expired, agreed requests stay for Phase 7.
`onUserProfileWritten` cancels live requests of a suspended user (both
sides) and refreshes the name/photo copies.

### Item photo (D4)
The app uploads to one slot `request_uploads/{uid}/pending.jpg` (owner
only, JPEG, max 5 MB). `createRequest` checks type, size and age (under a
day), copies that generation to `request_photos/{requestId}.jpg` and clears
the slot. Storage rules let only the two parties read it, and only while
the request still names it. Limits: one slot per user, so two request
forms open at once share it (the last photo wins); location data is
removed only in the app (BLM-R-0008, a blocker before real users). The
server checks the first bytes are a JPEG (FF D8 FF) but does not re-encode
(BLM-R-0020). The copy carries no download token, and the slot is deleted
only at the checked generation. `item.imagePath` is written before the copy:
if the function stops in between, the path names a missing file and the app
shows the "no photo" placeholder.

### Product link
`https://` only, at most 500 characters, no user@ part, no IP host, no port
other than 443, no punycode, no contact details, social / messaging / link
page / short-link hosts refused. The server never opens it. A block list
can be bypassed (accepted risk, BLM-R-0019): the app shows only the host
and a "Copy link" button. It never opens the link (changed from the plan's
"ask before opening" during the build: no url_launcher, no intent or deep
link risk; security review accepted it, 20 Dec 2026). A trailing dot on the
host ("wa.me.") is removed before the block-list check.

### Retention on account deletion
Requests stay for the other party, but the deleted person's name and photo
become "Deleted user", the free text they wrote (item text, instructions,
offer notes) and the item photo are removed. Only ids, statuses, fees and
times remain. Live requests are cancelled first.

### App structure
`RequestsRepository` holds both the live reads and the six callables;
`RequestActions` wraps the callables for screens (refreshes trips after a
move). Splitting reads and actions into two interfaces is left for Phase 6
if chat makes the interface grow. Rules cap a list query at 20, so each
list has a fixed live page of 20 and older pages by cursor ("Load more").
`MyRequestsController` merges them by id (the live copy wins) and fetches
the older pages again after the live page changes, so a changed or new
request never shows twice or drops out of the list. Routes
`/trips/:id/request` and `/orders/requests/:id` are both protected.

### Phase 7
The order will be created from an agreed request with order id = request
id (so it cannot be created twice); `tripSummary` and `agreedAt` are kept
for it.

## Consequences
- No client can set a fee, status or count; the rules tests prove it.
- `audit_log` keeps only the actor type (BLM-R-0018 for Phase 9).
- Chat (Phase 6) replaces the short offer note for questions.
