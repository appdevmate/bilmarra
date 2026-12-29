import 'package:firebase_auth/firebase_auth.dart';

import '../domain/admin_failure.dart';

/// Sign-in of the dashboard. Only an account with the admin right gets in;
/// the server checks it again on every call (requireAdmin).
abstract interface class AdminAuthRepository {
  /// The email of the signed-in admin, or null.
  Stream<String?> watchAdmin();

  /// Throws [AdminFailure].
  Future<void> signIn(String email, String password);

  Future<void> signOut();
}

class FirebaseAdminAuthRepository implements AdminAuthRepository {
  FirebaseAdminAuthRepository(this._auth);

  final FirebaseAuth _auth;

  static Future<bool> _isAdmin(User user) async =>
      (await user.getIdTokenResult()).claims?['admin'] == true;

  @override
  Stream<String?> watchAdmin() => _auth.authStateChanges().asyncMap(
    (User? user) async =>
        user != null && await _isAdmin(user) ? user.email ?? user.uid : null,
  );

  @override
  Future<void> signIn(String email, String password) async {
    final bool admin;
    try {
      final UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      admin = await _isAdmin(result.user!);
    } on FirebaseAuthException catch (e) {
      throw AdminFailure(switch (e.code) {
        'too-many-requests' => AdminFailureCode.tooManyTries,
        'network-request-failed' => AdminFailureCode.network,
        'invalid-credential' ||
        'invalid-email' ||
        'user-not-found' ||
        'wrong-password' ||
        'user-disabled' => AdminFailureCode.wrongPassword,
        _ => AdminFailureCode.unknown,
      });
    }
    if (admin) return;
    await _auth.signOut();
    throw const AdminFailure(AdminFailureCode.noAccess);
  }

  @override
  Future<void> signOut() => _auth.signOut();
}
