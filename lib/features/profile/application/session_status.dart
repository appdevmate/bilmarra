import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../authentication/application/auth_providers.dart';
import '../../authentication/domain/auth_user.dart';
import '../domain/user_profile.dart';
import 'account_controller.dart';
import 'profile_providers.dart';

/// Where the user is in the sign-in journey. Drives the router guard.
enum SessionStatus {
  /// Waiting for Firebase (first auth state or the profile document).
  loading,

  /// The profile could not be loaded (for example the emulators are off).
  unavailable,
  signedOut,

  /// Signed in but the profile is not created yet.
  needsProfile,
  ready,
}

final sessionStatusProvider = Provider<SessionStatus>((ref) {
  final AsyncValue<AuthUser?> auth = ref.watch(authStateProvider);
  if (!auth.hasValue) {
    return auth.hasError ? SessionStatus.signedOut : SessionStatus.loading;
  }
  if (auth.value == null) return SessionStatus.signedOut;
  if (ref.watch(accountDeletionInProgressProvider)) {
    return SessionStatus.loading;
  }
  final AsyncValue<PublicProfile?> profile = ref.watch(myProfileProvider);
  if (profile.isLoading) return SessionStatus.loading;
  if (profile.hasError) return SessionStatus.unavailable;
  return profile.value == null
      ? SessionStatus.needsProfile
      : SessionStatus.ready;
});
