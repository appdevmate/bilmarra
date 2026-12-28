import 'dart:async';

import 'package:bilmarra/features/orders/data/orders_repository.dart';
import 'package:bilmarra/features/orders/domain/order.dart';
import 'package:bilmarra/features/orders/domain/order_failure.dart';
import 'package:bilmarra/features/requests/domain/item_request.dart';
import 'package:bilmarra/features/trips/domain/trip_enums.dart';
import 'package:bilmarra/shared/utils/localized_text.dart';

/// In-memory orders for widget tests (test code, not shipped). Commands
/// change the live order the way the backend would. The real rules are
/// tested in functions/test/orders.test.ts.
class FakeOrders implements OrdersRepository {
  FakeOrders({
    List<Order> orders = const <Order>[],
    Map<String, List<OrderEvent>> events = const <String, List<OrderEvent>>{},
  }) {
    for (final Order o in orders) {
      _orders[o.id] = o;
      _events[o.id] = <OrderEvent>[...?events[o.id]];
    }
  }

  static final DateTime now = DateTime(2026, 12, 14, 10);

  final Map<String, Order> _orders = <String, Order>{};
  final Map<String, List<OrderEvent>> _events = <String, List<OrderEvent>>{};
  final StreamController<void> _changes = StreamController<void>.broadcast();

  /// Every command, in order, e.g. 'advance:quote_accepted>shopping'.
  final List<String> calls = <String>[];

  /// The next command throws this, once.
  OrderFailure? failNext;

  /// When set, commands wait for this (slow network).
  Completer<void>? gate;

  /// The next this many live reads fail (no connection), then they work.
  int streamErrors = 0;

  /// The same for the history only.
  int eventErrors = 0;

  /// When set, live reads give their first value only after this.
  Completer<void>? streamGate;

  /// The code the backend would accept, and the answers before it.
  String code = '482913';
  int triesLeft = 5;
  CodeResult? forcedAnswer;
  MeetingDraft? lastMeeting;

  Order? byId(String id) => _orders[id];

  /// The backend (or the other person) changes the order.
  void put(Order next) {
    Order o = next;
    final Order? old = _orders[o.id];
    if (old?.status != o.status) {
      o = copyOrder(o, version: (old?.version ?? 0) + 1);
      (_events[o.id] ??= <OrderEvent>[]).add(OrderEvent(to: o.status, at: now));
    }
    _orders[o.id] = o;
    _changes.add(null);
  }

  Future<void> _step(String name) async {
    calls.add(name);
    await gate?.future;
    final OrderFailure? f = failNext;
    if (f != null) {
      failNext = null;
      throw f;
    }
  }

  Stream<T> _live<T>(T Function() read) {
    if (streamErrors > 0) {
      streamErrors--;
      return Stream<T>.error(StateError('offline'));
    }
    return Stream<T>.multi((MultiStreamController<T> c) async {
      await streamGate?.future;
      c.add(read());
      final StreamSubscription<void> sub = _changes.stream.listen(
        (_) => c.add(read()),
      );
      c.onCancel = sub.cancel;
    });
  }

  @override
  Stream<Order?> watchOrder(String orderId) => _live(() => _orders[orderId]);

  @override
  Stream<List<OrderEvent>> watchEvents(String orderId) {
    if (eventErrors > 0) {
      eventErrors--;
      return Stream<List<OrderEvent>>.error(StateError('offline'));
    }
    return _live(() => List<OrderEvent>.of(_events[orderId] ?? <OrderEvent>[]));
  }

  /// The signed-in test user's side of the order.
  RequestRole _me(Order o) =>
      o.customerId == 'test-user' ? RequestRole.customer : RequestRole.traveler;

  /// The status the app sent must be the live one, as in the backend.
  void _same(String orderId, OrderStatus from) {
    if (_orders[orderId]!.status != from) {
      throw const OrderFailure(OrderFailureCode.changed);
    }
  }

  @override
  Future<void> advance(String orderId, OrderStatus from, OrderStatus to) async {
    await _step('advance:${from.wire}>${to.wire}');
    _same(orderId, from);
    put(copyOrder(_orders[orderId]!, status: to));
  }

  @override
  Future<void> cancel(
    String orderId,
    OrderStatus from,
    OrderCancelReason reason,
  ) async {
    await _step('cancel:${from.wire}:${reason.wire}');
    _same(orderId, from);
    put(copyOrder(_orders[orderId]!, status: OrderStatus.cancelled));
  }

  @override
  Future<void> setMeetingPoint(String orderId, MeetingDraft draft) async {
    lastMeeting = draft;
    await _step('setMeeting:${draft.placeId ?? 'address'}');
    final Order o = _orders[orderId]!;
    put(
      copyOrder(
        o,
        meetingPoint: MeetingPoint(
          version: (o.meetingPoint?.version ?? 0) + 1,
          byRole: _me(o),
          agreed: false,
          placeId: draft.placeId,
          placeName: draft.placeId == null
              ? null
              : LocalizedText(ar: draft.placeId!, en: draft.placeId!),
          address: draft.address,
          note: draft.note,
          meetAt: draft.meetAt,
        ),
      ),
    );
  }

  @override
  Future<void> agreeMeetingPoint(String orderId, int version) async {
    await _step('agreeMeeting:$version');
    final Order o = _orders[orderId]!;
    final MeetingPoint m = o.meetingPoint!;
    put(
      copyOrder(
        o,
        meetingPoint: MeetingPoint(
          version: m.version,
          byRole: m.byRole,
          agreed: true,
          placeName: m.placeName,
          address: m.address,
        ),
      ),
    );
  }

