# BLM tasks

| ID | Task | Doer | Checker | Status |
|---|---|---|---|---|
| BLM-T-0001 | Phase 0 environment check | Orchestrator | Owner | Completed |
| BLM-T-0002 | Phase 1 plan | product-manager, flutter-architect | Owner | Completed (approved 14 Dec 2026) |
| BLM-T-0003 | Project rules, SPEC, settings, reviewer agents, ADRs | Orchestrator | flutter-architect | Completed |
| BLM-T-0004 | Flutter project, app ID, folders, dependencies | senior-flutter-developer | flutter-architect | Completed |
| BLM-T-0005 | Routing and 5-tab shell | senior-flutter-developer | code-review-specialist | Completed |
| BLM-T-0006 | Theme light/dark, font, logo | flutter-ui-developer | mobile-product-designer | Completed |
| BLM-T-0007 | Arabic/English localization, RTL | flutter-ui-developer | mobile-product-designer | Completed |
| BLM-T-0008 | Splash, language, onboarding | flutter-ui-developer | mobile-product-designer | Completed |
| BLM-T-0009 | Home screen and trip cards (sample data) | flutter-ui-developer | mobile-product-designer, code-review-specialist | Completed |
| BLM-T-0010 | Trip wizard (10 steps) and validator | senior-flutter-developer | code-review-specialist | Completed |
| BLM-T-0011 | Data model draft | firebase-backend-engineer | flutter-architect | Completed |
| BLM-T-0012 | Tests (66) | senior-flutter-developer | mobile-qa-automation-engineer | Completed |
| BLM-T-0013 | Android emulator check of Phase 1 | Owner | mobile-qa-automation-engineer | Completed (passed 15 Dec 2026, Pixel 10 Pro XL, Android 17) |
| BLM-T-0014 | Release signing config | mobile-release-engineer | app-store-compliance-specialist | Backlog (Phase 11) |
| BLM-T-0015 | Low test gaps: retry tap test, Arabic full publish test, past date via picker | mobile-qa-automation-engineer | senior-flutter-developer | Backlog (Phase 4) |
| BLM-T-0016 | Shrink "I'm Going" button to an icon while scrolling (optional polish) | flutter-ui-developer | mobile-product-designer | Completed (Phase 3) |
| BLM-T-0017 | Phase 2 plan (sign-in and accounts), docs/plans/phase-2-plan.md | product-manager, business-analyst | flutter-architect, mobile-security-specialist (both CHANGES REQUESTED, all applied in v2), then Owner | Completed (owner approved 15 Dec 2026, BLM-D-0009) |
| BLM-T-0018 | Firebase start-up, emulator config, ADR 0005 | senior-flutter-developer | flutter-architect | Completed |
| BLM-T-0019 | Firestore and Storage rules + rules tests | firebase-backend-engineer | mobile-security-specialist | Completed |
| BLM-T-0020 | Callables createProfile, refreshVerification, deleteMyAccount + tests | firebase-backend-engineer | mobile-security-specialist, code-review-specialist | Completed |
| BLM-T-0021 | Sign-in screens (email, phone, Google, Apple test accounts) and router guard | senior-flutter-developer | code-review-specialist | Completed |
| BLM-T-0022 | Complete / edit profile, photo, saved addresses | flutter-ui-developer | mobile-product-designer, code-review-specialist | Completed |
| BLM-T-0023 | Account and security, Level 1 steps, delete account | senior-flutter-developer | code-review-specialist, mobile-security-specialist | Completed |
| BLM-T-0024 | Arabic/English strings and RTL for Phase 2 | flutter-ui-developer | mobile-product-designer | Completed |
| BLM-T-0025 | Tests: unit, widget, Arabic large text, rules, functions, client e2e | senior-flutter-developer, firebase-backend-engineer | mobile-qa-automation-engineer | Completed |
| BLM-T-0026 | Company review round 2 and fixes | Orchestrator | 5 reviewers | Completed (all APPROVE) |
| BLM-T-0027 | Owner emulator check of Phase 2 (incl. integration_test on device) | Owner | mobile-qa-automation-engineer | Completed (passed 15 Dec 2026 after 2 fixes) |
| BLM-T-0028 | Official Google / Apple sign-in button styles | flutter-ui-developer | app-store-compliance-specialist | Backlog (before store release) |
| BLM-T-0029 | Arabic InfoPlist.strings for iOS permission texts | ios-native-developer | mobile-product-designer | Backlog (Phase 11) |
| BLM-T-0030 | Clear the Firestore offline cache after account deletion | senior-flutter-developer | code-review-specialist | Backlog (Phase 10) |
| BLM-T-0031 | Move SessionStatus to its own file; AppFailure naming | senior-flutter-developer | flutter-architect | Completed (Phase 4) |

