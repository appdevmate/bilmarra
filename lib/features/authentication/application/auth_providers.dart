import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart' show FirebaseFirestore;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_providers.dart';
import '../../../core/firebase/local_cleanup.dart';
import '../../../core/preferences/preferences_provider.dart';
import '../../../core/push/push_service.dart';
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
    // A browser saves nothing on the disk, and its Firestore cannot start
    // again after terminate(). Only the test journeys run there.
    if (kIsWeb) return;
    await db.terminate();
    await db.clearPersistence();
  };
});

/// Signs out. Every sign-out in the app goes through here.
class SignOutController {
  SignOutController(this._ref);

  final Ref _ref;

  /// The saved data is already gone for the session that is ending.
  bool _cleaned = false;

  Future<bool> _clean() => clearLocalData(
    _ref.read(sharedPreferencesProvider),
    _ref.read(localDataCleanerProvider),
  );

  /// Takes this phone off the account's push list and clears the saved data
  /// first, while the old listeners still belong to the leaving user, then
  /// signs out. A cleaning problem never keeps someone signed in: it is
  /// tried again when the session has ended, and at the next start.
  Future<void> signOut() async {
    await _ref.read(pushServiceProvider).beforeSignOut();
    _cleaned = await _clean();
    try {
      await _ref.read(authRepositoryProvider).signOut();
    } on Object {
      _cleaned = false;
      rethrow;
    }
  }

  /// A new session starts: its data must be cleaned when it ends.
  void onSessionStarted() => _cleaned = false;

  /// Called whenever a session has ended, also when the server ended it.
  Future<void> onSessionEnded() async {
    final bool cleaned = _cleaned;
    _cleaned = false;
    // At the same time: the saved data must not wait for push.
    await Future.wait(<Future<void>>[
      _ref.read(pushServiceProvider).onSessionEnded(),
      if (!cleaned) _clean(),
    ]);
  }
}

final signOutControllerProvider = Provider<SignOutController>(
  SignOutController.new,
);
