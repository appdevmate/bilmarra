# How long data is kept

Owner decision D1 (31 Dec 2026, BLM-D-0021). A lawyer must check these times
before the launch (BLM-R-0035). Built in `functions/src/retention.ts`
(job `dailyRetention`, every day at 04:30 Qatar time), ADR 0016.
`functions/test/retention.test.ts` fails when a collection or a storage
folder has no row here.

"End" of a request: the time its order ended, or the time the request closed
when there was no order (`trip_requests.endedAt`). Months are calendar
months: what ended on 1 January is due on 1 July.

Never removed by the job, whatever its age:
- a request, chat, order or trip that an **open report** names;
- a request with an **open problem**;
- everything that has not ended.

## Collections

| Collection | Kept | How it goes |
|---|---|---|
| `users` | until the account is deleted | deleteMyAccount |
| `user_private` | until the account is deleted | deleteMyAccount |
| `traveler_verifications` | until the account is deleted | deleteMyAccount |
| `trips` | 24 months after the return time, and not before its requests are gone | dailyRetention |
| `trips_public` | while the trip is open | trigger onTripWritten |
| `places` | always (public places, no personal data) | - |
| `trip_requests` | description, link, brand, instructions and photo path 6 months after the end; the rest 24 months | dailyRetention |
| `offers` | notes 6 months after the end; the rest 24 months | dailyRetention |
| `orders` | 24 months after the end. The meeting address is cleared at the handover | dailyRetention |
| `events` | with the order | dailyRetention |
| `order_secrets` | until the order ends | writeMove |
| `conversations` | last message 6 months after the end; the empty chat 24 months | dailyRetention |
| `messages` | chat: 6 months after the end. Help question: with the question | dailyRetention |
| `shared_phones` | until the chat closes | order and request moves |
| `chat_state` | until the account is deleted; the count of an emptied chat is removed | dailyRetention, deleteMyAccount |
| `blocks` | until unblocked or one account is deleted | unblockUser, deleteMyAccount |
| `reviews` | until the reviewed person deletes the account. When the writer does, the text and the name go and the stars stay under a random id (ADR 0011) | deleteMyAccount |
| `rating_votes` | as the reviews | deleteMyAccount |
| `traveler_stats` | until the account is deleted | deleteMyAccount |
| `trust_pairs` | until the account is deleted | deleteMyAccount |
| `notifications` | 30 days | notificationLifecycle |
| `push_devices` | 60 days after the last use | notificationLifecycle |
| `push_claims` | 2 days | notificationLifecycle |
| `push_log` | emulator only | - |
| `alert_counts` | 30 days after the last use | dailyRetention |
| `rate_limits` | 30 days after the last use | dailyRetention |
| `invite_codes` | until the account is deleted | deleteMyAccount |
| `referrals` | 24 months | dailyRetention |
| `disputes` | 12 months after the decision, also after an account deletion | dailyRetention |
| `reports` | 12 months after the decision, also after an account deletion | dailyRetention |
| `private` | with its problem or identity check | dailyRetention, deleteMyAccount |
| `favorites` | until the account is deleted | deleteMyAccount |
| `favorite_counts` | until the account is deleted | deleteMyAccount |
| `saved_locations` | until the account is deleted | deleteMyAccount |
| `app_settings` | always (no personal data) | - |
| `moderation` | always (the blocked words, no personal data) | - |
| `audit_log` | 24 months | dailyRetention |
| `account_deletions` | 24 months (no personal data) | dailyRetention |
| `admin_audit_logs` | 24 months; notes 12 months | dailyRetention |
| `admin_accounts` | while the person is an admin | make_admin.mjs |
| `account_status` | until the account is deleted | deleteMyAccount |
| `sanctions` | until 12 months after the account was deleted; notes 12 months, or until the deletion | dailyRetention |
| `rejoin_blocks` | 12 months after the account was deleted | dailyCleanup |
| `support_requests` | 12 months after it was closed, or until the account is deleted | dailyRetention, deleteMyAccount |
| `safety_signals` | while a signal is true; a "Looked at" mark 30 days; at the latest until the account is deleted | dailyCleanup, deleteMyAccount |
| `safety_counts` | 30 days after the last use, or until the account is deleted | dailyRetention, deleteMyAccount |

## Storage folders

| Folder | Kept | How it goes |
|---|---|---|
| `users/` | until the photo or the account is deleted | removeProfilePhoto, deleteMyAccount |
| `avatar_uploads/` | about 24 hours | tripLifecycle |
| `chat_uploads/` | about 24 hours | tripLifecycle |
| `request_uploads/` | about 24 hours | tripLifecycle |
| `chat_photos/` | 6 months after the end | dailyRetention |
| `request_photos/` | 6 months after the end | dailyRetention |
| `evidence/` | reports and problems: 12 months after the decision. Orders: until the order ends | dailyRetention, notificationLifecycle |

## Not decided yet

- Accounts that nobody uses for years, and backups: Phase 11, with the lawyer.
- A help question that was answered but never closed has no end. The admin
  must close it on the dashboard.
- `dailyRetention` cannot be undone. Before the first run on a real project,
  count first (`runRetention(now, { dryRun: true })`), Phase 11. The dry run
  counts a trip as gone when all its requests would be gone.
