import '../../authentication/domain/auth_user.dart';

/// Level 1 needs a verified email AND a verified phone (SPEC 6). The level
/// itself is computed by the backend (refreshVerification); this only
/// tells the user which steps are left.
class VerificationSteps {
  const VerificationSteps({
    required this.emailVerified,
    required this.phoneVerified,
  });

  factory VerificationSteps.of(AuthUser user) => VerificationSteps(
    emailVerified: user.hasEmail && user.emailVerified,
    phoneVerified: user.hasPhone,
  );

  final bool emailVerified;

  /// Firebase only links a phone number after its code is confirmed.
  final bool phoneVerified;

  bool get level1Ready => emailVerified && phoneVerified;
}
