import 'package:bilmarra/features/authentication/data/firebase_auth_repository.dart';
import 'package:bilmarra/core/errors/app_failure.dart';
import 'package:bilmarra/features/profile/data/callable_errors.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'wrong email and wrong password give the same error (no account guessing)',
    () {
      for (final String code in <String>[
        'user-not-found',
        'wrong-password',
        'invalid-credential',
        'invalid-login-credentials',
        'user-disabled',
      ]) {
        expect(
          mapFirebaseAuthError(code).code,
          AppFailureCode.invalidCredentials,
          reason: code,
        );
      }
    },
  );

  test('other Firebase Auth codes', () {
    expect(
      mapFirebaseAuthError('email-already-in-use').code,
      AppFailureCode.emailInUse,
    );
    expect(
      mapFirebaseAuthError('invalid-verification-code').code,
      AppFailureCode.invalidCode,
    );
    expect(
      mapFirebaseAuthError('session-expired').code,
      AppFailureCode.codeExpired,
    );
    expect(
      mapFirebaseAuthError('too-many-requests').code,
      AppFailureCode.tooManyRequests,
    );
    expect(
      mapFirebaseAuthError('network-request-failed').code,
      AppFailureCode.network,
    );
    expect(
      mapFirebaseAuthError('requires-recent-login').code,
      AppFailureCode.requiresRecentSignIn,
    );
    expect(mapFirebaseAuthError('something-new').code, AppFailureCode.unknown);
  });

  test('callable function errors', () {
    AppFailureCode map(String code, String message) => mapFunctionsError(
      FirebaseFunctionsException(code: code, message: message),
    ).code;
    expect(
      map('failed-precondition', 'policy-outdated'),
      AppFailureCode.policyOutdated,
    );
    expect(
      map('failed-precondition', 'recent-sign-in-required'),
      AppFailureCode.requiresRecentSignIn,
    );
    expect(
      map('already-exists', 'profile-exists'),
      AppFailureCode.profileExists,
    );
    expect(
      map('resource-exhausted', 'rate-limited'),
      AppFailureCode.tooManyRequests,
    );
    expect(map('unavailable', ''), AppFailureCode.network);
    expect(map('internal', ''), AppFailureCode.unknown);
  });
}
