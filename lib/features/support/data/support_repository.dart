import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../domain/support_request.dart';

/// The user's questions to the team. Reads are live (own ones only,
/// firestore.rules); writing goes through callables.
abstract interface class SupportRepository {
  Stream<List<SupportRequest>> watchMine(String uid);

  /// Null: missing or someone else's.
  Stream<SupportRequest?> watch(String id);

  Stream<List<SupportMessage>> watchMessages(String id);

  /// Returns the id of the new question.
  Future<String> create(SupportTopic topic, String text, {String? orderId});

  Future<void> reply(String id, String text);
}

class FirebaseSupportRepository implements SupportRepository {
  FirebaseSupportRepository(this._db, this._fn);

  final FirebaseFirestore _db;
  final FirebaseFunctions _fn;

  /// firestore.rules allow at most this many per query.
  static const int maxRequests = 20;
  static const int maxMessages = 50;

  CollectionReference<Map<String, dynamic>> get _requests =>
      _db.collection('support_requests');

  @override
  Stream<List<SupportRequest>> watchMine(String uid) => _requests
      .where('uid', isEqualTo: uid)
      .orderBy('updatedAt', descending: true)
      .limit(maxRequests)
      .snapshots()
      .map(
        (QuerySnapshot<Map<String, dynamic>> s) => <SupportRequest>[
          for (final QueryDocumentSnapshot<Map<String, dynamic>> d in s.docs)
            supportRequestFrom(d.id, d.data()),
        ],
      );

  @override
  Stream<SupportRequest?> watch(String id) async* {
    try {
      await for (final DocumentSnapshot<Map<String, dynamic>> d
          in _requests.doc(id).snapshots()) {
        final Map<String, dynamic>? data = d.data();
        yield data == null ? null : supportRequestFrom(d.id, data);
      }
    } on FirebaseException catch (e) {
      // Missing and someone else's look the same.
      if (e.code != 'permission-denied') rethrow;
      yield null;
    }
  }

  @override
  Stream<List<SupportMessage>> watchMessages(String id) => _requests
      .doc(id)
      .collection('messages')
      .orderBy('createdAt')
      .limitToLast(maxMessages)
      .snapshots()
      .map(
        (QuerySnapshot<Map<String, dynamic>> s) => <SupportMessage>[
          for (final QueryDocumentSnapshot<Map<String, dynamic>> d in s.docs)
            SupportMessage(
              id: d.id,
              fromTeam: d.data()['byRole'] == 'admin',
              text: (d.data()['text'] as String?) ?? '',
              createdAt: _date(d.data()['createdAt']),
            ),
        ],
      );

  @override
  Future<String> create(
    SupportTopic topic,
    String text, {
    String? orderId,
  }) async {
    final Object? data = await _call('createSupportRequest', <String, Object?>{
      'topic': topic.name,
      'text': text.trim(),
      'orderId': orderId,
    });
    final Object? id = data is Map ? data['supportId'] : null;
    if (id is! String) throw const SupportFailure(SupportFailureCode.unknown);
    return id;
  }

  @override
  Future<void> reply(String id, String text) => _call(
    'replySupport',
    <String, Object?>{'supportId': id, 'text': text.trim()},
  );

  Future<Object?> _call(String name, Map<String, Object?> data) async {
    try {
      return (await _fn.httpsCallable(name).call<Object?>(data)).data;
    } on FirebaseFunctionsException catch (e) {
      throw mapSupportError(e.code, e.message);
    }
  }
}

DateTime _date(Object? value) =>
    value is Timestamp ? value.toDate() : DateTime.now();

/// Reads one document. Unknown values fall back instead of failing.
SupportRequest supportRequestFrom(
  String id,
  Map<String, dynamic> data,
) => SupportRequest(
  id: id,
  topic: SupportTopic.values.asNameMap()[data['topic']] ?? SupportTopic.other,
  status:
      SupportStatus.values.asNameMap()[data['status']] ?? SupportStatus.waiting,
  updatedAt: _date(data['updatedAt']),
  orderId: data['orderId'] as String?,
  messageCount: (data['messageCount'] as num?)?.toInt() ?? 1,
);
