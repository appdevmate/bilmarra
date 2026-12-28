# ADR 0012: Notifications and push (Phase 8)

- Status: Accepted for Phase 8 (BLM-D-0018)
- Plan: docs/plans/phase-8-plan.md, sections 5, 6 and 7

## Context
People must hear quickly that it is their turn (SPEC 18, BLM-R-0025). A
notification can be read on a locked phone by someone else, and the Emulator
Suite has no Cloud Messaging.

## Decision

### The change and its notification are written together
Every transaction that changes something calls `notify()`. The id comes
from the thing that happened (order version, offer id, ...), so a repeat
never makes a second entry. `orderMoveNotifications` in
`functions/src/notify.ts` is the table for order moves.

| Order move | Who hears it |
|---|---|
| Traveler confirms, buys, or is ready to hand over | the customer |
| Shopping starts | nobody |
| Customer confirms receipt | the traveler |
| Delivered | the customer |
| Completed | both: "leave a review" (not when the other account is gone) |
| Cancelled by one person | the other person |
| Time limit passed, trip cancelled, team decision | both |
| Problem opened or taken back by one person | the other person |
| Put on hold by the system | both |

The person who caused it hears nothing: the one who blocked, and the traveler
who cancelled the trip.

`functions/test/orders.test.ts` holds the exact list for every status.

### A trigger sends the push
`onNotificationCreated` and `onMessageCreated` claim the send in
`push_claims` (hashed id), check the person, the switch and the phones again, and send
in the person's language. Entries older than 1 hour are not sent. Chat
messages send a push only; the chat badge already counts them. An entry for
a person without a profile is deleted by the trigger.

### Nothing private
`params` holds ids and times only. The app reads names from the request. A
push never holds a name, item, number, address, code or message text. A
block and a normal close look the same.

### Phones
`push_devices/{sha256(installation id)}`: one phone belongs to one account.
FCM registration tokens are deprecated, so the Firebase Installation ID is
used. An account can register or remove phones 60 times a day (one shared
limit; the plan said 30, but every sign-out and sign-in uses two). Sign-out removes the phone on the server and turns push off on the
phone. The app remembers whose pushes this phone gets (`pushFor`), so if
that fails or the app closes, it is tried again at the next start or before
the next person signs in.

### Time jobs
`notificationLifecycle` runs every 15 minutes: reminders, publishing of
reviews, clean-up. It is separate from `tripLifecycle`, so a slow job of one
kind cannot stop the other. Trip alerts are sent by a trigger.

### Test sender
On the emulator `EmulatorPushSender` writes the exact message to `push_log`
and sends nothing. In the app `NoPushClient` is used and Settings says that
phone notifications are not connected. **`FcmPushSender` and
`FirebasePushClient` are not tested** (BLM-R-0027).

### In the app
The list, the unread number and the small banner come from Firestore. Texts
are made in the app from `type`. A push may open only pages that
`AppRoutes.safeReturnPath` accepts, and waits until the session is ready.
A test compares the types in the app with `notify.ts`.

### Invites
A random 8-character code, typed once while making a profile. No reward. The
inviter sees a number, never who joined.

## Consequences
- Real push needs a Firebase project (owner approval); iPhone also needs an
  Apple Developer account, an APNs key, the push entitlement and a Mac.
- A notification write is one more write per event and person.
