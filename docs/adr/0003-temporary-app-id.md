# ADR 0003: Temporary app ID com.bilmarra.app

- Status: Accepted (owner approved on 14 Dec 2026)

## Context
The plan says the app ID should be com.<owner domain>.bilmarra. The owner has
no domain yet. The ID can change freely until the first store upload; after
release it is permanent.

## Decision
Use `com.bilmarra.app` for the Android applicationId / namespace and the iOS
bundle identifier until the owner confirms the final ID.

## Consequences
- Before the first store upload (Phase 11) the owner must confirm or replace it.
- Changing it later also needs new Firebase app registrations (FlutterFire).
