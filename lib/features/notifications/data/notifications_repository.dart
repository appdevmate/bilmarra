import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/app_notification.dart';

/// The user's notification list and switches (Phase 8, ADR 0012). The
/// backend writes the entries; the app only marks them as read.
abstract interface class NotificationsRepository {
  /// The newest entries, live.
  Stream<List<AppNotification>> watch(String uid);

  Future<void> markRead(List<String> ids);

  Stream<NotificationPrefs> watchPrefs(String uid);

  Future<void> savePrefs(String uid, NotificationPrefs prefs);
}

/// Entry -> [AppNotification]. Null for a type this app does not know (a
/// newer backend). [pending]: a write of this phone is on its way; the only
/// thing the app writes is "read". Pure: unit tested.
AppNotification? notificationFromFirestore(
  String id,
  Map<String, dynamic> data, {
  bool pending = false,
}) {
  final NotificationType? type = NotificationType.fromWire(data['type']);
  if (type == null) return null;
  final Object? params = data['params'];
  String? text(String key) {
    final Object? v = params is Map ? params[key] : null;
    return v is String && v.isNotEmpty ? v : null;
  }

  final Object? at = data['createdAt'];
  final Object? deadline = params is Map ? params['deadlineAt'] : null;
  return AppNotification(
    id: id,
    type: type,
    createdAt: at is Timestamp
        ? at.toDate()
        : at is DateTime
        ? at
        : DateTime.fromMillisecondsSinceEpoch(0),
    requestId: text('requestId'),
    tripId: text('tripId'),
    supportId: text('supportId'),
    deadlineAt: deadline is num
        ? DateTime.fromMillisecondsSinceEpoch(deadline.toInt())
        : null,
    isRead: pending || data['readAt'] != null,
  );
}

class FirestoreNotificationsRepository implements NotificationsRepository {
  FirestoreNotificationsRepository(this._db);

  /// firestore.rules allow at most 30 per query.
  static const int maxEntries = 30;

  final FirebaseFirestore _db;

  @override
  Stream<List<AppNotification>> watch(String uid) => _db
      .collection('notifications')
      .where('uid', isEqualTo: uid)
      .orderBy('createdAt', descending: true)
      .limit(maxEntries)
      .snapshots()
      .map(
        (QuerySnapshot<Map<String, dynamic>> s) => <AppNotification>[
          for (final QueryDocumentSnapshot<Map<String, dynamic>> d in s.docs)
            ?notificationFromFirestore(
              d.id,
              d.data(),
              pending: d.metadata.hasPendingWrites,
            ),
        ],
      );

  @override
  Future<void> markRead(List<String> ids) async {
    if (ids.isEmpty) return;
    DocumentReference<Map<String, dynamic>> ref(String id) =>
        _db.collection('notifications').doc(id);
    final Map<String, Object?> read = <String, Object?>{
      'readAt': FieldValue.serverTimestamp(),
    };
    final WriteBatch batch = _db.batch();
    for (final String id in ids) {
      batch.update(ref(id), read);
    }
    try {
      await batch.commit();
    } on FirebaseException catch (e) {
      if (ids.length == 1 ||
          (e.code != 'permission-denied' && e.code != 'not-found')) {
        rethrow;
      }
      // One entry was read elsewhere or removed: that refuses the whole
      // batch. The others still count.
      await Future.wait(<Future<void>>[
        for (final String id in ids)
          ref(id).update(read).onError<FirebaseException>((_, _) {}),
      ]);
    }
  }

  @override
  Stream<NotificationPrefs> watchPrefs(String uid) => _db
      .collection('user_private')
      .doc(uid)
      .snapshots()
      .map(
        (DocumentSnapshot<Map<String, dynamic>> d) =>
            NotificationPrefs.fromJson(d.data()?['notificationPrefs']),
      );

  @override
  Future<void> savePrefs(String uid, NotificationPrefs prefs) =>
      _db.collection('user_private').doc(uid).update(<String, Object?>{
        'notificationPrefs': prefs.toJson(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
}
