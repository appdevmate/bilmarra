import '../../../shared/utils/localized_text.dart';
import '../../requests/domain/item_request.dart' show RequestRole;
import '../../trips/domain/trip_enums.dart';
import 'order_status.dart';

export 'order_status.dart';

/// Order limits shown in the app. Keep in sync with ORDER_LIMITS in
/// functions/src/config.ts and ORDER_TIMES in functions/src/order_moves.ts.
abstract final class OrderRules {
  static const int codeLength = 6;
  static const int codeMinutes = 10;
  static const int startBeforeDepartureHours = 1;
  static const int disputesPerPerson = 2;
  static const int disputeNoteMax = 500;
  static const int addressMin = 5;
  static const int addressMax = 200;
  static const int meetingNoteMax = 120;
  static const int meetAtMaxDays = 40;
}

/// Why a person cancels, from a list (ORDER_CANCEL_REASONS).
enum OrderCancelReason {
  changedPlans('changed_plans'),
  itemNotFound('item_not_found'),
  priceChanged('price_changed'),
  noReply('no_reply'),
  other('other');

  const OrderCancelReason(this.wire);

  final String wire;
}

/// What the problem is, from a list (DISPUTE_REASONS).
enum DisputeReason {
  notReceived('not_received'),
  wrongItem('wrong_item'),
  damaged('damaged'),
  noShow('no_show'),
  payment('payment'),
  other('other');

  const DisputeReason(this.wire);

  final String wire;

  static DisputeReason? fromWire(Object? value) {
    for (final DisputeReason r in values) {
      if (r.wire == value) return r;
    }
    return null;
  }
}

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

/// Where the two people meet: a listed public place, or the address the
/// customer typed. Never a live location.
class MeetingPoint {
  const MeetingPoint({
    required this.version,
    required this.byRole,
    required this.agreed,
    this.placeId,
    this.placeName,
    this.areaName,
    this.address,
    this.note,
    this.meetAt,
  });

  /// "Agree" names the version the person saw.
  final int version;
  final RequestRole byRole;
  final bool agreed;
  final String? placeId;
  final LocalizedText? placeName;
  final LocalizedText? areaName;
  final String? address;
  final String? note;
  final DateTime? meetAt;
}

/// The open problem of an order. The note is private to its writer.
class OrderDispute {
  const OrderDispute({
    required this.id,
    required this.openedBy,
    this.reason,
    this.fromStatus,
    this.openedAt,
    this.customerAnswered = false,
    this.travelerAnswered = false,
  });

  final String id;

  /// Null: the system put the order on hold.
  final RequestRole? openedBy;

  /// Null for a system hold.
  final DisputeReason? reason;
  final OrderStatus? fromStatus;
  final DateTime? openedAt;
  final bool customerAnswered;
  final bool travelerAnswered;

  bool answeredBy(RequestRole role) =>
      role == RequestRole.customer ? customerAnswered : travelerAnswered;
}

/// An order: the agreed request on its way (`orders/{requestId}`, Phase 7).
/// The item, the names and the photos stay on the request.
class Order {
  const Order({
    required this.id,
    required this.tripId,
    required this.customerId,
    required this.travelerId,
    required this.deliveryMethod,
    required this.agreedFeeQar,
    required this.status,
    this.version = 0,
    this.tripDepartureAt,
    this.deadlineAt,
    this.closeReason,
    this.closedAt,
    this.meetingPoint,
    this.dispute,
    this.customerDisputes = 0,
    this.travelerDisputes = 0,
  });

  /// The same id as the request and the conversation.
  final String id;
  final String tripId;
  final String customerId;
  final String travelerId;
  final DeliveryMethod? deliveryMethod;

  /// Information only: the app moves no money.
  final int agreedFeeQar;
  final OrderStatus status;

  /// One more with every status change.
  final int version;
  final DateTime? tripDepartureAt;

  /// When the backend moves the order by itself (up to 15 minutes later).
  final DateTime? deadlineAt;
  final String? closeReason;

  /// When the order ended. Reviews are open for 7 days after it (Phase 8).
  final DateTime? closedAt;
  final MeetingPoint? meetingPoint;
  final OrderDispute? dispute;
  final int customerDisputes;
  final int travelerDisputes;

  int disputesOf(RequestRole role) =>
      role == RequestRole.customer ? customerDisputes : travelerDisputes;
}

/// One step in the history of an order (`orders/{id}/events`).
class OrderEvent {
  const OrderEvent({required this.to, required this.at});

  final OrderStatus to;
  final DateTime? at;
}

