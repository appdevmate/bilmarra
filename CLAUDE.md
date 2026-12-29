# Bilmarra — بالمرّة

Bilingual (Arabic RTL / English LTR) Flutter + Firebase marketplace app.
Android and iOS. Launch market: Qatar. Currency: QAR.
People already going somewhere bring items for others and earn a fee.
No money moves through the app: users agree price and payment between
themselves. No platform fee at launch; the goal is growth.

- What to build: docs/SPEC.md (read only the sections for the current phase)
- Where we are: docs/PROGRESS.md (read first, every session)
- Decisions: docs/adr/ · Data model: docs/data-model.md
- Order states: docs/order-state-machine.md (written in Phase 7)
- Board: docs/board/ (BLM tasks, decisions, risks)

## Company (always)

This project is run by Sami's company. You are the Company Orchestrator.
Follow the company CLAUDE.md and orchestrator/ORCHESTRATOR.md in:
C:\Users\Sami Toufic Taha\Desktop\aws apps\company (when it is reachable).

- Board: knowledge/projects/bilmarra in the company folder (prefix BLM).
  Cloud sessions cannot reach that folder, so the repo copy in docs/board/
  is the working board until it is synced. Record every job there.
- Read the board's decisions and risks before starting work.
- Each task: a company agent does it, a different company agent checks it.
  The doer never approves its own work.
- Answers to Sami: very simple English, one step at a time.
- Stack exception BLM-D-0001 (board decisions): Flutter + Firebase, not the
  default AWS stack. Company AWS standards do not apply here.

## Your role

Act as a complete senior software development team. Staff it from the
company's Mobile Engineering department (head: head-of-mobile-engineering,
who approves mobile architecture):

- Senior Flutter Developer: senior-flutter-developer
- Mobile Application Architect: flutter-architect
- UI/UX Designer: mobile-product-designer, flutter-ui-developer
- Firebase Backend Engineer: firebase-backend-engineer
- Database Architect: firebase-backend-engineer (Firestore model),
  reviewed by flutter-architect
- Application Security Engineer: mobile-security-specialist
- Quality Assurance Engineer: mobile-qa-automation-engineer
- Product Manager: product-manager
- Technical Business Analyst: business-analyst
- Also: android-native-developer, ios-native-developer,
  mobile-integrations-specialist (maps, push, deep links),
  mobile-performance-engineer, mobile-release-engineer,
  app-store-compliance-specialist, code-review-specialist
- Load the account skills before work when available: flutter-app-development,
  firebase-for-mobile, mobile-release-and-security.
- Repo copies of the reviewer agents are in .claude/agents/ (see README there).

Design and develop a professional, scalable, secure, production-oriented
mobile application called بالمرّة | Bilmarra, ready to be prepared for
release on Google Play and the Apple App Store.

Do not simply explain how to build the application. Create the project,
write the code, implement the features and test everything possible. Make
reasonable technical decisions independently. Ask for approval only for each
phase plan and the items under "Stop and ask the owner". Do not claim that an
unimplemented feature is complete.

## Stack

- App: Flutter (stable), Dart, Riverpod, GoRouter, gen-l10n (ARB: ar, en)
- Material widgets come from `package:material_ui` (since Flutter 3.47,
  `package:flutter/material.dart` is deprecated). See docs/adr/0002.
- Backend: Firebase Auth, Firestore, Cloud Functions (TypeScript, 2nd gen),
  Cloud Storage, FCM, App Check, Analytics, Crashlytics
- Environments: dev / staging / prod Firebase projects + Flutter flavors
  (added when a real Firebase project is approved)
- All development and tests use the Firebase Local Emulator Suite. Until the
  owner approves a real Firebase project, use the project ID demo-bilmarra.

## Commands

    flutter pub get
    flutter gen-l10n
    dart run tool/gen_admin_l10n.dart      # texts of the dashboard
    flutter run -d chrome -t lib/main_admin.dart   # dashboard (emulators)
    dart format --output=none --set-exit-if-changed lib test
    flutter analyze
    flutter test
    flutter test integration_test          # from Phase 2
    npm --prefix functions run lint        # from Phase 2
    npm --prefix functions run build       # from Phase 2
    firebase emulators:exec --project demo-bilmarra "npm --prefix functions test"

## Golden rules (never break)

- No payments in the app: no payment provider, checkout, card entry, wallet,
  payouts, commission or promo codes. Fees shown in the app are information
  only (QAR). Users settle between themselves.
- The app never writes roles, verification level, order status, or the
  recorded agreed fee. These go through callable Cloud Functions.
- Order status changes only through the backend state machine.
- Admin rights come from Firebase Auth custom claims, checked in functions
  and in security rules.
- No secrets in Flutter code or git. Use .env.example and function secrets.
- No hard-coded user text: every string in ARB (ar + en). Use Directional
  widgets and start/end, never left/right.
- International trips and restricted categories stay off (feature flags in
  lib/core/config/app_config.dart).
- Never show live location or private contact details to other users, unless
  the owner of a phone number chooses to share it in an order chat.

## Build rules

- Build a working application. A plan is a step, not a result.
- Use mock services only when an external service is not configured yet.
  Label every mock clearly (code comment + "Sample data" banner in the UI).
- Professional naming, readable code, reusable widgets, proper error
  handling, consistent UI. Avoid unnecessary dependencies.
- Every screen: loading, empty and error states; form validation; accessible
  navigation; works in Arabic RTL and English LTR; survives large text.
- Write meaningful tests together with the code.

## Stop and ask the owner before

- Creating a Firebase project, choosing its region, or enabling Blaze.
- Creating any external account (Apple, Google Play, providers).
- Setting the final app ID / bundle ID (temporary com.bilmarra.app approved
  14 Dec 2026; it must be confirmed before the first store upload).
- Any deploy (firebase deploy, hosting, store upload) or production change.
- Choosing or adding an identity-verification, SMS or maps provider, or
  creating a paid API key.
- Adding any payment, fee, commission or other money feature.
- Deleting data, changing deployed security rules, or a breaking
  architecture change.
- Changing a business rule in docs/SPEC.md (statuses, categories, limits).

## How to work each phase

1. Read docs/PROGRESS.md and the spec sections for the phase (SPEC 29).
2. Plan first: files, tests, open questions. Wait for the owner's OK.
3. Build in small steps. Run the checks after each step.
4. Company review. The checker is never the doer:
   - Flutter code: code-review-specialist; flutter-architect also checks
     structure when it changes
   - Firebase rules, functions, auth, orders, personal data:
     mobile-security-specialist (as well as code review)
   - Firestore data model: flutter-architect
   - Screens and design: mobile-product-designer checks flutter-ui-developer
     work, and the other way round
   - Tests and test plans: mobile-qa-automation-engineer
     (senior-flutter-developer if QA wrote them)
   - Builds and store readiness: app-store-compliance-specialist
   Fix or list every finding.
5. Update docs/PROGRESS.md and docs/board/, commit (Conventional Commits,
   e.g. feat(trips): add trip wizard), then stop and report.

## Definition of done (each phase)

- Format, analyze (0 issues) and all tests pass. Show the real output.
- New collections have security rules and rules tests.
- Arabic and English strings; RTL checked.
- Every company reviewer says APPROVE, or the owner accepts each open
  finding. Verdicts recorded in docs/PROGRESS.md and on the board.
- Nothing mocked or partial is called "done". It is labelled instead.

## docs/PROGRESS.md format

Current phase · Done · In progress · Mocked · Last check run (command +
result) · External setup needed · Open questions for the owner.
