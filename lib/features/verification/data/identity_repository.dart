import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../domain/identity_check.dart';

abstract interface class IdentityRepository {
  Stream<IdentityCheck?> watch(String uid);

  /// Asks for a check. MOCK: the backend refuses it outside the emulators.
  Future<void> request();
}

class FirebaseIdentityRepository implements IdentityRepository {
  FirebaseIdentityRepository(this._db, this._fn);

  final FirebaseFirestore _db;
  final FirebaseFunctions _fn;

  @override
  Stream<IdentityCheck?> watch(String uid) => _db
      .collection('traveler_verifications')
      .doc(uid)
      .snapshots()
      .map(
        (DocumentSnapshot<Map<String, dynamic>> d) =>
            IdentityCheck.fromJson(d.data()),
      );

  @override
  Future<void> request() async {
    await _fn.httpsCallable('requestIdentityCheck').call<Object?>();
  }
}
