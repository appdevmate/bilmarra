import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_providers.dart';
import '../../profile/application/profile_providers.dart';
import '../data/identity_repository.dart';
import '../domain/identity_check.dart';

/// Shown only with the local test servers: there is no real provider yet.
final identityCheckAvailableProvider = Provider<bool>(
  (ref) => ref.watch(firebaseEnvironmentProvider).useEmulators,
);

final identityRepositoryProvider = Provider<IdentityRepository>(
  (ref) => FirebaseIdentityRepository(
    ref.watch(firestoreProvider),
    ref.watch(functionsProvider),
  ),
);

final myIdentityCheckProvider = StreamProvider.autoDispose<IdentityCheck?>((
  ref,
) {
  final String? uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream<IdentityCheck?>.value(null);
  return ref.watch(identityRepositoryProvider).watch(uid);
});