| BLM-T-0032 | Phase 3 plan (home and trip discovery), docs/plans/phase-3-plan.md | product-manager, business-analyst | flutter-architect, mobile-security-specialist (APPROVE after 3 rounds, v3), then Owner | Completed (owner approved 15 Dec 2026, BLM-D-0009) |
| BLM-T-0033 | Backend: trips/places/favorites/reports rules, indexes, setFavorite + reportContent, seed script | firebase-backend-engineer | mobile-security-specialist, code-review-specialist | Completed |
| BLM-T-0034 | Data layer: Firestore trips repository, chunked paging, search controller, ADR 0006 | senior-flutter-developer | flutter-architect, code-review-specialist | Completed |
| BLM-T-0035 | Home, search, results, filters, map, details, report, favorites, traveler profile screens | flutter-ui-developer | mobile-product-designer, code-review-specialist | Completed |
| BLM-T-0036 | Arabic/English strings and RTL for Phase 3 | flutter-ui-developer | mobile-product-designer | Completed |
| BLM-T-0037 | Tests: unit, widget (ar/en, 2x text, privacy), rules, functions, indexes, discovery e2e | senior-flutter-developer, firebase-backend-engineer | mobile-qa-automation-engineer | Completed |
| BLM-T-0038 | Company review rounds 1-3 and fixes | Orchestrator | 5 reviewers | Completed |
| BLM-T-0039 | Owner emulator check of Phase 3 (en + ar, paging, map, large text) | Owner | mobile-qa-automation-engineer | Completed (passed 16 Dec 2026 after 1 fix: sign-in return path, commit 4a7e824) |
| BLM-T-0040 | PublicProfile.isSample + Sample banner on Favorites and traveler header | senior-flutter-developer | mobile-product-designer | Completed (Phase 4) |
| BLM-T-0041 | Clean up other users' favorites of a deleted user (with BLM-R-0010 trigger) | firebase-backend-engineer | mobile-security-specialist | Completed (Phase 4) |
| BLM-T-0042 | Publish callable refuses international trips while the flag is off | firebase-backend-engineer | mobile-security-specialist | Completed (Phase 4) |
| BLM-T-0043 | Low test gaps: favorites limit/rate-limit messages, report note limit, MAX-1 favorite, concurrent setFavorite, more Arabic screen tests, failed refresh with 'nearest' sort and >100 trips | mobile-qa-automation-engineer | senior-flutter-developer | Completed (Phase 5, 20 Dec 2026): favorites messages, report note limit, favorite at limit-1, two saves at once; QA APPROVE |
| BLM-T-0044 | Revisit search (service vs device filters) with real numbers | flutter-architect | head-of-mobile-engineering | Backlog (Phase 10) |
| BLM-T-0045 | Sign the user out when their account no longer exists (invalid refresh token, e.g. emulator restart or deleted elsewhere) | senior-flutter-developer | mobile-security-specialist | Completed (Phase 4) |
| BLM-T-0046 | Map: group pins that overlap near Doha | flutter-ui-developer | mobile-product-designer | Completed (Phase 4) |
| BLM-T-0047 | Phase 4 plan (trip publishing), docs/plans/phase-4-plan.md | product-manager, business-analyst | flutter-architect, mobile-security-specialist (APPROVE after 2 rounds, v2), then Owner | Completed (owner approved 16 Dec 2026, BLM-D-0011) |
| BLM-T-0048 | Backend: trip callables, scheduled job, guest copy trigger, profile sync, deletion cleanup, rules, indexes | firebase-backend-engineer | mobile-security-specialist, code-review-specialist | Completed |
| BLM-T-0049 | App: MyTripsRepository, wizard publish/edit, draft on phone, phone gate, My trips, owner actions, TripActions | senior-flutter-developer | flutter-architect, code-review-specialist | Completed |
| BLM-T-0050 | Screens and strings: My trips, owner actions, dialogs, map pin groups, Sample banner, Arabic wording | flutter-ui-developer | mobile-product-designer | Completed |
| BLM-T-0051 | Tests: unit, widget (ar/en, 2x), rules, backend (limits, races, job), e2e (publish, search, guest copy) | senior-flutter-developer, firebase-backend-engineer | mobile-qa-automation-engineer | Completed |
| BLM-T-0052 | Company review rounds 1-2 and fixes (all 5 APPROVE) | Orchestrator | 5 reviewers | Completed |
| BLM-T-0053 | Owner emulator / phone check of Phase 4 (en + ar, publish, edit, cancel, tick) | Owner | mobile-qa-automation-engineer | Completed (passed 20 Dec 2026 after 1 fix, commit 8b2bd1f) |
| BLM-T-0054 | Move SampleTripRepository / SampleMyTripsRepository to test/ | senior-flutter-developer | flutter-architect | Completed (Phase 5, 20 Dec 2026; architect APPROVE) |
| BLM-T-0055 | Widget test: full Arabic edit flow at 2x text; integration test of publish on a device | mobile-qa-automation-engineer | senior-flutter-developer | Arabic edit at 2x done (widget test, Phase 5); device publish test listed in PROGRESS (needs a device) |
| BLM-T-0056 | Check Android backup exclusions on a real build (adb bmgr backupnow) | app-store-compliance-specialist | mobile-security-specialist | Backlog (before release) |
| BLM-T-0057 | Emulator integration test: places offline with empty cache shows an error | mobile-qa-automation-engineer | senior-flutter-developer | Not doable in cloud (no Android SDK); Phase 4 widget test stands in; listed in PROGRESS for a device run |
| BLM-T-0058 | Fix: no connection showed "no places" in the wizard; search retry reloads places | senior-flutter-developer | code-review-specialist (APPROVE) | Completed (20 Dec 2026) |
| BLM-T-0059 | Phase 5 plan (item requests and fee agreement), docs/plans/phase-5-plan.md | product-manager, business-analyst | flutter-architect, mobile-security-specialist (APPROVE after 2 rounds, v2), then Owner | Approved by owner (20 Dec 2026, BLM-D-0014) |
| BLM-T-0060 | Phase 5 backend: request and offer callables, job, rules, indexes, deletion/suspension | firebase-backend-engineer | mobile-security-specialist, code-review-specialist, flutter-architect (APPROVE) | Completed (20 Dec 2026) |
| BLM-T-0061 | Phase 5 app: request form, request page, My requests tab, trip owner's Requests button | senior-flutter-developer, flutter-ui-developer | code-review-specialist, flutter-architect, mobile-product-designer (APPROVE) | Completed (20 Dec 2026) |
| BLM-T-0062 | Phase 5 tests: backend, rules, e2e, unit, widget (en, ar, 2x) | senior-flutter-developer | mobile-qa-automation-engineer (APPROVE) | Completed (20 Dec 2026) |
| BLM-T-0063 | Phase 5 owner phone check with two accounts | Owner | - | Done: passed 21 Dec (2 fixes, BLM-T-0065) |
| BLM-T-0065 | Fix phone-check findings: form hint gap, distance label names "your area" | flutter-ui-developer | code-review-specialist, mobile-product-designer | Approved |
| BLM-T-0064 | Re-encode item photos on the server / strip EXIF before public launch (BLM-R-0020) | firebase-backend-engineer | mobile-security-specialist | Completed in Phase 6 (21 Dec 2026, sharp re-encode, APPROVE) |
| BLM-T-0066 | Phase 6 plan (chat), docs/plans/phase-6-plan.md | product-manager, business-analyst | flutter-architect, mobile-security-specialist (2 rounds, v2.1 text fixes applied), then Owner | Approved by owner (21 Dec 2026, BLM-D-0016) |
| BLM-T-0067 | Phase 6 backend: chat callables, rules, server photo re-encode, block, report, account deletion | firebase-backend-engineer | mobile-security-specialist (APPROVE round 2), code-review-specialist | Completed (21 Dec 2026) |
| BLM-T-0068 | Phase 6 app: chat screen, unread badges, share number, block, report, blocked people | senior-flutter-developer, flutter-ui-developer | code-review-specialist (APPROVE round 3), mobile-product-designer (APPROVE round 2), flutter-architect (APPROVE) | Completed (21 Dec 2026) |
| BLM-T-0069 | Phase 6 tests: backend, rules, e2e, unit, controller, widget (en, ar, 2x) | senior-flutter-developer | mobile-qa-automation-engineer (APPROVE round 2) | Completed (21 Dec 2026) |
| BLM-T-0070 | Phase 6 owner phone check with two accounts | Owner | - | Done: passed 22 Dec (2 fixes, BLM-T-0074, BLM-T-0075) |
| BLM-T-0071 | Phase 6 low review items: logger spy for numbers; strict key list tests for all chat callables; audit for share/stop/unblock; storage `removed` test; huge-image test on chat path; receipt option hidden for customer test; screen-reader label test; Chat button count said twice; Arabic number alignment check; uid format note in storage rules; upload slot not cleared on failed send (expires) | senior-flutter-developer, firebase-backend-engineer | mobile-qa-automation-engineer, code-review-specialist | Backlog |
| BLM-T-0072 | Re-encode or confirm no profile photos from before Phase 6 exist (real project) | firebase-backend-engineer | mobile-security-specialist | Backlog (before launch) |
| BLM-T-0073 | Phase 7: move chat open / receipt / share checks behind one helper that reads the order | firebase-backend-engineer | flutter-architect | Completed (22 Dec, chatAccess in functions/src/chat.ts) |
| BLM-T-0074 | Phone-check fix: "Fee agreed" card said chat is coming soon | flutter-ui-developer | mobile-product-designer (APPROVE) | Approved |
| BLM-T-0075 | Phone-check fix: progress bar while share / stop sharing / block runs | flutter-ui-developer | code-review-specialist (APPROVE) | Approved |
| BLM-T-0076 | Phase 7 plan (orders and delivery), docs/plans/phase-7-plan.md and docs/order-state-machine.md | product-manager, business-analyst | flutter-architect, mobile-security-specialist (APPROVE after 3 rounds, v2.1), then Owner | Approved by owner (22 Dec 2026, BLM-D-0017) |
| BLM-T-0077 | Phase 7 backend: order moves, callables, job, delivery code, problems, rules (with BLM-T-0073) | firebase-backend-engineer | mobile-security-specialist, code-review-specialist, flutter-architect | Completed (22 Dec, round 2) |
| BLM-T-0078 | Phase 7 app: order page, handover, meeting point, problem screens, Orders list status | senior-flutter-developer, flutter-ui-developer | code-review-specialist, mobile-product-designer, flutter-architect | Completed (22 Dec, round 2) |
| BLM-T-0079 | Phase 7 tests: table-generated moves, rules, e2e, unit, widget (en, ar, 2x) | senior-flutter-developer, firebase-backend-engineer | mobile-qa-automation-engineer | Completed (22 Dec, round 2) |
| BLM-T-0080 | Phase 7 owner phone check with two accounts (passed 28 Dec 2026) | Owner | - | Completed |
| BLM-T-0081 | Phase 7 small leftovers: keep a typed note when the other person reports first; firestore index exemptions for orders; Arabic 200 % test for two more questions; system events with traveler deletion at every status and a removed trip | senior-flutter-developer, firebase-backend-engineer | code-review-specialist | Review (done in Phase 8, 28 Dec) |
| BLM-T-0082 | Phase 7 phone check fixes: "You both agreed." as a green label with a check mark; view choice (customer/traveler) forgotten at sign-out; the reporter no longer sees "You added your side." | senior-flutter-developer | code-review-specialist, mobile-product-designer (both APPROVE) | Completed |
| BLM-T-0083 | Phase 7 phone check fix: "I got it" no longer shortens the time that a hold gave to report a problem | firebase-backend-engineer | mobile-security-specialist, code-review-specialist (both APPROVE) | Completed |
| BLM-T-0084 | Phase 8 plan (reviews and notifications), docs/plans/phase-8-plan.md | product-manager, business-analyst | flutter-architect, mobile-security-specialist (2 rounds, all findings applied), then Owner | Approved by owner (28 Dec 2026, BLM-D-0018) |
| BLM-T-0085 | Phase 8 backend: reviews, trust badge, notifications, push with a test sender, reminders, trip alerts, invites, rules, account deletion | firebase-backend-engineer, mobile-integrations-specialist | mobile-security-specialist, code-review-specialist, flutter-architect | Completed (28 Dec 2026, all 5 reviewers APPROVE) |
| BLM-T-0086 | Phase 8 app: review page, reviews on profiles, notification list, banner, switches, push client (off on the emulators), invite page | senior-flutter-developer, flutter-ui-developer | code-review-specialist, mobile-product-designer, flutter-architect | Completed (28 Dec 2026, all 5 reviewers APPROVE) |
| BLM-T-0087 | Phase 8 tests: backend, rules, e2e, unit, widget (en, ar, 2x) | senior-flutter-developer, firebase-backend-engineer | mobile-qa-automation-engineer | Completed (28 Dec 2026, all 5 reviewers APPROVE) |
| BLM-T-0088 | Bug found in Phase 8: on a small phone, scrolled-away fields of "Complete your profile" were not checked on Save | senior-flutter-developer | code-review-specialist | Completed (28 Dec 2026, all 5 reviewers APPROVE) |
| BLM-T-0089 | Phase 8 owner phone check with two accounts, also the 4 Phase 7 fixes (BLM-T-0082, BLM-T-0083) | Owner | - | Completed (29 Dec 2026, passed) |
| BLM-T-0090 | Test real push on a phone (needs a real Firebase project; iPhone also an Apple account and a Mac) | mobile-integrations-specialist | mobile-security-specialist | Blocked (owner approval) |
| BLM-T-0091 | Push on and off on the phone must run one after another (a slow turn-off of the last user can remove the mark of the next user). Low; fix before a real Firebase project is connected | mobile-integrations-specialist | mobile-security-specialist | Backlog |
| BLM-T-0092 | Phase 8 test leftovers (Low): inbox check when a problem closes on a final order; review page when the order cannot be read; exact message texts for the invite code; fake list refuses read entries and the single-write fallback; exact Arabic text per page, "too late" page in Arabic at 200 % | senior-flutter-developer | mobile-qa-automation-engineer | Backlog |
| BLM-T-0093 | Small fixes from the Phase 8 phone check: status label colours, spacing, star rows, text direction of typed text, Arabic word for a full trip, emulator tick storage host | flutter-ui-developer, senior-flutter-developer | mobile-product-designer, code-review-specialist | Completed (29 Dec 2026, both APPROVE; part of the Phase 9 phone check, 31 Dec 2026) |
| BLM-T-0094 | Phase 9 plan (admin dashboard), docs/plans/phase-9-plan.md | product-manager, business-analyst | flutter-architect, mobile-security-specialist (2 rounds, all findings applied), then Owner | Approved by owner (29 Dec 2026, BLM-D-0019) |
| BLM-T-0095 | Phase 9 backend: admin guard and log, suspension, reports, problems, blocked words, evidence photos, support, mock identity check, numbers, rules | firebase-backend-engineer | mobile-security-specialist, code-review-specialist, flutter-architect | Completed (29 Dec 2026, all reviewers APPROVE) |
| BLM-T-0096 | Phase 9 app: Help, support, suspended banner, report a person, identity check (test version) | senior-flutter-developer, flutter-ui-developer | code-review-specialist, mobile-product-designer | Completed (29 Dec 2026, all reviewers APPROVE) |
| BLM-T-0097 | Phase 9 dashboard website (Flutter Web) | senior-flutter-developer, flutter-ui-developer | flutter-architect, code-review-specialist, mobile-product-designer | Completed (29 Dec 2026, all reviewers APPROVE) |
| BLM-T-0098 | Phase 9 tests: backend, rules, e2e, app, dashboard, browser run | senior-flutter-developer, firebase-backend-engineer | mobile-qa-automation-engineer | Completed (29 Dec 2026, all reviewers APPROVE) |
| BLM-T-0099 | Phase 9 owner check: dashboard in Chrome, app on the phone, also BLM-T-0093 and dark mode | Owner | - | Completed (31 Dec 2026, all steps passed) |
| BLM-T-0100 | Item photo of a reported or disputed request is lost when the customer deletes the account. Keep a copy like chat photos (Low) | firebase-backend-engineer | mobile-security-specialist | Backlog (Phase 10) |
| BLM-T-0101 | Phone app: white text on the brand green #16A085 is 3.3:1. Use a darker green for buttons, and check green text (also the fee label on the trip card, the selected tab and text buttons) in light and dark mode, like the dashboard (needs the owner's OK: brand colour) | flutter-ui-developer | mobile-product-designer | Closed, not done: the owner keeps the green (31 Dec 2026, BLM-D-0020) |
| BLM-T-0102 | A report id holds the reporter's id, so an admin who knows a uid can test if that person reported the admin's own app account. Also, the log shows an admin how a report made by the admin's own app account was decided. Use a secret or random id and hide those log rows, before a second admin is added (Low) | firebase-backend-engineer | mobile-security-specialist | Backlog (Phase 10) |
| BLM-T-0103 | Dashboard leftovers (Low): the "Cancelled" filter also shows expired orders; Back after a jump of two pages in the browser; "Load more" starts again after opening an item; a note on a report stays when the reporter deletes the account. On the phone's trip card: a name like "Mariam H." in Arabic, and the gold star beside "New traveler" | senior-flutter-developer, firebase-backend-engineer | code-review-specialist, flutter-architect | Backlog (Phase 10) |
| BLM-T-0104 | Phase 9 test leftovers (Low): field names per page in the contract check; sign-out with two refusals at the same moment; dashboard pictures in Arabic, dark and 200 % text; Customer/Traveler switch on Profile is tight at 200 % text | senior-flutter-developer, flutter-ui-developer | mobile-qa-automation-engineer, mobile-product-designer | Backlog (Phase 10) |
| BLM-T-0105 | Dark mode bug on Home: category names kept the light colour after a theme change. Fixed by reading the theme in `build`, with a test. The root cause in the list is not known: find it (Low) | senior-flutter-developer | code-review-specialist (APPROVE), mobile-product-designer (APPROVE) | Fix done, root cause Backlog (Phase 10) |
| BLM-T-0106 | Design leftovers from the dark mode pictures (Low): dark greys look brown beside the blue-green; formal Arabic plurals in app_ar.arb ("المحظورون", "المسافرون", "المسافرون الموثّقون فقط"); uneven spacing on Profile; check trip details, chat, order steps, trip wizard and map in dark mode | flutter-ui-developer | mobile-product-designer | Backlog (Phase 10) |
| BLM-T-0107 | Phase 10 plan (docs/plans/phase-10-plan.md) | product-manager, mobile-qa-automation-engineer | flutter-architect (APPROVE round 2), mobile-security-specialist (APPROVE round 2) | Waiting for the owner's OK (31 Dec 2026) |
