import 'package:cloud_firestore/cloud_firestore.dart' show FirebaseFirestore;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_providers.dart';
import '../data/auth_repository.dart';
import '../data/firebase_auth_repository.dart';
import '../domain/auth_user.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return FirebaseAuthRepository(
    ref.watch(firebaseAuthProvider),
    usesTestAccounts: ref.watch(firebaseEnvironmentProvider).useEmulators,
  );
});

/// The signed-in user, or null. Loading until Firebase reports the first
/// state.
final authStateProvider = StreamProvider<AuthUser?>(
  (ref) => ref.watch(authRepositoryProvider).authStateChanges(),
);

/// Deletes what Firestore saved on this phone (messages, addresses, shared
/// numbers), so the next person who uses the phone cannot find it. The SDK
/// asks to stop the client first; the next read starts a new one by itself.
final localDataCleanerProvider = Provider<Future<void> Function()>((ref) {
  return () async {
    final FirebaseFirestore db = ref.read(firestoreProvider);
    await db.terminate();
    await db.clearPersistence();
  };
});

/// Signs out. Every sign-out in the app goes through here.
class SignOutController {
  SignOutController(this._ref);

  final Ref _ref;

  /// Clears the saved data first, while the old listeners still belong to
  /// the leaving user, then signs out. A cleaning problem never keeps
  /// someone signed in.
  Future<void> signOut() async {
    try {
      await _ref
          .read(localDataCleanerProvider)()
          .timeout(const Duration(seconds: 5));
    } on Object catch (e) {
      if (kDebugMode) debugPrint('Bilmarra: local data not cleared: $e');
    }
    await _ref.read(authRepositoryProvider).signOut();
  }
}

final signOutControllerProvider = Provider<SignOutController>(
  SignOutController.new,
);
