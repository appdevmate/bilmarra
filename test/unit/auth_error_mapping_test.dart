import 'package:bilmarra/features/authentication/data/firebase_auth_repository.dart';
import 'package:bilmarra/features/authentication/domain/auth_failure.dart';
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
          AuthFailureCode.invalidCredentials,
          reason: code,
        );
      }
    },
  );

  test('other Firebase Auth codes', () {
    expect(
      mapFirebaseAuthError('email-already-in-use').code,
      AuthFailureCode.emailInUse,
    );
    expect(
      mapFirebaseAuthError('invalid-verification-code').code,
      AuthFailureCode.invalidCode,
    );
    expect(
      mapFirebaseAuthError('session-expired').code,
      AuthFailureCode.codeExpired,
    );
    expect(
      mapFirebaseAuthError('too-many-requests').code,
      AuthFailureCode.tooManyRequests,
    );
    expect(
      mapFirebaseAuthError('network-request-failed').code,
      AuthFailureCode.network,
    );
    expect(
      mapFirebaseAuthError('requires-recent-login').code,
      AuthFailureCode.requiresRecentSignIn,
    );
    expect(mapFirebaseAuthError('something-new').code, AuthFailureCode.unknown);
  });

  test('callable function errors', () {
    AuthFailureCode map(String code, String message) => mapFunctionsError(
      FirebaseFunctionsException(code: code, message: message),
    ).code;
    expect(
      map('failed-precondition', 'policy-outdated'),
      AuthFailureCode.policyOutdated,
    );
    expect(
      map('failed-precondition', 'recent-sign-in-required'),
      AuthFailureCode.requiresRecentSignIn,
    );
    expect(
      map('already-exists', 'profile-exists'),
      AuthFailureCode.profileExists,
    );
    expect(
      map('resource-exhausted', 'rate-limited'),
      AuthFailureCode.tooManyRequests,
    );
    expect(map('unavailable', ''), AuthFailureCode.network);
    expect(map('internal', ''), AuthFailureCode.unknown);
  });
}
