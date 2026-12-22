# ADR 0010: Orders and delivery (Phase 7)

- Status: Accepted for Phase 7 (owner approved plan v2.1 and decisions
  D1-D4 on 22 Dec 2026, BLM-D-0017; review results in docs/PROGRESS.md)
- Plan: docs/plans/phase-7-plan.md · Rules: docs/order-state-machine.md

## Context
After the fee is agreed, two people who do not know each other must buy,
meet and hand over an item (SPEC 13, 15, 19). No money moves through the
app, so the order must be fair without a payment to hold back.

## Decision

### One move table, one writer
`functions/src/order_moves.ts` holds the approved table (M1-M21) and the
deadlines as pure code; a test compares it with the document.
`order_writes.ts` is the only file that changes an order's status. It
writes the order, the copy on the request, one event and one audit line in
the same transaction. Callables send the status the user saw
(`fromStatus`); if the order moved on, the answer is `order-changed`.

### One id for request, order and chat
Order id = request id = conversation id. The request page becomes the order
page at the same address, so old links and chat links keep working.
`trip_requests.orderStatus` is a copy for the Orders list, so the list needs
one query. The request keeps `quote_accepted` after the order is completed;
code that closes requests looks at the order first.

### Delivery code
Six digits from the server's secure random source, 10 minutes, 5 tries, at
most 10 codes and 20 wrong tries per order. Only an HMAC is stored, in
`order_secrets`, which no app can read: the traveler can read `orders`, and
could try all 1,000,000 codes against a hash there. A wrong try is a normal
answer, because an error would undo the count. The app keeps the code in
memory only. The customer's own chat text with the live code is refused;
the traveler's text is never checked, because a refusal would confirm a
guess. "I got it" is the fallback when the code cannot be used.

`ORDER_CODE_SECRET` must be set (Secret Manager) before the first deploy.
The emulator uses a labelled test value.

### Time limits
One field, `deadlineAt`, read by the existing 15-minute job. Each order has
its own transaction; a broken order is logged and skipped.

### Problems, block and deletion
A problem puts the order on hold and copies the last chat messages to a
server-only record. A block or suspension before purchase cancels; after
purchase it holds. The other person sees only "closed" or "on hold".

### App
`lib/features/orders/` has domain, data, application and presentation.
`OrderOptions` mirrors the move table for the buttons; the backend decides.
`orders` never imports `requests` screens. When a change finishes a step
(delivered, problem reported or solved), the step screen (handover,
problem) goes back to the order with a message, for both people. For any
other change that no longer fits, it shows "this step is closed" with a way
back. `OrderStepScreen` listens to the live order for this, not the form:
the order can change before the backend answers the tap.

A delivery code on the phone belongs to one order version. A hold stops the
code and gives a new version, so an old code is never shown as working.

### Sign-out clears the phone
Firestore keeps read data on the phone. `SignOutController` stops the
client and deletes that data, then signs out. A flag on the phone (no
personal data) stays until the deletion worked; if it failed, main() tries
again at the next start, before anything is read. A session that the server
ended is cleaned too. Android backups leave out the Firestore database.
The plugin starts a new
client at the next read (checked in the Android plugin source, version
7.3.0; to be confirmed on a phone in the owner check). A cleaning problem
never blocks the sign-out.

## Consequences
- An order on hold that nobody takes back waits for the admin screens of
  Phase 9 (BLM-R-0024).
- Without push (Phase 8) people see "Your turn" only in the app
  (BLM-R-0025).
- "Completed" says nothing about payment.
