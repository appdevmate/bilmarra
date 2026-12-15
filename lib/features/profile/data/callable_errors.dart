import 'package:cloud_functions/cloud_functions.dart';

import '../../authentication/domain/auth_failure.dart';

/// Maps a Cloud Functions error to [AuthFailure].
AuthFailure mapFunctionsError(FirebaseFunctionsException e) {
  final AuthFailureCode code = switch ((e.code, e.message)) {
    ('failed-precondition', 'policy-outdated') =>
      AuthFailureCode.policyOutdated,
    ('failed-precondition', 'recent-sign-in-required') =>
      AuthFailureCode.requiresRecentSignIn,
    ('unauthenticated', _) => AuthFailureCode.requiresRecentSignIn,
    ('already-exists', _) => AuthFailureCode.profileExists,
    ('resource-exhausted', _) => AuthFailureCode.tooManyRequests,
    ('unavailable', _) || ('deadline-exceeded', _) => AuthFailureCode.network,
    _ => AuthFailureCode.unknown,
  };
  return AuthFailure(code, '${e.code}: ${e.message}');
}
