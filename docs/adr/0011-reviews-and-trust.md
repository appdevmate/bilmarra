# ADR 0011: Reviews and the trusted traveler badge (Phase 8)

- Status: Accepted for Phase 8 (owner approved the plan and decisions D1-D5
  on 28 Dec 2026, BLM-D-0018; review results in docs/PROGRESS.md)
- Plan: docs/plans/phase-8-plan.md, sections 3 and 4

## Context
People need a reason to trust someone they never met (SPEC 6, 17). Reviews
must be honest: no revenge reviews, and two friends must not be able to
make a high number with many small orders (BLM-R-0026).

## Decision

### One review per person per completed order
`reviews/{orderId}_{role of the writer}`, made only by `submitReview`,
within 7 days after the order completed. The fixed id refuses a second one.
A review waits until both people wrote or the 7 days end, then it is
published in one transaction, once. The rules answer "denied" for a
waiting, hidden and missing review alike, so nobody learns that one is
waiting. `reportContent` answers `not-found` for all three.

### One person counts once
`rating_votes/{toUid}_{role}_{fromUid}` holds one score per pair: that of
the newest published review. `traveler_stats` holds whole-number sums, so
averages never drift. Publish, hide, show and delete work the vote out
again. There are two averages: as a traveler and as a customer.

### The badge is its own field
`users.isTrustedTraveler`, not `verificationLevel` 3: a "3" would suggest
that the identity check (Level 2, Phase 9) was done. Only `trust.ts` writes
it: after an order completes, a rating or suspension changes, and in a
daily job. Conditions: decision D2 (`TRUST_RULES`). Only people with Level 1
who are active count.

### Account deletion
Reviews about the person go away. Published reviews by the person keep the
stars; text, name and photo are removed, and the writer id becomes a random
id, the same one as on the vote, so an average does not jump and a later
hide still works.

## Consequences
- Friends with many verified accounts can still trade reviews (BLM-R-0028).
- `moderateReview` exists, but has no screen before Phase 9.
