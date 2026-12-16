import 'package:flutter/foundation.dart';

import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart' hide PhoneCodeSent;
import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/errors/app_failure.dart';
import '../domain/auth_user.dart';
import '../domain/phone_verification.dart';
import 'auth_repository.dart';

/// [AuthRepository] on Firebase Auth.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._auth, {required this.usesTestAccounts});

  final FirebaseAuth _auth;

  @override
  final bool usesTestAccounts;

  /// OAuth web client ID for Google sign-in on Android. Comes from the real
  /// Firebase project after owner approval. Empty means "not configured".
  static const String _googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
  );

  static AuthUser? _map(User? user) => user == null
      ? null
      : AuthUser(
          uid: user.uid,
          email: user.email,
          emailVerified: user.emailVerified,
          phoneNumber: user.phoneNumber,
          providerIds: user.providerData
              .map((UserInfo i) => i.providerId)
              .toSet(),
        );

  @override
  Stream<AuthUser?> authStateChanges() =>
      _auth.userChanges().map(_map).distinct();

  @override
  AuthUser? get currentUser => _map(_auth.currentUser);

  User get _user {
    final User? user = _auth.currentUser;
    if (user == null) {
      throw const AppFailure(AppFailureCode.requiresRecentSignIn);
    }
    return user;
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseAuthException catch (e) {
      _logFailure(e);
      throw mapFirebaseAuthError(e.code);
    } on AppFailure {
      rethrow;
    } on GoogleSignInException catch (e) {
      _logFailure(e);
      throw AppFailure(
        e.code == GoogleSignInExceptionCode.canceled
            ? AppFailureCode.cancelled
            : AppFailureCode.unknown,
        e.code.name,
      );
    } on TimeoutException {
      throw const AppFailure(AppFailureCode.network, 'timeout');
    } on Exception catch (e) {
      _logFailure(e);
      // Never let a platform error escape as something screens cannot show.
      throw AppFailure(AppFailureCode.unknown, e.runtimeType.toString());
    }
  }

  /// How long to wait for Firebase to answer a phone verification request.
  static const Duration phoneRequestTimeout = Duration(seconds: 60);

  @override
  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) => _guard(
    () => _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    ),
  );

  @override
  Future<void> signUpWithEmail({
    required String email,
    required String password,
  }) => _guard(() async {
    final UserCredential cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    try {
      await cred.user?.sendEmailVerification();
    } on FirebaseAuthException {
      // The account exists and the user is signed in. The verify-email
      // screen offers "send again", so this is not a sign-up failure.
    }
  });

  @override
  Future<void> sendPasswordReset(String email) =>
      _guard(() => _auth.sendPasswordResetEmail(email: email.trim()));

  @override
  Future<void> sendEmailVerification() =>
      _guard(() => _user.sendEmailVerification());

  @override
  Future<AccountCheck> checkAccount() async {
    final User? user = _auth.currentUser;
    if (user == null) return AccountCheck.ok;
    try {
      await user.reload();
      await user.getIdToken(true);
      return AccountCheck.ok;
    } on FirebaseAuthException catch (e) {
      _logFailure(e);
      return isAccountGoneError(e.code, e.message)
          ? AccountCheck.gone
          : AccountCheck.unknown;
    } on Exception catch (e) {
      _logFailure(e);
      return AccountCheck.unknown;
    }
  }

  @override
  Future<void> reloadUser() => _guard(() async {
    await _user.reload();
    // reload() does not always emit on userChanges(); force a token refresh.
    await _user.getIdToken(true);
  });

  @override
  Future<PhoneVerificationStart> startPhoneVerification({
    required String phoneE164,
    required PhoneFlow flow,
    int? resendToken,
  }) => _guard(() {
    final Completer<PhoneVerificationStart> done =
        Completer<PhoneVerificationStart>();
    void fail(Object error) {
      if (done.isCompleted) return;
      done.completeError(
        error is FirebaseAuthException
            ? mapFirebaseAuthError(error.code)
            : error is AppFailure
            ? error
            : AppFailure(AppFailureCode.unknown, error.runtimeType.toString()),
      );
    }

    _auth
        .verifyPhoneNumber(
          phoneNumber: phoneE164,
          forceResendingToken: resendToken,
          timeout: phoneRequestTimeout,
          verificationCompleted: (PhoneAuthCredential credential) async {
            // Android auto-retrieval. It can also arrive after codeSent: the
            // auth state then changes and the screens follow it.
            try {
              await _applyPhoneCredential(credential, flow);
              if (!done.isCompleted) done.complete(const PhoneAutoVerified());
            } on Object catch (e) {
              fail(e);
            }
          },
          verificationFailed: fail,
          codeSent: (String verificationId, int? token) {
            if (!done.isCompleted) {
              done.complete(
                PhoneCodeSent(
                  verificationId: verificationId,
                  resendToken: token,
                ),
              );
            }
          },
          codeAutoRetrievalTimeout: (_) {},
        )
        .catchError(fail);
    return done.future.timeout(phoneRequestTimeout);
  });

  Future<void> _applyPhoneCredential(
    PhoneAuthCredential credential,
    PhoneFlow flow,
  ) async {
    switch (flow) {
      case PhoneFlow.signIn:
        await _auth.signInWithCredential(credential);
      case PhoneFlow.link:
        await _user.linkWithCredential(credential);
        await _user.getIdToken(true);
    }
  }

  @override
  Future<void> confirmPhoneCode({
    required String verificationId,
    required String smsCode,
    required PhoneFlow flow,
  }) => _guard(
    () => _applyPhoneCredential(
      PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: smsCode,
      ),
      flow,
    ),
  );

  @override
  Future<void> signInWithProvider(SocialProvider provider) => _guard(() async {
    switch (provider) {
      case SocialProvider.apple:
        // Firebase handles the Apple flow (native on iOS, web on Android).
        // Needs an Apple Developer account and a real project (owner step).
        await _auth.signInWithProvider(
          AppleAuthProvider()
            ..addScope('email')
            ..addScope('name'),
        );
      case SocialProvider.google:
        if (_googleServerClientId.isEmpty) {
          throw const AppFailure(
            AppFailureCode.notAvailable,
            'google-not-configured',
          );
        }
        final GoogleSignIn google = GoogleSignIn.instance;
        await google.initialize(serverClientId: _googleServerClientId);
        final GoogleSignInAccount account = await google.authenticate();
        final String? idToken = account.authentication.idToken;
        if (idToken == null) {
          throw const AppFailure(AppFailureCode.unknown, 'no-id-token');
        }
        await _auth.signInWithCredential(
          GoogleAuthProvider.credential(idToken: idToken),
        );
    }
  });

  @override
  Future<void> signInWithTestAccount({
    required SocialProvider provider,
    required String email,
  }) => _guard(() async {
    if (!usesTestAccounts) {
      throw const AppFailure(AppFailureCode.notAvailable, 'test-accounts-off');
    }
    // The Auth emulator accepts unsigned ID tokens: a JSON object with the
    // identity claims. This never reaches a real project (see
    // FirebaseEnvironment: release builds cannot use the emulators).
    final String fakeIdToken = jsonEncode(<String, Object>{
      'sub': 'test-${provider.name}-${email.toLowerCase()}',
      'email': email.trim().toLowerCase(),
      'email_verified': true,
    });
    final AuthCredential credential = switch (provider) {
      SocialProvider.google => GoogleAuthProvider.credential(
        idToken: fakeIdToken,
      ),
      SocialProvider.apple => OAuthProvider(
        'apple.com',
      ).credential(idToken: fakeIdToken),
    };
    await _auth.signInWithCredential(credential);
  });

  @override
  Future<void> linkEmailPassword({
    required String email,
    required String password,
  }) => _guard(() async {
    final UserCredential cred = await _user.linkWithCredential(
      EmailAuthProvider.credential(email: email.trim(), password: password),
    );
    try {
      await cred.user?.sendEmailVerification();
    } on FirebaseAuthException {
      // The email is linked. The verify-email screen offers "send again".
    }
    await _user.getIdToken(true);
  });

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) => _guard(() async {
    final User user = _user;
    final String? email = user.email;
    if (email == null) {
      throw const AppFailure(AppFailureCode.notAvailable, 'no-email');
    }
    await user.reauthenticateWithCredential(
      EmailAuthProvider.credential(email: email, password: currentPassword),
    );
    await user.updatePassword(newPassword);
  });

  @override
  Future<bool> hasAdminClaim() => _guard(() async {
    final User? user = _auth.currentUser;
    if (user == null) return false;
    final IdTokenResult token = await user.getIdTokenResult();
    return token.claims?['admin'] == true;
  });

  @override
  Future<void> signOut() => _guard(() async {
    if (_googleServerClientId.isNotEmpty) {
      try {
        // Lets the user pick another Google account next time.
        await GoogleSignIn.instance.signOut();
      } on Exception {
        // Google was never used on this device: nothing to sign out.
      }
    }
    await _auth.signOut();
  });
}

