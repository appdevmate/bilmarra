# ADR 0007: Trip publishing and lifecycle (Phase 4)

- Status: Accepted for Phase 4 (owner approved plan v2 and decisions D1-D4
  on 16 Dec 2026; company review results in docs/PROGRESS.md)
- Plan: docs/plans/phase-4-plan.md

## Context
Travelers must publish, edit, cancel and finish trips. Golden rule: the app
never writes status or other server-owned fields. Guests could read exact
trip times (risk BLM-R-0011) and trip cards held stale traveler data (risk
BLM-R-0010).

## Decision

### Writes only through callables
- `publishTrip`, `updateTrip`, `cancelTrip`, `completeTrip` (2nd gen,
  region from config). Each checks sign-in, an active (not suspended)
  profile, a phone number on the Auth account, the D1 limits, a strict key
  list, listed places only (D2), no contact details or links in notes, and
  international trips off.
- Each status move runs in a Firestore transaction that re-reads the trip,
  so two moves cannot both win. Someone else's trip answers "not found".
- Rate limits per user per day: publish 10, update 30, cancel 20,
  complete 20. Max 5 open trips (counted inside the publish transaction).

### State table
| From | To | By |
|---|---|---|
| (new) | published | publishTrip |
| published | active | tripLifecycle job at departure |
| published, active | cancelled | owner; system on suspension |
| active, published (departure passed) | completed | owner |
| published, active | expired | tripLifecycle job after expected return |
| any | (removed) | account deletion |
Final states (completed, cancelled, expired) have no way back. Editing is
allowed only while published, before departure, with no accepted requests.

### Scheduler
`tripLifecycle` runs every 15 minutes (Asia/Qatar), pages through due trips
and moves each in its own transaction. Locally: `npm --prefix functions run
tick`. Scheduled functions need the Blaze plan when deployed (owner
decision, not taken yet).

### Guest copy (D3)
`trips_public/{tripId}` is written only by the `onTripWritten` trigger,
which re-reads the trip. Times are rounded to the hour, notes and exact
createdAt are left out. Guests read only this collection; `trips` needs
sign-in. The app picks the collection with `tripsCollectionProvider`.

### Stale traveler data
`onUserProfileWritten` refreshes `travelerSummary` on open trips and
cancels open trips when a user is suspended.

### App side
- `TripRepository` (read) and `MyTripsRepository` (owner actions) are split.
- The unfinished trip is saved on the phone only, per user (D4), and is
  cleared on sign-out.
- Backend error codes map to `TripActionFailure`; an invalid field opens the
  wizard step that holds it.

## Consequences
- Two copies of each visible trip (small extra writes; trigger keeps them in
  step, a short delay is possible).
- The trigger and job are untested against a deployed project until the
  owner approves a real Firebase project and Blaze.
