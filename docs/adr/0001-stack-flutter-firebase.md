# ADR 0001: Stack is Flutter + Firebase (board decision BLM-D-0001)

- Status: Accepted (owner plan v2, 14 Dec 2026)
- Deciders: Sami (owner); flutter-architect; head-of-mobile-engineering

## Context
The company default stack is AWS serverless + Angular. Bilmarra is a mobile-first
marketplace for Android and iOS that needs auth, realtime chat, push and offline
caching from day one, with a small team and a growth-first launch.

## Decision
Use Flutter (Dart) for the app and Firebase (Auth, Firestore, Cloud Functions
TypeScript 2nd gen, Storage, FCM, App Check) for the backend. Company AWS
standards do not apply to this project.

Note: the plan document labels this decision JMK-D-0001 (old project prefix).
The correct label is BLM-D-0001.

## Consequences
- One codebase for both stores; Firestore realtime fits chat and order tracking.
- Cloud Functions and a new Storage bucket need the Blaze plan to deploy (owner
  approval). Until then everything runs on the Emulator Suite (demo-bilmarra).
- Region proposal me-central1 (Doha) must be confirmed before a real project.
