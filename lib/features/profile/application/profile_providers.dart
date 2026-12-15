import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_providers.dart';
import '../../authentication/application/auth_providers.dart';
import '../../authentication/domain/auth_user.dart';
import '../data/profile_repository.dart';
import '../data/saved_location_repository.dart';
import '../domain/policy.dart';
import '../domain/saved_location.dart';
import '../domain/user_profile.dart';
import 'account_controller.dart';

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => FirebaseProfileRepository(
    firestore: ref.watch(firestoreProvider),
    functions: ref.watch(functionsProvider),
    storage: ref.watch(storageProvider),
  ),
);

final savedLocationRepositoryProvider = Provider<SavedLocationRepository>(
  (ref) => FirestoreSavedLocationRepository(ref.watch(firestoreProvider)),
);

/// uid of the signed-in user, or null.
final currentUidProvider = Provider<String?>(
  (ref) => ref.watch(
    authStateProvider.select((AsyncValue<AuthUser?> a) => a.value?.uid),
  ),
);

/// The signed-in user's public profile. Null when signed out or when the
/// profile is not created yet.
final myProfileProvider = StreamProvider<PublicProfile?>((ref) {
  final String? uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream<PublicProfile?>.value(null);
  return ref.watch(profileRepositoryProvider).watchPublicProfile(uid);
});

/// The signed-in user's private profile (email, phone, language).
final myPrivateProfileProvider = StreamProvider<PrivateProfile?>((ref) {
  final String? uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream<PrivateProfile?>.value(null);
  return ref.watch(profileRepositoryProvider).watchPrivateProfile(uid);
});

final policyVersionsProvider = FutureProvider<PolicyVersions>(
  (ref) => ref.watch(profileRepositoryProvider).currentPolicyVersions(),
);

final savedLocationsProvider = StreamProvider<List<SavedLocation>>((ref) {
  final String? uid = ref.watch(currentUidProvider);
  if (uid == null) {
    return Stream<List<SavedLocation>>.value(const <SavedLocation>[]);
  }
  return ref.watch(savedLocationRepositoryProvider).watch(uid);
});

/// Download URL of a profile photo path.
final photoUrlProvider = FutureProvider.family<String?, String>(
  (ref, String path) => ref.watch(profileRepositoryProvider).photoUrl(path),
);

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
