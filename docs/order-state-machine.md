# Order state machine

- Status: v2.2. v2.1 was approved by the owner on 22 Dec 2026 with the
  Phase 7 plan (docs/plans/phase-7-plan.md, BLM-D-0017); M22 on 29 Dec 2026
  with the Phase 9 plan (BLM-D-0019).
- The transition tests read the move table below from this file and compare
  it with the table in code (`functions/src/order_moves.ts`), so the
  document and the code cannot drift apart.

## Statuses

| Status | Meaning | Who acts next | Chat |
|---|---|---|---|
| quote_accepted | Fee agreed by the customer's tap; the traveler has not confirmed | traveler | open |
| traveler_accepted | The traveler will bring the item | traveler | open |
| shopping | The traveler is at the shop (optional step) | traveler | open |
| item_purchased | The item is bought | traveler | open |
| ready_for_handover | The traveler is at the meeting point | both | open |
| delivered | The delivery code was correct | customer | open |
| customer_confirmed | The customer said "I got it" | nobody (window runs) | open |
| disputed | On hold: a problem was reported | see M16-M18 | open, unless blocked or suspended |
| completed | Final | nobody | read-only; the pair is counted for the trusted traveler badge; both can review for 7 days (Phase 8) |
| cancelled | Final | nobody | read-only |
| expired | Final | nobody | read-only |

`rejected` (SPEC 13) stays a request status: a traveler says no before the
fee is agreed. After that, "no" is `cancelled`.

"Before purchase" = quote_accepted, traveler_accepted, shopping.
"After purchase" = item_purchased, ready_for_handover.

## Move table

Any move not in this table is refused. `|` means "any of".

| ID | From | To | Who | Trigger | Condition |
|---|---|---|---|---|---|
| M1 | (new) | quote_accepted | customer | acceptOffer | The customer accepts the traveler's offer |
| M2 | (new) | traveler_accepted | traveler | acceptOffer | The traveler accepts the customer's offer (no second tap needed) |
| M3 | quote_accepted | traveler_accepted | traveler | advanceOrder | Before the deadline; trip not cancelled |
| M4 | traveler_accepted | shopping | traveler | advanceOrder | Before the deadline; trip not cancelled; not earlier than 1 hour before departure |
| M5 | traveler_accepted \| shopping | item_purchased | traveler | advanceOrder | Trip not cancelled; not earlier than 1 hour before departure |
| M6 | item_purchased | ready_for_handover | traveler | advanceOrder | none |
| M7 | ready_for_handover | delivered | traveler | submitDeliveryCode | Code correct, not expired, tries left |
| M8 | item_purchased \| ready_for_handover | customer_confirmed | customer | confirmReceipt | Code cannot be used: the customer says "I got it" |
| M9 | delivered | customer_confirmed | customer | confirmReceipt | none |
| M10 | delivered \| customer_confirmed | completed | system | job | Problem window is over |
| M11 | quote_accepted \| traveler_accepted \| shopping | cancelled | customer \| traveler | cancelOrder | Reason from a list |
| M12 | quote_accepted | expired | system | job | Deadline passed |
| M13 | traveler_accepted \| shopping | expired | system | job | Deadline passed |
| M14 | item_purchased \| ready_for_handover | disputed | system | job | Deadline passed |
| M15 | item_purchased \| ready_for_handover \| delivered \| customer_confirmed | disputed | customer \| traveler | openDispute | Reason from a list; at most 2 per person per order; from delivered or customer_confirmed only before the deadline |
| M16 | disputed | (status before) | customer \| traveler | withdrawDispute | Only the person who opened it; the other person has not added a statement; nobody blocked, suspended or deleted |
| M17 | disputed | customer_confirmed | customer | confirmReceipt | Opened by the customer or the system; status before was not customer_confirmed |
| M18 | disputed | completed \| cancelled | admin | resolveDispute | Admin custom claim |
| M19 | quote_accepted \| traveler_accepted \| shopping | cancelled | system | trip cancelled or removed, block, suspension, account deletion | none |
| M20 | item_purchased \| ready_for_handover | disputed | system | block, suspension | none |
| M21 | item_purchased \| ready_for_handover \| disputed | cancelled | system | account deletion | none |
| M22 | quote_accepted \| traveler_accepted \| shopping | cancelled | admin | adminCancel | Admin custom claim; both people see "closed", by the system (Phase 9) |

