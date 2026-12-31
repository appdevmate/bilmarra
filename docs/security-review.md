# Security review, Phase 10 (31 Dec 2026)

Checked against OWASP MASVS 2.1. Only the emulators were used: there is no
real Firebase project. Result words: **Passed** (checked, with the test or
file), **Fixed** (in Phase 10), **Listed** (known, accepted or planned),
**Later** (needs a real phone, a Mac or a real project: Phase 11).

Written by the build team. The independent check is in "Company review".

## MASVS

| Area | Point | Result | Where |
|---|---|---|---|
| STORAGE-1 | Data saved on the phone: Firestore cache, trip draft, searches | Passed: cleared at every sign-out and after account deletion (BLM-T-0030), tried again at the next start | `local_cleanup.dart`, `auth_providers.dart`, `account_controller.dart` |
| STORAGE-1 | Android backup | Passed: Firestore data and preferences are left out | `res/xml/*rules.xml` |
| STORAGE-1 | iPhone backup | Later: needs a Mac (BLM-R-0016) | |
| STORAGE-2 | Nothing personal in logs | Fixed: release logs of the app are off, server logs hold codes and ids only; a test blocks new cases | `phase10_logic_test.dart`, `rejoin.test.ts` |
| CRYPTO-1/2 | Own cryptography | Passed: only HMAC-SHA256 and secure random on the server; the key is a function secret | `secrets.ts` |
| AUTH-1 | Sign-in is done by Firebase Auth; the server checks the token for each call | Passed: every callable refuses a guest | `security_callables.test.ts` |
| AUTH-2 | Rights | Passed: every collection and file path x 7 kinds of person; every callable with a guest, and with a stranger when it names something that has an owner | `security_rules.test.ts`, `security_callables.test.ts` |
| AUTH-3 | Sensitive steps need a fresh sign-in | Passed for account deletion (5 minutes) and password change. Adding a phone or an email: Listed, no fresh sign-in is asked (BLM-T-0108). Admin second step: Later (BLM-R-0032) | `account.ts`, `firebase_auth_repository.dart` |
| NETWORK-1 | Encrypted traffic | Passed: clear text only in the debug build, for the emulators | `src/debug/AndroidManifest.xml` |
| NETWORK-2 | Certificate pinning | Listed: not used. Firebase changes its certificates; a wrong pin locks everyone out | |
| PLATFORM-1 | Deep links | Passed: ids are checked by pattern, protected pages ask for sign-in | `app_routes.dart`, `auth_redirect.dart` |
| PLATFORM-2 | Web views | Passed: none. Product links are shown and copied, never opened | |
| PLATFORM-3 | Screens | Listed: the delivery code can be in a screenshot; it works once, for a short time | |
| CODE-1/2 | Old system versions, forced update | Later: minimum version and "update the app" are decided with the store release | |
| CODE-3 | Known weak packages | Fixed: `npm audit` 0 findings (2 before); app and server packages updated | |
| CODE-4 | Input checks | Passed: unknown keys, wrong types and bad ids refused in each callable | `security_callables.test.ts` |
| RESILIENCE | Changed copies of the app | Listed: App Check is on for each callable outside the emulators. The server trusts nothing from the app | `index.ts` |
| PRIVACY-1 | Only needed data | Fixed: exact trip times only with a confirmed phone (D4) | `firestore.rules` |
| PRIVACY-2 | People cannot be followed | Listed: guests see the traveler's name and photo (BLM-R-0014, accepted) | |
| PRIVACY-3/4 | The person knows and decides | Fixed: the delete screen and the privacy text (new version) name what stays, and the 12-month block. Old data goes by itself (`docs/data-retention.md`), and Profile > "Your data" tells what is kept and for how long. Listed: a download of one's own data (by a support question); a lawyer must check the times (BLM-R-0035) | `retention.ts`, `your_data_screen.dart` |

## Attack test
`functions/test/e2e/attacks.e2e.test.ts`: 57 attacks by signed-in people with
the real client on the running emulators (18 writes, 16 reads, 5 files, 18
functions). Each function attack is right except for the attack itself, and
must get the expected kind of refusal. All refused, and the data of the victims did not change.

## Taking over an account
- **Old phone number with a new owner.** The new owner can sign in with an SMS
  code: this is how phone sign-in works. Listed. Help: people are asked to add
  an email; support can close an account. Text for the help page: Phase 11.
- **Change of phone or email.** The app has no change, it only adds one that is
  missing. Someone with an unlocked phone can add their own number to an
  account that has none, and sign in with it later. Listed, BLM-T-0108: ask
  for a fresh sign-in first.
- **A notice to the owner.** Firebase sends an email to the old address when
  the email changes (real project only). No notice for a changed phone:
  Listed, BLM-T-0108.
- **Sign out on all phones.** A password change and account deletion do it. A
  button for it: Listed, BLM-T-0108.

## Everything the app writes itself (no function)

| Write | Limit in the rules | Worst case | Decision |
|---|---|---|---|
| `user_private`: language, 4 switches | own document, exact fields | many writes to one own document | Accepted |
| `saved_locations` | 10 per person, exact fields | many writes to 10 own documents | Accepted |
| `notifications`: read mark | own entries, one field, once | one write per entry | Accepted |
| Storage: 3 upload slots | own slot, JPEG, 2 or 5 MB, one file each | much upload traffic from one account | Accepted; App Check and a budget alert in Phase 11 |

## Secrets
The whole git history (90 commits) was searched for keys, tokens, private keys
and passwords. Found: only the made-up emulator key and passwords of test
people. No `.env`, key store or Firebase file is in git.

## For Phase 11 (real project)
App Check enforcement for Firestore, Storage and sign-in; protection against
guessing emails; SMS only for Qatar with a daily limit; password policy;
second step for the admin; two function secrets, `ORDER_CODE_SECRET` and
`ID_HASH_SECRET` (the second one must never be replaced without a version); budget alert; iPhone backup check;
lawyer check of the 6, 12 and 24 months and of the 12-month block.

## Company review
See `docs/PROGRESS.md`, "Company review, Phase 10".
