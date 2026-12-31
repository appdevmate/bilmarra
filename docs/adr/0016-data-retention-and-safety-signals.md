# ADR 0016: Data retention and safety signals

- Status: accepted (Phase 10, 31 Dec 2026). Owner decisions D1 and D2,
  BLM-D-0021. A lawyer must check the times before the launch (BLM-R-0035).

## Data retention (`functions/src/retention.ts`)

- One scheduled job, `dailyRetention`, removes what was kept long enough.
  The table is `docs/data-retention.md`; a test compares it with the code
  and the rules files.
- Not Firestore's own TTL: it leaves subcollections and files behind and
  cannot look for an open report.
- One clock per request: `trip_requests.endedAt`, written in the same
  transaction as the last status. A completed order leaves `closedAt` of the
  request empty, so `closedAt` alone was not enough.
- `trip_requests.detailsKept` is true until the 6-month step is done. So the
  daily query finds only new work, and a run that stopped continues by itself.
- Files and subcollections first, the document last. Trips after their
  requests: the trigger of a deleted trip closes open requests, and then
  there are none.
- An open report or problem is looked up again for each request, just before
  it is removed.
- The job changes no `updatedAt`, no status, no rating and no badge, and
  sends nothing. Tests compare the whole database before and after.
- `dryRun` counts and changes nothing. The first run on a real project must
  be a dry run (Phase 11).
- Known limit: a person who files a report in the same second as the job
  removes that chat keeps the copy of the texts in the report, not the chat, and can lose its
  photos.

## Safety signals (`functions/src/signals.ts`)

- `safety_signals/{uid}` is a list for the admin, made once a day from the
  last 30 days of reports, blocks, problems and ended orders. Never from all
  users. Nothing is done to the person.
- Reports, blocks and problems count each other person once, and only with a
  confirmed phone. The word list is not a person and does not count.
- "Looked at" stores the time. Only events after it count, so the same facts
  do not come back every day. The page then says since when it counts. For the day counters the day itself is left out.
- Refused texts and wrong codes are counted in `safety_counts/{uid}` after
  the refused action, in a write of its own. If it fails, the person sees the
  same answer. At most 50 per day, without the text.
- The limits are in `SIGNAL_RULES` (`functions/src/config.ts`).
- People are told in the app that safety checks exist (Profile > Your data),
  not what the limits are.
