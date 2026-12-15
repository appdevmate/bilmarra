/// The signed-in Firebase Auth user, as the app needs it.
/// Holds no tokens. Email and phone are private and never shown to others.
class AuthUser {
  const AuthUser({
    required this.uid,
    this.email,
    this.emailVerified = false,
    this.phoneNumber,
    this.providerIds = const <String>{},
  });

  final String uid;
  final String? email;
  final bool emailVerified;
  final String? phoneNumber;

  /// For example `password`, `phone`, `google.com`, `apple.com`.
  final Set<String> providerIds;

  bool get hasEmail => email != null && email!.isNotEmpty;
  bool get hasPhone => phoneNumber != null && phoneNumber!.isNotEmpty;
  bool get hasPassword => providerIds.contains('password');

  /// Email sign-ups must verify the address. Google and Apple addresses are
  /// already verified by the provider.
  bool get needsEmailVerification => hasPassword && !emailVerified;

  @override
  bool operator ==(Object other) =>
      other is AuthUser &&
      other.uid == uid &&
      other.email == email &&
      other.emailVerified == emailVerified &&
      other.phoneNumber == phoneNumber &&
      other.providerIds.length == providerIds.length &&
      other.providerIds.containsAll(providerIds);

  @override
  int get hashCode => Object.hash(
    uid,
    email,
    emailVerified,
    phoneNumber,
    Object.hashAllUnordered(providerIds),
  );
}
