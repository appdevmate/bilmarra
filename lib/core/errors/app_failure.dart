/// Reasons an account or profile action can fail (sign-in, profile and
/// account callables). Screens turn these into ar/en text. Named AppFailure
/// (was AuthFailure) because profile and account errors use it too
/// (BLM-T-0031). Trip actions have their own TripActionFailure.
enum AppFailureCode {
  /// Wrong email or password. Deliberately one message for both, so nobody
  /// can find out which emails have accounts.
  invalidCredentials,
  emailInUse,
  weakPassword,
  invalidEmail,
  invalidPhone,
  invalidCode,
  codeExpired,
  tooManyRequests,
  network,
  requiresRecentSignIn,
  credentialInUse,
  cancelled,
  notAvailable,
  policyOutdated,
  profileExists,
  unknown,
}

class AppFailure implements Exception {
  const AppFailure(this.code, [this.detail]);

  final AppFailureCode code;

  /// Developer detail for logs. Never shown to users.
  final String? detail;

  @override
  String toString() => 'AppFailure($code${detail == null ? '' : ', $detail'})';
}