  @override
  Future<String> createCode(String orderId) async {
    await _step('createCode');
    return code;
  }

  @override
  Future<({CodeResult result, int triesLeft})> submitCode(
    String orderId,
    String typed,
  ) async {
    await _step('submitCode:$typed');
    final CodeResult? forced = forcedAnswer;
    if (forced != null) return (result: forced, triesLeft: 0);
    if (typed != code) {
      return (result: CodeResult.wrong, triesLeft: --triesLeft);
    }
    put(copyOrder(_orders[orderId]!, status: OrderStatus.delivered));
    return (result: CodeResult.delivered, triesLeft: 0);
  }

  @override
  Future<void> confirmReceipt(String orderId, OrderStatus from) async {
    await _step('confirmReceipt:${from.wire}');
    _same(orderId, from);
    put(
      copyOrder(
        _orders[orderId]!,
        status: OrderStatus.customerConfirmed,
        clearDispute: true,
      ),
    );
  }

  @override
  Future<void> openDispute(
    String orderId,
    OrderStatus from,
    DisputeReason reason,
    String? note,
  ) async {
    await _step('openDispute:${from.wire}:${reason.wire}:$note');
    _same(orderId, from);
    final Order o = _orders[orderId]!;
    put(
      copyOrder(
        o,
        status: OrderStatus.disputed,
        dispute: OrderDispute(
          id: 'd${o.version + 1}',
          openedBy: _me(o),
          reason: reason,
          fromStatus: from,
          openedAt: now,
        ),
      ),
    );
  }

  @override
  Future<void> withdrawDispute(String orderId, String disputeId) async {
    await _step('withdrawDispute:$disputeId');
    final Order o = _orders[orderId]!;
    if (o.dispute?.id != disputeId) {
      throw const OrderFailure(OrderFailureCode.changed);
    }
    put(copyOrder(o, status: o.dispute!.fromStatus, clearDispute: true));
  }

  @override
  Future<void> addStatement(
    String orderId,
    String disputeId,
    DisputeReason reason,
    String? note,
  ) async {
    await _step('addStatement:${reason.wire}:$note');
    final OrderDispute d = _orders[orderId]!.dispute!;
    if (d.id != disputeId) throw const OrderFailure(OrderFailureCode.changed);
    final RequestRole me = _me(_orders[orderId]!);
    put(
      copyOrder(
        _orders[orderId]!,
        dispute: OrderDispute(
          id: d.id,
          openedBy: d.openedBy,
          reason: d.reason,
          fromStatus: d.fromStatus,
          openedAt: d.openedAt,
          customerAnswered: d.customerAnswered || me == RequestRole.customer,
          travelerAnswered: d.travelerAnswered || me == RequestRole.traveler,
        ),
      ),
    );
  }
}

Order copyOrder(
  Order o, {
  OrderStatus? status,
  int? version,
  MeetingPoint? meetingPoint,
  OrderDispute? dispute,
  bool clearDispute = false,
}) => Order(
  id: o.id,
  tripId: o.tripId,
  customerId: o.customerId,
  travelerId: o.travelerId,
  deliveryMethod: o.deliveryMethod,
  agreedFeeQar: o.agreedFeeQar,
  status: status ?? o.status,
  version: version ?? o.version,
  tripDepartureAt: o.tripDepartureAt,
  deadlineAt: o.deadlineAt,
  closedAt: o.closedAt,
  meetingPoint: meetingPoint ?? o.meetingPoint,
  dispute: clearDispute ? null : dispute ?? o.dispute,
  customerDisputes: o.customerDisputes,
  travelerDisputes: o.travelerDisputes,
);

/// An order builder for tests. The signed-in test user is `test-user`.
Order testOrder({
  String id = 'r1',
  RequestRole me = RequestRole.customer,
  OrderStatus status = OrderStatus.travelerAccepted,
  DeliveryMethod delivery = DeliveryMethod.meetPublic,
  DateTime? deadline,
  DateTime? departure,
  DateTime? closedAt,
  MeetingPoint? meetingPoint,
  OrderDispute? dispute,
  int customerDisputes = 0,
  int travelerDisputes = 0,
  String? customer,
}) => Order(
  id: id,
  tripId: 'sample_trip_1',
  customerId: customer ?? (me == RequestRole.customer ? 'test-user' : 'sara'),
  travelerId: me == RequestRole.traveler ? 'test-user' : 'mariam',
  deliveryMethod: delivery,
  agreedFeeQar: 15,
  status: status,
  version: 1,
  tripDepartureAt: departure,
  closedAt: closedAt ?? (status.isFinal ? FakeOrders.now : null),
  deadlineAt:
      deadline ??
      (status.isFinal || status == OrderStatus.disputed
          ? null
          : FakeOrders.now.add(const Duration(hours: 8))),
  meetingPoint: meetingPoint,
  dispute: dispute,
  customerDisputes: customerDisputes,
  travelerDisputes: travelerDisputes,
);

MeetingPoint testMeeting({
  RequestRole by = RequestRole.traveler,
  bool agreed = false,
  String? address,
  String? placeId,
  DateTime? meetAt,
}) => MeetingPoint(
  placeId: placeId,
  meetAt: meetAt,
  version: 3,
  byRole: by,
  agreed: agreed,
  address: address,
  placeName: address == null
      ? const LocalizedText(ar: 'سيتي سنتر', en: 'City Center')
      : null,
);
