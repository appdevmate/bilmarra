# ADR 0013: Admin access, dashboard and audit log

Status: accepted (plan v2 approved by the owner, 29 Dec 2026, BLM-D-0019).

## Context
Reports, problems on hold, trips and people need decisions by the owner
(SPEC 24). The rights of an admin are the strongest in the system.

## Decision

### Who is an admin
The custom claim `admin: true`, given only by `functions/scripts/make_admin.mjs`,
which refuses every project that is not `demo-*`. One role. No button and no
callable gives it. The admin account has no profile; `createProfile` refuses it.

`requireAdmin` starts every admin callable. It checks the claim in the token,
then the live Auth record (claim, not disabled, not revoked), a verified
email, and a sign-in less than 12 hours old. So a removed admin is stopped at
once.

An admin never decides about, or looks into, their own things:
`admin_accounts/{uid}` lists their own app accounts.
The lists show such a report or log entry only as "about your own account":
no id and no reason, because a report id holds the id of the reporter.

### All data goes through callables
Admins get nothing extra in `firestore.rules` or `storage.rules`. The
dashboard reads with `adminOverview`, `adminList`, `adminGet`,
`adminGetPhoto` and `adminRevealContact`. Each returns fixed fields. Lists
never hold contact data. This keeps one place that checks and logs.

### Log
A change and its entry in `admin_audit_logs` are in one transaction. A look
at private data is written first; when that fails, nothing is returned. An
entry has ids, reason and note, never a message, photo, email or number.

### Dashboard
Flutter Web in the same repo: `lib/main_admin.dart` and `lib/features/admin/`,
with its own router, start-up (Auth and Functions only) and language files
(`tool/gen_admin_l10n.dart`). The phone app never imports it (tested), so no
admin screen is in the store builds. Addresses hold ids, a status and dates, never
a search text. The sign-in ends when the browser tab closes. Email, phone and photos
load only after a tap. Debug runs on the owner's PC only: a release build has
no project and shows a message.

The server decides the fields of each page, so the dashboard reads them by
name (`AdminData`) instead of one class per page. A test compares reasons,
statuses and actions with the functions. The backend tests write every
field name to `test/fixtures/admin_contract.json`; the Flutter tests check
their test data and the pages against it. Times are always shown in Qatar
time.

## Consequences
- Before hosting (Phase 11, owner OK): two-step sign-in (BLM-R-0032), App
  Check for the web, a content security policy, no framing.
- One admin is a weak point (BLM-R-0034).
- Every page of private data is one more write.
