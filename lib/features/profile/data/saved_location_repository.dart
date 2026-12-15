import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../authentication/domain/auth_failure.dart';
import '../domain/qatar_area.dart';
import '../domain/saved_location.dart';

/// Thrown when all saved-address slots are used.
class SavedLocationLimitReached implements Exception {
  const SavedLocationLimitReached();
}

/// Saved addresses (saved_locations). Owner only.
abstract interface class SavedLocationRepository {
  Stream<List<SavedLocation>> watch(String uid);

  /// Creates an address in a free slot. Throws [SavedLocationLimitReached].
  Future<void> add({
    required String uid,
    required String label,
    required QatarArea area,
    String? details,
  });

  Future<void> update({
    required String id,
    required String label,
    required QatarArea area,
    String? details,
  });

  Future<void> delete(String id);
}

class FirestoreSavedLocationRepository implements SavedLocationRepository {
  FirestoreSavedLocationRepository(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('saved_locations');

  static SavedLocation? _fromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final Map<String, dynamic> d = doc.data();
    final QatarArea? area = QatarArea.fromId(d['areaId'] as String?);
    if (area == null) return null;
    return SavedLocation(
      id: doc.id,
      label: (d['label'] as String?) ?? '',
      area: area,
      details: d['details'] as String?,
    );
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseException catch (e) {
      _logFailure(e);
      throw AuthFailure(
        e.code == 'unavailable'
            ? AuthFailureCode.network
            : AuthFailureCode.unknown,
        e.code,
      );
    } on SavedLocationLimitReached {
      rethrow;
    } on Exception catch (e) {
      _logFailure(e);
      throw AuthFailure(AuthFailureCode.unknown, e.runtimeType.toString());
    }
  }

  @override
  Stream<List<SavedLocation>> watch(String uid) => _col
      .where('uid', isEqualTo: uid)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map(
        (QuerySnapshot<Map<String, dynamic>> s) =>
            s.docs.map(_fromDoc).whereType<SavedLocation>().toList(),
      );

  static Map<String, Object?> _fields(
    String label,
    QatarArea area,
    String? details,
  ) {
    final String note = (details ?? '').trim();
    return <String, Object?>{
      'label': label.trim(),
      'areaId': area.id,
      'details': note.isEmpty ? null : note,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  @override
  Future<void> add({
    required String uid,
    required String label,
    required QatarArea area,
    String? details,
  }) => _guard(() async {
    // Two adds at once (two devices) can pick the same free slot. The
    // second write is then an update, which the rules refuse; try once more
    // with a fresh list from the server.
    for (int attempt = 0; attempt < 2; attempt++) {
      final QuerySnapshot<Map<String, dynamic>> current = await _col
          .where('uid', isEqualTo: uid)
          .get(const GetOptions(source: Source.server));
      final String? slot = SavedLocation.freeSlotId(
        uid,
        current.docs.map(
          (QueryDocumentSnapshot<Map<String, dynamic>> d) => d.id,
        ),
      );
      if (slot == null) throw const SavedLocationLimitReached();
      try {
        await _col.doc(slot).set(<String, Object?>{
          'uid': uid,
          ..._fields(label, area, details),
          'createdAt': FieldValue.serverTimestamp(),
        });
        return;
      } on FirebaseException catch (e) {
        if (e.code != 'permission-denied' || attempt == 1) rethrow;
      }
    }
  });

  @override
  Future<void> update({
    required String id,
    required String label,
    required QatarArea area,
    String? details,
  }) => _guard(() => _col.doc(id).update(_fields(label, area, details)));

  @override
  Future<void> delete(String id) => _guard(() => _col.doc(id).delete());
}

/// Debug builds print the real error, so a failed call can be diagnosed from
/// the `flutter run` window. Release builds print nothing.
void _logFailure(Object error) {
  if (kDebugMode) debugPrint('Bilmarra backend error: $error');
}
