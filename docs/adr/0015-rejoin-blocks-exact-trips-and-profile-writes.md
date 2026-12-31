# ADR 0015: Rejoin blocks, exact trips by phone, profile writes on the server

Status: accepted (plan v2 approved by the owner, 31 Dec 2026, BLM-D-0021).
Changes parts of ADR 0005 (profile writes), ADR 0006/0007 (who reads `trips`)
and ADR 0014 (evidence photo, words in names, coming back).

## Decision

### Profile writes
`updateProfile` (20 a day) and `removeProfilePhoto` replace the direct write
of name, area and bio. The rules refuse every client write to `users`.
Reason: rules cannot check blocked words, contact details or a daily limit.
`createProfile` uses the same check.

### Exact times and notes of trips (D4)
`trips` is readable for the traveler (own trips), and for people with a
confirmed phone **in the sign-in token**, a profile and no suspension. All
others read `trips_public` (rounded times, no notes).
- The app chooses the collection by the phone, profile and suspension it
  knows. The token on this phone can be older, so a refusal gets one new token
  and one more try. Only a refusal **with** the new token switches the session
  to the public copy; a failed token is only an error.
- `trips_public` has the same shape, so lists, filters and indexes are the
  same for both (seven indexes each).
- Known limit: one confirmed phone can still collect trips (20 per read).

### People who come back after a suspension (D3)
`rejoin_blocks/{hash}`: HMAC-SHA256 of the confirmed phone, the verified email
and the Google or Apple id. Server only. The key is a function secret with a
version in the id (`v1_`), so a new key can be added later.
- Written at the suspension and again at account deletion, before any data
  goes. Ends 12 months after the deletion.
- Checked in `createProfile`, `refreshVerification`, `publishTrip` and
  `createRequest`, because a phone can be added later.
- An admin can take it away with a note (logged). One contact, when a number
  has a new owner; or all blocks of that person (random `group` id, set at the
  deletion), when the suspension was a mistake. While the suspended account
  still uses the contact, the suspension itself must be lifted.
- An error of Firebase Auth stops the suspension or the deletion: it never
  counts as "no such user". The person sees a neutral text and can write to support without a
  profile.
- Not chosen: keeping the phone number itself (personal data of a deleted
  person), or a hash without a key (8-digit numbers can be guessed quickly).

### Report ids
`reports/{HMAC(reporter, type, target)}`: still one report per person per
target, but an admin cannot test who reported.

## Consequences
- `ID_HASH_SECRET` must not be replaced without a second version: old blocks
  would stop working, and one person could report the same target again.
- The secret must exist before the first deploy (Phase 11 list).
- A lawyer confirms the 12 months before launch.
