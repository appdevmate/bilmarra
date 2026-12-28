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
/// newer backend). Pure: unit tested.
AppNotification? notificationFromFirestore(
  String id,
  Map<String, dynamic> data,
) {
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
    deadlineAt: deadline is num
        ? DateTime.fromMillisecondsSinceEpoch(deadline.toInt())
        : null,
    isRead: data['readAt'] != null,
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
            ?notificationFromFirestore(d.id, d.data()),
        ],
      );

  @override
  Future<void> markRead(List<String> ids) async {
    if (ids.isEmpty) return;
    final WriteBatch batch = _db.batch();
    for (final String id in ids) {
      batch.update(_db.collection('notifications').doc(id), <String, Object?>{
        'readAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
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
