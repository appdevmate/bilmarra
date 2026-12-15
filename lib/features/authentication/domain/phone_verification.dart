/// Result of asking Firebase to send a phone code.
sealed class PhoneVerificationStart {
  const PhoneVerificationStart();
}

/// A code was sent (in the emulator: shown in the Emulator UI and log).
class PhoneCodeSent extends PhoneVerificationStart {
  const PhoneCodeSent({required this.verificationId, this.resendToken});

  final String verificationId;
  final int? resendToken;
}

/// Android verified the number by itself; the user is already signed in or
/// the number is already linked.
class PhoneAutoVerified extends PhoneVerificationStart {
  const PhoneAutoVerified();
}

/// What the phone code is for.
enum PhoneFlow {
  /// Sign in (or create an account) with the phone number.
  signIn,

  /// Add the phone number to the signed-in account.
  link,
}

/// Sign-in providers with their own button.
enum SocialProvider { google, apple }