/// Maps Firebase Auth error codes to [AppFailure]. Public for tests.
AppFailure mapFirebaseAuthError(String code) {
  final AppFailureCode mapped = switch (code) {
    'user-not-found' ||
    'wrong-password' ||
    'invalid-credential' ||
    'invalid-login-credentials' ||
    'user-disabled' => AppFailureCode.invalidCredentials,
    'email-already-in-use' => AppFailureCode.emailInUse,
    'credential-already-in-use' ||
    'provider-already-linked' ||
    'account-exists-with-different-credential' =>
      AppFailureCode.credentialInUse,
    'weak-password' => AppFailureCode.weakPassword,
    'invalid-email' => AppFailureCode.invalidEmail,
    'invalid-phone-number' => AppFailureCode.invalidPhone,
    'invalid-verification-code' => AppFailureCode.invalidCode,
    'session-expired' || 'code-expired' => AppFailureCode.codeExpired,
    'too-many-requests' || 'quota-exceeded' => AppFailureCode.tooManyRequests,
    'network-request-failed' => AppFailureCode.network,
    'requires-recent-login' => AppFailureCode.requiresRecentSignIn,
    'web-context-canceled' ||
    'canceled' ||
    'cancelled' => AppFailureCode.cancelled,
    'operation-not-allowed' => AppFailureCode.notAvailable,
    _ => AppFailureCode.unknown,
  };
  return AppFailure(mapped, code);
}

/// Debug builds print the real error, so a failed call can be diagnosed from
/// the `flutter run` window. Release builds print nothing.
void _logFailure(Object error) {
  if (kDebugMode) debugPrint('Bilmarra backend error: $error');
}