While a `disputes` record is open, the person who did not open it can add one
statement (reason and note). This is not a move. On a system hold both people
can. After M21 the order is final but the record is still open: the person
who is left can add a statement, and `resolveDispute` closes the record only
(no status move, no counters, no trip place).

## System events at every status

"Close" = chat read-only, both shared numbers deleted, meeting point
deleted, in the same transaction. "Stay" never throws.

| Status | Trip cancelled or removed | Block or suspension | Account deletion |
|---|---|---|---|
| before purchase | M19 | M19 | M19 |
| item_purchased, ready_for_handover | stay | M20 + close | M21 |
| delivered, customer_confirmed | stay | stay + close | stay + close; chat text copied to a server-only record first, used if M15 follows, deleted at M10 |
| disputed | stay | stay + close | M21 |
| completed, cancelled, expired | stay | stay | stay |

- The request of a finished order still says `quote_accepted`. So every old
  close path must look at the order status first; a finished order is never
  cancelled and never gives its place back twice.
- Unblock, M16 and M17 never reopen a closed chat.
- M21 never hides a problem: a `disputes` record is made (or stays open)
  with reason `account_deleted` for the admin, and the chat text is copied
  as evidence before the messages are scrubbed.

## Deadlines (owner decision D1)

One server field, `deadlineAt`. The 15-minute job reads it, so a move can
happen up to 15 minutes late. The last column says what a person can still do
in those minutes.

| Status | deadlineAt | When it passes | Late, before the job runs |
|---|---|---|---|
| quote_accepted | 12 hours after agreement, or the trip's return if sooner, but always at least 2 hours | M12 expired | M3 refused; M11 allowed |
| traveler_accepted, shopping | 12 hours after the trip's return | M13 expired | M4 refused; M5, M11 allowed |
| item_purchased, ready_for_handover | 72 hours after the later of trip return and purchase | M14 disputed | M6, M7, M8, M15 allowed |
| delivered, customer_confirmed | 24 hours after `deliveredAt` (does not restart on M9), or later after a hold, see below | M10 completed | M9 allowed; M15 refused |
| disputed | none (waits for a person) | nothing | - |
| completed, cancelled, expired | none | nothing | - |

M8 and M17 set `deliveredAt` if it is empty. After M16 and M17 the deadline
is at least 24 hours from now, so nothing jumps right after a hold ends.
Moves inside one row of the table (for example M9) never make that time
shorter.

## Side effects of every move (same transaction)

1. `orders/{id}`: status, `version` + 1, the status time, `deadlineAt`.
2. `trip_requests/{id}`: `orderStatus` (a copy) and `updatedAt`, so the
   Orders list sorts and refreshes correctly.
3. `orders/{id}/events/{version}`: one event. The id is the version, so a
   duplicate move cannot write twice.
4. `audit_log`: ids, from, to, actor, real reason. Never codes or notes.
5. `notifications`: who hears about the move (Phase 8,
   `orderMoveNotifications` in functions/src/notify.ts). A block, the job
   and a normal close use the same neutral texts.

Extra effects:

| Move into | Extra |
|---|---|
| cancelled, expired | Trip place given back if the trip still exists; request status `cancelled`; code and meeting point deleted; chat closed and shared numbers removed |
| ready_for_handover | The customer can ask for a code |
| delivered, customer_confirmed | Live code cleared; meeting point deleted |
| disputed | Live code cleared (the counts of codes and wrong tries stay, so a hold never gives new tries); meeting point deleted; `disputes` record written |
| (leaving disputed) | `disputes` record gets its result and time, except M21, where it stays open for the admin |
| completed | `users.completedOrders` + 1 for both people (if the profile exists), exactly once; meeting point deleted; chat closed and shared numbers removed |

## Repeats and races

- Each callable sends the status it saw (`fromStatus`). If the order has
  moved on, the answer is `order-changed` and the app reloads. Two
  exceptions: `submitDeliveryCode` sends no status (a code fits only
  ready_for_handover), and `withdrawDispute` and `resolveDispute` send the id
  of the problem they saw, so an old screen never closes a newer problem.
  `addDisputeStatement` (not a move) sends that id too.
- A repeat of a move that already happened by the same person returns the
  current status and writes nothing.
- Cancel against purchase, code against job, two taps at once: each runs in
  a transaction that reads the order again; one wins.

## Neutral reasons

A block or a suspension shows the other person only "closed" (M19) or
"on hold" (M20). M14 and M20 write the same public fields (`byRole` system,
reason `on_hold`) on the order and the event. The real cause is only in
`audit_log`. Accepted: a closed chat can still hint at the cause.
