import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';

import '../domain/order.dart';
import '../domain/order_failure.dart';
import 'order_mapper.dart';

/// The answer to a typed delivery code.
enum CodeResult {
  delivered,
  wrong,

  /// No live code: it ran out, was replaced, or none was made yet.
  expired,

  /// Too many wrong tries on this order.
  locked;

  static CodeResult? fromWire(Object? v) => values.asNameMap()[v];
}

/// What the user suggests as a meeting point: [placeId] or [address].
class MeetingDraft {
  const MeetingDraft({this.placeId, this.address, this.note, this.meetAt});

  final String? placeId;
  final String? address;
  final String? note;
  final DateTime? meetAt;
}

/// Orders (Phase 7, ADR 0010): live reads and the callables that move them.
/// The app never writes `orders` (golden rule). Each command sends the
/// status the user saw, so an old screen can never move an order by
/// mistake. Commands throw [OrderFailure].
abstract interface class OrdersRepository {
  /// One order, live. Null when missing or the user is not a party.
  Stream<Order?> watchOrder(String orderId);

  /// The history of an order, oldest first, live.
  Stream<List<OrderEvent>> watchEvents(String orderId);

  Future<void> advance(String orderId, OrderStatus from, OrderStatus to);

  Future<void> cancel(
    String orderId,
    OrderStatus from,
    OrderCancelReason reason,
  );

  Future<void> setMeetingPoint(String orderId, MeetingDraft draft);

  Future<void> agreeMeetingPoint(String orderId, int version);

  /// A new delivery code. It is only in this answer: keep it in memory,
  /// never store or log it.
  Future<String> createCode(String orderId);

  Future<({CodeResult result, int triesLeft})> submitCode(
    String orderId,
    String code,
  );

  Future<void> confirmReceipt(String orderId, OrderStatus from);

  Future<void> openDispute(
    String orderId,
    OrderStatus from,
    DisputeReason reason,
    String? note,
  );

  Future<void> withdrawDispute(String orderId);

  Future<void> addStatement(String orderId, DisputeReason reason, String? note);
}

class FirebaseOrdersRepository implements OrdersRepository {
  FirebaseOrdersRepository(this._db, this._fn);

  /// firestore.rules allow at most 50 events per query.
  static const int maxEvents = 50;

  final FirebaseFirestore _db;
  final FirebaseFunctions _fn;

  DocumentReference<Map<String, dynamic>> _order(String id) =>
      _db.collection('orders').doc(id);

  Future<Object?> _call(String name, Map<String, Object?> data) async {
    try {
      final HttpsCallableResult<Object?> result = await _fn
          .httpsCallable(name)
          .call<Object?>(data);
      return result.data;
    } on FirebaseFunctionsException catch (e) {
      if (kDebugMode) debugPrint('Bilmarra backend error: $name ${e.code}');
      throw mapOrderCallableError(e.code, e.message);
    }
  }

  static String? _clean(String? text) {
    final String t = (text ?? '').trim();
    return t.isEmpty ? null : t;
  }

  @override
  Stream<Order?> watchOrder(String orderId) =>
      _order(orderId)
          .snapshots()
          .map((DocumentSnapshot<Map<String, dynamic>> d) {
            final Map<String, dynamic>? data = d.data();
            return data == null ? null : orderFromFirestore(d.id, data);
          })
          .transform(
            StreamTransformer<Order?, Order?>.fromHandlers(
              handleError: (Object e, StackTrace st, EventSink<Order?> sink) {
                // A stranger is refused by the rules: "not available".
                if (e is FirebaseException && e.code == 'permission-denied') {
                  sink.add(null);
                } else {
                  sink.addError(e, st);
                }
              },
            ),
          );

  @override
  Stream<List<OrderEvent>> watchEvents(String orderId) => _order(orderId)
      .collection('events')
      .orderBy('version')
      .limit(maxEvents)
      .snapshots()
      .map(
        (QuerySnapshot<Map<String, dynamic>> snap) => <OrderEvent>[
          for (final QueryDocumentSnapshot<Map<String, dynamic>> d in snap.docs)
            ?orderEventFromFirestore(d.data()),
        ],
      );

  @override
  Future<void> advance(String orderId, OrderStatus from, OrderStatus to) =>
      _call('advanceOrder', <String, Object?>{
        'orderId': orderId,
        'fromStatus': from.wire,
        'toStatus': to.wire,
      });

  @override
  Future<void> cancel(
    String orderId,
    OrderStatus from,
    OrderCancelReason reason,
  ) => _call('cancelOrder', <String, Object?>{
    'orderId': orderId,
    'fromStatus': from.wire,
    'reason': reason.wire,
  });

  @override
  Future<void> setMeetingPoint(String orderId, MeetingDraft draft) =>
      _call('setMeetingPoint', <String, Object?>{
        'orderId': orderId,
        'type': draft.placeId != null ? 'place' : 'address',
        'placeId': ?draft.placeId,
        'address': ?_clean(draft.address),
        'note': ?_clean(draft.note),
        'meetAt': ?draft.meetAt?.millisecondsSinceEpoch,
      });

  @override
  Future<void> agreeMeetingPoint(String orderId, int version) => _call(
    'agreeMeetingPoint',
    <String, Object?>{'orderId': orderId, 'version': version},
  );

  @override
  Future<String> createCode(String orderId) async {
    final Object? data = await _call('createDeliveryCode', <String, Object?>{
      'orderId': orderId,
    });
    // Android and iOS return Map<Object?, Object?>: never cast the map.
    final Object? code = data is Map ? data['code'] : null;
    if (code is! String) throw const OrderFailure(OrderFailureCode.unknown);
    return code;
  }

  @override
  Future<({CodeResult result, int triesLeft})> submitCode(
    String orderId,
    String code,
  ) async {
    final Object? data = await _call('submitDeliveryCode', <String, Object?>{
      'orderId': orderId,
      'code': code,
    });
    final CodeResult? result = data is Map
        ? CodeResult.fromWire(data['result'])
        : null;
    if (result == null) throw const OrderFailure(OrderFailureCode.unknown);
    final Object? left = (data! as Map<Object?, Object?>)['triesLeft'];
    return (result: result, triesLeft: left is num ? left.toInt() : 0);
  }

  @override
  Future<void> confirmReceipt(String orderId, OrderStatus from) => _call(
    'confirmReceipt',
    <String, Object?>{'orderId': orderId, 'fromStatus': from.wire},
  );

  @override
  Future<void> openDispute(
    String orderId,
    OrderStatus from,
    DisputeReason reason,
    String? note,
  ) => _call('openDispute', <String, Object?>{
    'orderId': orderId,
    'fromStatus': from.wire,
    'reason': reason.wire,
    'note': ?_clean(note),
  });

  @override
  Future<void> withdrawDispute(String orderId) =>
      _call('withdrawDispute', <String, Object?>{'orderId': orderId});

  @override
  Future<void> addStatement(
    String orderId,
    DisputeReason reason,
    String? note,
  ) => _call('addDisputeStatement', <String, Object?>{
    'orderId': orderId,
    'reason': reason.wire,
    'note': ?_clean(note),
  });
}
