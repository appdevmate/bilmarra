import '../domain/auth_user.dart';
import '../domain/phone_verification.dart';

/// Account sign-in and identity. Firebase version:
/// [FirebaseAuthRepository]; tests use a fake.
///
/// Every method throws [AppFailure] on failure.
abstract interface class AuthRepository {
  /// Emits on sign-in, sign-out and profile changes (email verified,
  /// phone linked). Null means signed out.
  Stream<AuthUser?> authStateChanges();

  AuthUser? get currentUser;

  /// True only in debug builds connected to the Auth emulator. Enables the
  /// "test account" path for Google and Apple.
  bool get usesTestAccounts;

  Future<void> signInWithEmail({
    required String email,
    required String password,
  });

  /// Creates the account and sends the verification email.
  Future<void> signUpWithEmail({
    required String email,
    required String password,
  });

  Future<void> sendPasswordReset(String email);

  Future<void> sendEmailVerification();

  /// Reloads the user from Auth (for example after the email link is opened).
  Future<void> reloadUser();

  Future<PhoneVerificationStart> startPhoneVerification({
    required String phoneE164,
    required PhoneFlow flow,
    int? resendToken,
  });

  Future<void> confirmPhoneCode({
    required String verificationId,
    required String smsCode,
    required PhoneFlow flow,
  });

  Future<void> signInWithProvider(SocialProvider provider);

  /// Emulator only: signs in with a test Google / Apple identity.
  Future<void> signInWithTestAccount({
    required SocialProvider provider,
    required String email,
  });

  /// Adds email + password to an account that has none (for example a
  /// phone-only account) and sends the verification email.
  Future<void> linkEmailPassword({
    required String email,
    required String password,
  });

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });

  /// True when the ID token carries the admin custom claim (set only by the
  /// backend). Not used for any screen in Phase 2.
  Future<bool> hasAdminClaim();

  Future<void> signOut();

  /// Asks Firebase whether the signed-in account still exists (Phase 4,
  /// BLM-T-0045). [AccountCheck.gone] when it was deleted or disabled, or
  /// its sign-in can no longer be refreshed (for example the emulators
  /// were restarted). [AccountCheck.unknown] on network errors: stay
  /// signed in.
  Future<AccountCheck> checkAccount();
}

enum AccountCheck { ok, gone, unknown }

/// Firebase Auth errors that mean the account is gone for this device.
/// Pure: unit tested. Android reports some only in the message.
bool isAccountGoneError(String code, String? message) {
  const Set<String> codes = <String>{
    'user-not-found',
    'user-disabled',
    'user-token-expired',
    'invalid-user-token',
    'invalid-refresh-token',
  };
  if (codes.contains(code)) return true;
  final String m = (message ?? '').toUpperCase();
  return m.contains('INVALID_REFRESH_TOKEN') ||
      m.contains('USER_NOT_FOUND') ||
      m.contains('USER_DISABLED') ||
      m.contains('TOKEN_EXPIRED');
}
