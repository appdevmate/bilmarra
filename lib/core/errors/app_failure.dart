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

  /// Name or bio holds a word that is not allowed (Phase 10).
  textNotAllowed,

  /// Name or bio holds a number, a link or a social media name.
  contactInText,
  suspended,

  /// This phone, email or account belonged to a suspended person (Phase 10,
  /// D3). The text stays neutral: it can also be a new owner.
  blocked,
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
