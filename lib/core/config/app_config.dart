/// App-wide configuration and feature flags.
///
/// Feature flags that the spec says must stay off (international trips,
/// restricted categories) are compile-time constants here. Later phases move
/// them to the `app_settings` Firestore document, read-only for clients.
abstract final class AppConfig {
  /// Firebase project ID used with the Local Emulator Suite only.
  static const String firebaseEmulatorProjectId = 'demo-bilmarra';

  /// Phase 1 uses in-memory sample data (MOCK). No backend is connected.
  static const bool useSampleData = true;

  /// International trips: off until legal review (SPEC section 20).
  static const bool internationalTripsEnabled = false;

  /// Restricted categories: off until licensing review (SPEC section 21).
  static const bool restrictedCategoriesEnabled = false;

  /// Launch market currency code (information only; no payments in the app).
  static const String currencyCode = 'QAR';
}