/// What the signed-in user may do on an order now. Mirrors the move table
/// (docs/order-state-machine.md); the backend decides in the end.
class OrderOptions {
  factory OrderOptions(Order o, RequestRole role, DateTime now) {
    final OrderStatus s = o.status;
    final bool traveler = role == RequestRole.traveler;
    final bool customer = !traveler;
    final bool late = o.deadlineAt != null && !o.deadlineAt!.isAfter(now);
    final bool early = isTooEarlyToShop(s, o.tripDepartureAt, now);
    final bool held = s == OrderStatus.disputed;
    final OrderDispute? d = o.dispute;
    final bool meeting = s.isBeforePurchase || s.isAfterPurchase;
    final RequestRole other = traveler
        ? RequestRole.customer
        : RequestRole.traveler;
    return OrderOptions._(
      late: late,
      early: traveler && early,
      canAccept: traveler && s == OrderStatus.quoteAccepted && !late,
      canShop: traveler && s == OrderStatus.travelerAccepted && !late && !early,
      canBuy:
          traveler &&
          !early &&
          (s == OrderStatus.travelerAccepted || s == OrderStatus.shopping),
      canArrive: traveler && s == OrderStatus.itemPurchased,
      canTypeCode: traveler && s == OrderStatus.readyForHandover,
      canShowCode: customer && s == OrderStatus.readyForHandover,
      canConfirmReceipt:
          customer &&
          (s.isAfterPurchase ||
              s == OrderStatus.delivered ||
              (held &&
                  d != null &&
                  d.openedBy != RequestRole.traveler &&
                  d.fromStatus != OrderStatus.customerConfirmed)),
      canCancel: s.isBeforePurchase,
      canReportProblem:
          (s.isAfterPurchase || (s.isHandedOver && !late)) &&
          o.disputesOf(role) < OrderRules.disputesPerPerson,
      canWithdraw:
          held && d != null && d.openedBy == role && !d.answeredBy(other),
      canAddStatement: d != null && d.openedBy != role && !d.answeredBy(role),
      canSetMeeting: meeting,
      canAgreeMeeting:
          meeting &&
          o.meetingPoint != null &&
          !o.meetingPoint!.agreed &&
          o.meetingPoint!.byRole != role,
      canTypeAddress:
          customer &&
          s.isAfterPurchase &&
          o.deliveryMethod == DeliveryMethod.deliverToCustomer,
    );
  }

  const OrderOptions._({
    required this.late,
    required this.early,
    required this.canAccept,
    required this.canShop,
    required this.canBuy,
    required this.canArrive,
    required this.canTypeCode,
    required this.canShowCode,
    required this.canConfirmReceipt,
    required this.canCancel,
    required this.canReportProblem,
    required this.canWithdraw,
    required this.canAddStatement,
    required this.canSetMeeting,
    required this.canAgreeMeeting,
    required this.canTypeAddress,
  });

  /// The deadline passed; the backend job has not run yet.
  final bool late;

  /// The traveler confirmed, but shopping opens 1 hour before the trip.
  final bool early;
  final bool canAccept;
  final bool canShop;
  final bool canBuy;
  final bool canArrive;
  final bool canTypeCode;
  final bool canShowCode;
  final bool canConfirmReceipt;
  final bool canCancel;
  final bool canReportProblem;
  final bool canWithdraw;
  final bool canAddStatement;
  final bool canSetMeeting;
  final bool canAgreeMeeting;
  final bool canTypeAddress;
}

/// When shopping opens for a trip that leaves at [departure].
DateTime shoppingOpensAt(DateTime departure) => departure.subtract(
  const Duration(hours: OrderRules.startBeforeDepartureHours),
);

/// True while the traveler can only wait: confirmed, and more than 1 hour
/// before the trip. A hint for the buttons; the backend checks the trip.
bool isTooEarlyToShop(OrderStatus status, DateTime? departure, DateTime now) =>
    status == OrderStatus.travelerAccepted &&
    departure != null &&
    now.isBefore(shoppingOpensAt(departure));

/// True when [role] is the person who acts next ("Your turn").
bool isOrderTurn(OrderStatus status, RequestRole role) => switch (status) {
  OrderStatus.quoteAccepted ||
  OrderStatus.travelerAccepted ||
  OrderStatus.shopping ||
  OrderStatus.itemPurchased => role == RequestRole.traveler,
  OrderStatus.readyForHandover => true,
  OrderStatus.delivered => role == RequestRole.customer,
  _ => false,
};

enum OrderStepState { done, current, upcoming }

/// One line of the progress list.
class OrderStep {
  const OrderStep(this.status, this.state, this.at);

  final OrderStatus status;
  final OrderStepState state;
  final DateTime? at;
}

/// The progress list: what happened (with times), where the order is, and
/// the steps still to come. Steps that were skipped are left out.
List<OrderStep> buildOrderSteps(OrderStatus status, List<OrderEvent> events) {
  // The first time a status was reached (taking a problem back returns to
  // an earlier status and must not change its time).
  final Map<OrderStatus, DateTime?> reached = <OrderStatus, DateTime?>{};
  for (final OrderEvent e in events) {
    reached.putIfAbsent(e.to, () => e.at);
  }
  const List<OrderStatus> path = <OrderStatus>[
    OrderStatus.quoteAccepted,
    OrderStatus.travelerAccepted,
    OrderStatus.shopping,
    OrderStatus.itemPurchased,
    OrderStatus.readyForHandover,
    OrderStatus.delivered,
    OrderStatus.customerConfirmed,
    OrderStatus.completed,
  ];
  final bool onPath = path.contains(status);
  final int at = path.indexOf(status);
  return <OrderStep>[
    for (int i = 0; i < path.length; i++)
      if (path[i] == status)
        OrderStep(
          status,
          status.isFinal ? OrderStepState.done : OrderStepState.current,
          reached[status],
        )
      else if (reached.containsKey(path[i]))
        OrderStep(path[i], OrderStepState.done, reached[path[i]])
      // When the traveler's own tap agreed the fee, the order starts at
      // "traveler confirmed" (M2): the fee was agreed at the same moment.
      else if (i == 0)
        OrderStep(
          path[i],
          OrderStepState.done,
          events.isEmpty ? null : events.first.at,
        )
      else if (onPath && i > at)
        OrderStep(path[i], OrderStepState.upcoming, null),
    if (!onPath)
      OrderStep(
        status,
        status.isFinal ? OrderStepState.done : OrderStepState.current,
        reached[status],
      ),
  ];
}
