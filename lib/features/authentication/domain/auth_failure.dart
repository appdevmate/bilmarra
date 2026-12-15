/// Reasons an account action can fail. Screens turn these into ar/en text.
enum AuthFailureCode {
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

class AuthFailure implements Exception {
  const AuthFailure(this.code, [this.detail]);

  final AuthFailureCode code;

  /// Developer detail for logs. Never shown to users.
  final String? detail;

  @override
  String toString() => 'AuthFailure($code${detail == null ? '' : ', $detail'})';
}
