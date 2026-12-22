# ADR 0004: App architecture (Phase 1)

- Status: Accepted (flutter-architect review, Phase 1)

## Decision
- Feature-first folders (SPEC section 3): `lib/core`, `lib/shared`,
  `lib/features/<feature>/{presentation,application,domain,data}`.
- domain: plain Dart models and rules (no Flutter imports where possible),
  unit tested. Example: `TripValidator`.
- data: repository interfaces + implementations. Phase 1 has only
  `SampleTripRepository` (MOCK, in memory). Phase 4 adds a Firestore one that
  publishes through a callable function.
- application: Riverpod providers and Notifiers (`TripWizardController`).
- presentation: widgets only; they read providers and never call data sources.
- Routing: GoRouter with redirects for first run (language, onboarding);
  auth guards come in Phase 2.
- Time comes from `clockProvider` so tests are stable.
- Added feature folder `orders` (not in the SPEC section 3 tree): it holds the
  Orders tab now and order tracking in Phase 7. `requests` is added in Phase 5.
  Update (Phase 5 and 7): the Orders tab list is in `requests`; `orders`
  holds the order itself (steps, code, meeting point, problems).
- International trips are filtered out in the application layer
  (`tripsProvider`) while the flag is off.
- Feature flags in `AppConfig` (international trips and restricted categories off).
