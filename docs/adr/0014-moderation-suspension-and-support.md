# ADR 0014: Moderation, suspension, support and the mock identity check

Status: accepted (plan v2 approved by the owner, 29 Dec 2026, BLM-D-0019).

## Decision

### Suspension
`account_status/{uid}` (server only) says who is suspended; a missing
document means active. It replaces `users.isSuspended`, which everyone could
read. For other people a suspended and a missing profile look the same. The
trigger `onAccountStatusWritten` closes open trips and requests and puts
bought orders on hold; it reads the status again at each step, can run twice,
and the 15-minute job finishes what failed. The person sees the reason group
(`user_private.suspension`) and can write to support, block, stop sharing the
phone, add their side to a problem and delete the account. Lifting brings
nothing back. `sanctions` keeps the history.

These callables do not ask if the person is suspended, on purpose:
`refreshVerification`, `deleteMyAccount`, `markConversationRead`,
`stopSharingPhone`, `blockUser`, `unblockUser`, `addDisputeStatement`,
`unregisterDevice`, `createSupportRequest`, `replySupport`. A test fails when
any other callable has no check.

### What an admin can stop
A trip, an open request, or an order before purchase (move M22). After
purchase only a problem on hold is decided. The other person sees the
neutral "closed" by the system; the true cause is only in the logs.

### Evidence
A report of a chat and a problem copy the photos of the last 30 messages to
`evidence/...` (trigger with retry). Account deletion copies them first and
stops if that fails. A delivered order of a deleted account keeps its photos
in `evidence/orders/...` until the order ends, and a job removes them after
that. The photo of an item is not kept when the customer deletes the account
(BLM-T-0100). How long evidence is kept: Phase 10.

### Blocked words
`moderation/words`: "refuse" stops the request or trip, "check" lets it
through and makes a system report in the same transaction. Each text with words has its own report, so an edit
never hides what was found before. Whole words after
normalising (Arabic marks and letter forms, "ال", "و", capitals). It is a
first filter. It can be bypassed and can hit a harmless item.

### Support
`support_requests` with messages, at most 3 open per person and 20 messages
each. The person sees "Bilmarra support", never a name.

### Identity check: MOCK
`IdentityProvider` has one version, `MockIdentityProvider`. It works only on
the emulators and nothing is really checked. The owner chooses a real
provider later. The app shows "Test version", and asks for no document.

## Consequences
- A suspended person can join again with a new account (BLM-R-0033).
- No migration script was made: no real project exists and the emulators
  start empty. A real project starts with the new shape.
