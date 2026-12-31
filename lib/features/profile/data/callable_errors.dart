import 'package:cloud_functions/cloud_functions.dart';

import '../../../core/errors/app_failure.dart';

/// Maps a Cloud Functions error to [AppFailure].
AppFailure mapFunctionsError(FirebaseFunctionsException e) {
  final AppFailureCode code = switch ((e.code, e.message)) {
    ('failed-precondition', 'policy-outdated') => AppFailureCode.policyOutdated,
    ('failed-precondition', 'recent-sign-in-required') =>
      AppFailureCode.requiresRecentSignIn,
    ('unauthenticated', _) => AppFailureCode.requiresRecentSignIn,
    ('invalid-argument', 'text-not-allowed') => AppFailureCode.textNotAllowed,
    ('invalid-argument', 'contact-info') ||
    ('invalid-argument', 'invalid-displayName') ||
    ('invalid-argument', 'invalid-bio') => AppFailureCode.contactInText,
    ('permission-denied', 'account-suspended') => AppFailureCode.suspended,
    ('permission-denied', 'account-blocked') => AppFailureCode.blocked,
    ('already-exists', _) => AppFailureCode.profileExists,
    ('resource-exhausted', _) => AppFailureCode.tooManyRequests,
    ('unavailable', _) || ('deadline-exceeded', _) => AppFailureCode.network,
    _ => AppFailureCode.unknown,
  };
  return AppFailure(code, '${e.code}: ${e.message}');
}
