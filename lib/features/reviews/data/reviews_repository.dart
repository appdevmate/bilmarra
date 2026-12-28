import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';

import '../../requests/domain/item_request.dart' show RequestRole;
import '../domain/review.dart';

/// One page of a list. [next] is where the following page starts; null means
/// that this was the last one. Counted in documents, so a broken review that
/// is left out never hides the older ones.
typedef ReviewPage = ({List<Review> items, Object? next});

/// The page of [docs] that was read with a limit of [size].
ReviewPage reviewPage<T>(
  List<T> docs,
  int size,
  Review? Function(T doc) parse,
) => (
  items: <Review>[for (final T d in docs) ?parse(d)],
  next: docs.length < size ? null : docs.last,
);

/// Reviews (Phase 8, ADR 0011). Reads are live or paged; writing goes
/// through `submitReview`.
abstract interface class ReviewsRepository {
  /// The review that [by] wrote about an order, live. Null when there is
  /// none the user may read: missing, or the other person's while it is
  /// still waiting (the backend does not tell which).
  Stream<Review?> watchOrderReview(String orderId, RequestRole by);

  /// Published reviews about [uid] as [role], newest first. [after] is
  /// [ReviewPage.next] of the page before.
  Future<ReviewPage> reviewsAbout(
    String uid,
    RequestRole role, {
    Object? after,
  });

  /// Throws [ReviewFailure]. True: published now (the other person had
  /// written already).
  Future<bool> submit(String orderId, ReviewDraft draft);
}

DateTime? _time(Object? v) => v is Timestamp
    ? v.toDate()
    : v is DateTime
    ? v
    : null;

String? _str(Object? v) => v is String && v.isNotEmpty ? v : null;

/// Review document -> [Review]. Null when a required field is broken, so
/// one bad document never breaks a list. Pure: unit tested.
Review? reviewFromFirestore(String id, Map<String, dynamic> data) {
  final RequestRole? by = RequestRole.values.asNameMap()[data['byRole']];
  final ReviewState? state = ReviewState.values.asNameMap()[data['state']];
  final Object? raw = data['scores'];
  final Object? from = data['fromSummary'];
  if (by == null || state == null || raw is! Map) return null;
  final Map<ReviewScore, int> scores = <ReviewScore, int>{};
  for (final ReviewScore s in ReviewScore.values) {
    final Object? n = raw[s.wire];
    if (n is! num || n < 1 || n > ReviewRules.stars) return null;
    scores[s] = n.toInt();
  }
  return Review(
    id: id,
    orderId: _str(data['orderId']) ?? '',
    fromUid: _str(data['fromUid']) ?? '',
    fromName: from is Map ? _str(from['displayName']) : null,
    fromPhotoPath: from is Map ? _str(from['photoPath']) : null,
    byRole: by,
    scores: scores,
    text: _str(data['text']),
    state: state,
    revealAt: _time(data['revealAt']),
    publishedAt: _time(data['publishedAt']),
    isSample: data['isSample'] == true,
  );
}

class FirebaseReviewsRepository implements ReviewsRepository {
  FirebaseReviewsRepository(this._db, this._fn);

  final FirebaseFirestore _db;
  final FirebaseFunctions _fn;

  CollectionReference<Map<String, dynamic>> get _reviews =>
      _db.collection('reviews');

  @override
  Stream<Review?> watchOrderReview(String orderId, RequestRole by) => _reviews
      .doc('${orderId}_${by.name}')
      .snapshots()
      .map((DocumentSnapshot<Map<String, dynamic>> d) {
        final Map<String, dynamic>? data = d.data();
        return data == null ? null : reviewFromFirestore(d.id, data);
      })
      .transform(
        StreamTransformer<Review?, Review?>.fromHandlers(
          handleError: (Object e, StackTrace st, EventSink<Review?> sink) {
            // Missing and waiting look the same: refused by the rules.
            if (e is FirebaseException && e.code == 'permission-denied') {
              sink.add(null);
            } else {
              sink.addError(e, st);
            }
          },
        ),
      );

  @override
  Future<ReviewPage> reviewsAbout(
    String uid,
    RequestRole role, {
    Object? after,
  }) async {
    Query<Map<String, dynamic>> query = _reviews
        .where('toUid', isEqualTo: uid)
        .where('toRole', isEqualTo: role.name)
        .where('state', isEqualTo: ReviewState.published.name)
        .orderBy('publishedAt', descending: true)
        .limit(ReviewRules.pageSize);
    // The document, not its time: two reviews can be published at the same
    // moment.
    if (after is DocumentSnapshot<Map<String, dynamic>>) {
      query = query.startAfterDocument(after);
    }
    final QuerySnapshot<Map<String, dynamic>> page = await query.get();
    return reviewPage(
      page.docs,
      ReviewRules.pageSize,
      (QueryDocumentSnapshot<Map<String, dynamic>> d) =>
          reviewFromFirestore(d.id, d.data()),
    );
  }

  @override
  Future<bool> submit(String orderId, ReviewDraft draft) async {
    final String text = (draft.text ?? '').trim();
    try {
      final HttpsCallableResult<Object?> result = await _fn
          .httpsCallable('submitReview')
          .call<Object?>(<String, Object?>{
            'orderId': orderId,
            'scores': <String, Object?>{
              for (final MapEntry<ReviewScore, int> e in draft.scores.entries)
                e.key.wire: e.value,
            },
            'text': text.isEmpty ? null : text,
          });
      // Android and iOS return Map<Object?, Object?>: never cast the map.
      final Object? data = result.data;
      return data is Map && data['state'] == ReviewState.published.name;
    } on FirebaseFunctionsException catch (e) {
      if (kDebugMode) debugPrint('Bilmarra backend error: review ${e.code}');
      throw mapReviewCallableError(e.code, e.message);
    }
  }
}
