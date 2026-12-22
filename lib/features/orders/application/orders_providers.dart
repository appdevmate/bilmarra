import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/clock_provider.dart';
import '../../../core/firebase/firebase_providers.dart';
import '../../profile/application/profile_providers.dart';
import '../../requests/domain/item_request.dart' show RequestRole;
import '../../trips/application/trip_actions.dart';
import '../data/orders_repository.dart';
import '../domain/order.dart';

/// The one place that chooses the orders data source. Tests override it
/// with a fake.
final ordersRepositoryProvider = Provider<OrdersRepository>(
  (ref) => FirebaseOrdersRepository(
    ref.watch(firestoreProvider),
    ref.watch(functionsProvider),
  ),
);

/// One order, live. Null: missing, or the user is not a party.
final orderProvider = StreamProvider.autoDispose.family<Order?, String>((
  ref,
  String orderId,
) {
  if (ref.watch(currentUidProvider) == null) return Stream<Order?>.value(null);
  return ref.watch(ordersRepositoryProvider).watchOrder(orderId);
});

/// The history of an order, live.
final orderEventsProvider = StreamProvider.autoDispose
    .family<List<OrderEvent>, String>((ref, String orderId) {
      if (ref.watch(currentUidProvider) == null) {
        return Stream<List<OrderEvent>>.value(const <OrderEvent>[]);
      }
      return ref.watch(ordersRepositoryProvider).watchEvents(orderId);
    });

/// Completes when the time has come, so a page that stays open updates its
/// buttons and texts by itself (a deadline, or the start of shopping).
final momentProvider = FutureProvider.autoDispose.family<void, DateTime>((
  ref,
  DateTime at,
) {
  final Duration left = at.difference(ref.watch(clockProvider)());
  if (left.isNegative) return null;
  final Completer<void> done = Completer<void>();
  final Timer timer = Timer(left + const Duration(seconds: 1), done.complete);
  // Timers can stand still while the phone sleeps: look again when the app
  // comes back to the front.
  final AppLifecycleListener lifecycle = AppLifecycleListener(
    onResume: ref.invalidateSelf,
  );
  ref.onDispose(() {
    timer.cancel();
    lifecycle.dispose();
  });
  return done.future;
});

/// What the user may do on [o] now. The widget builds again when the
/// deadline passes or shopping opens.
OrderOptions watchOrderOptions(WidgetRef ref, Order o, RequestRole role) {
  final DateTime? departure = o.tripDepartureAt;
  for (final DateTime? at in <DateTime?>[
    o.deadlineAt,
    if (o.status == OrderStatus.travelerAccepted && departure != null)
      shoppingOpensAt(departure),
  ]) {
    if (at != null) ref.watch(momentProvider(at));
  }
  return OrderOptions(o, role, ref.watch(clockProvider)());
}

/// Every order change goes through here (Phase 7). The order page updates
/// by itself (live reads); trip views are refreshed when a place on the
/// trip opens again. Never disposed, so the refresh runs even when the
/// screen has closed.
class OrderActions {
  OrderActions(this._ref);

  final Ref _ref;

  OrdersRepository get _repo => _ref.read(ordersRepositoryProvider);

  Future<void> advance(Order o, OrderStatus to) =>
      _repo.advance(o.id, o.status, to);

  Future<void> cancel(Order o, OrderCancelReason reason) async {
    try {
      await _repo.cancel(o.id, o.status, reason);
    } finally {
      _ref.read(tripActionsProvider).refresh(o.tripId);
    }
  }

  Future<void> setMeetingPoint(Order o, MeetingDraft draft) =>
      _repo.setMeetingPoint(o.id, draft);

  Future<void> agreeMeetingPoint(Order o) =>
      _repo.agreeMeetingPoint(o.id, o.meetingPoint!.version);

  Future<({CodeResult result, int triesLeft})> submitCode(
    Order o,
    String code,
  ) => _repo.submitCode(o.id, code);

  Future<void> confirmReceipt(Order o) => _repo.confirmReceipt(o.id, o.status);

  Future<void> openDispute(Order o, DisputeReason reason, String? note) =>
      _repo.openDispute(o.id, o.status, reason, note);

  Future<void> withdrawDispute(Order o) =>
      _repo.withdrawDispute(o.id, o.dispute!.id);

  Future<void> addStatement(Order o, DisputeReason reason, String? note) =>
      _repo.addStatement(o.id, o.dispute!.id, reason, note);
}

final orderActionsProvider = Provider<OrderActions>(OrderActions.new);

/// The customer's live delivery code.
class DeliveryCode {
  const DeliveryCode(this.code, this.expiresAt, this.orderVersion);

  final String code;

  /// On this phone's clock (its time when the code came + 10 minutes), so a
  /// wrong phone clock does not break the countdown.
  final DateTime expiresAt;

  /// The order version the code belongs to. A hold stops the code, and the
  /// version is a new one after it.
  final int orderVersion;
}

/// Holds the code in memory only (never stored or logged). Leaving the
/// screen and coming back shows the same code, because each order has a
/// limited number of codes. Made again when the signed-in user changes.
class DeliveryCodeController extends Notifier<DeliveryCode?> {
  DeliveryCodeController(this.orderId);

  final String orderId;

  @override
  DeliveryCode? build() {
    ref.watch(currentUidProvider);
    return null;
  }

  /// Asks for a new code; the old one stops working. Throws OrderFailure.
  Future<void> request(int orderVersion) async {
    final String? uid = ref.read(currentUidProvider);
    final String code = await ref
        .read(ordersRepositoryProvider)
        .createCode(orderId);
    if (ref.read(currentUidProvider) != uid) return;
    state = DeliveryCode(
      code,
      ref
          .read(clockProvider)()
          .add(const Duration(minutes: OrderRules.codeMinutes)),
      orderVersion,
    );
  }
}

final deliveryCodeProvider =
    NotifierProvider.family<DeliveryCodeController, DeliveryCode?, String>(
      DeliveryCodeController.new,
    );
