import 'dart:async';

import 'package:bilmarra/features/orders/domain/order_status.dart';
import 'package:bilmarra/features/requests/data/requests_repository.dart';
import 'package:bilmarra/features/requests/domain/item_request.dart';
import 'package:bilmarra/features/requests/domain/request_failure.dart';
import 'package:bilmarra/features/requests/domain/request_form.dart';
import 'package:bilmarra/features/trips/domain/trip_enums.dart';
import 'package:bilmarra/shared/utils/localized_text.dart';

/// In-memory [RequestsRepository] for widget tests. Test code (not shipped).
/// Follows the backend state table closely enough for screen tests; the
/// real rules are tested in functions/test/requests.test.ts.
class FakeRequestsRepository implements RequestsRepository {
  FakeRequestsRepository({
    List<ItemRequest> requests = const <ItemRequest>[],
    Map<String, List<RequestOffer>> offers =
        const <String, List<RequestOffer>>{},
  }) {
    for (final ItemRequest r in requests) {
      _requests[r.id] = r;
      _offers[r.id] = offers[r.id] != null
          ? List<RequestOffer>.of(offers[r.id]!)
          : <RequestOffer>[
              RequestOffer(
                id: r.openOfferId ?? 'o-${r.id}',
                byRole: r.openOfferBy ?? RequestRole.customer,
                feeQar: r.currentFeeQar,
                status: r.status.isOpen ? OfferStatus.open : OfferStatus.closed,
                createdAt: r.createdAt,
                expiresAt: r.openOfferExpiresAt,
              ),
            ];
    }
  }

  final Map<String, ItemRequest> _requests = <String, ItemRequest>{};
  final Map<String, List<RequestOffer>> _offers =
      <String, List<RequestOffer>>{};
  final StreamController<void> _changes = StreamController<void>.broadcast();
  final List<String> calls = <String>[];

  /// Payloads sent to createRequest.
  final List<Map<String, Object?>> created = <Map<String, Object?>>[];

  /// The next call throws this failure, once.
  RequestFailure? failNext;

  /// When set, calls wait for this before they finish (slow network).
  Completer<void>? gate;

  /// The next this many live reads fail (no connection), then they work.
  int streamErrors = 0;

  /// When set, live reads wait for this before their first value (loading).
  Completer<void>? streamGate;

  /// Changes a request as the backend would (status, newer updatedAt).
  void touch(String id, {RequestStatus? status}) {
    _requests[id] = _copy(_requests[id]!, status: status);
    _emit();
  }

  ItemRequest? byId(String id) => _requests[id];

  Future<void> _step(String name) async {
    calls.add(name);
    final Completer<void>? g = gate;
    if (g != null) await g.future;
    final RequestFailure? f = failNext;
    if (f != null) {
      failNext = null;
      throw f;
    }
  }

  void _emit() => _changes.add(null);

  Stream<T> _live<T>(T Function() read) {
    if (streamErrors > 0) {
      streamErrors--;
      return Stream<T>.error(StateError('offline'));
    }
    return Stream<T>.multi((MultiStreamController<T> c) async {
      final Completer<void>? g = streamGate;
      if (g != null) await g.future;
      c.add(read());
      final StreamSubscription<void> sub = _changes.stream.listen(
        (_) => c.add(read()),
      );
      c.onCancel = sub.cancel;
    });
  }

  List<ItemRequest> _sorted(bool Function(ItemRequest) test) =>
      _requests.values.where(test).toList()..sort((
        ItemRequest a,
        ItemRequest b,
      ) {
        // Like the Firestore query: updatedAt, then document id, newest first.
        final int t = b.updatedAt.compareTo(a.updatedAt);
        return t != 0 ? t : b.id.compareTo(a.id);
      });

  @override
  Stream<List<ItemRequest>> watchBox(String uid, RequestBox box) => _live(
    () => _sorted(
      (ItemRequest r) =>
          box == RequestBox.sent ? r.customerId == uid : r.travelerId == uid,
    ).take(RequestsRepository.pageSize).toList(),
  );

  @override
  Future<RequestPage> fetchOlder(
    String uid,
    RequestBox box,
    ItemRequest last,
  ) async {
    final List<ItemRequest> all = _sorted(
      (ItemRequest r) =>
          box == RequestBox.sent ? r.customerId == uid : r.travelerId == uid,
    );
    final int i = all.indexWhere((ItemRequest r) => r.id == last.id);
    final List<ItemRequest> rest = all
        .skip(i + 1)
        .take(RequestsRepository.pageSize)
        .toList();
    return RequestPage(
      rest,
      hasMore: all.length > i + 1 + RequestsRepository.pageSize,
    );
  }

  @override
  Stream<List<ItemRequest>> watchTripRequests(String uid, String tripId) =>
      _live(
        () => _sorted(
          (ItemRequest r) => r.travelerId == uid && r.tripId == tripId,
        ),
      );

  @override
  Stream<ItemRequest?> watchRequest(String requestId) =>
      _live(() => _requests[requestId]);

  @override
  Stream<List<RequestOffer>> watchOffers(String requestId) =>
      _live(() => List<RequestOffer>.of(_offers[requestId] ?? const []));

  @override
  Future<String> create(String uid, String tripId, RequestDraft draft) async {
    await _step('create');
    final Map<String, Object?> payload = draft.toPayload(tripId);
    created.add(payload);
    final String id = 'req-${_requests.length + 1}';
    final DateTime now = DateTime(2026, 12, 14, 10);
    _requests[id] = ItemRequest(
      id: id,
      tripId: tripId,
      customerId: uid,
      travelerId: 'traveler-of-$tripId',
      item: RequestItem(
        name: draft.itemName.trim(),
        quantity: draft.quantity ?? 1,
        altAllowed: draft.altAllowed,
      ),
      estimatedPriceQar: draft.estimatedPriceQar ?? 0,
      maxBudgetQar: draft.maxBudgetQar ?? 0,
      deliveryMethod: draft.deliveryMethod ?? DeliveryMethod.meetPublic,
      status: RequestStatus.submitted,
      currentFeeQar: draft.suggestedFeeQar ?? 0,
      offerCount: 1,
      openOfferId: 'o1-$id',
      openOfferBy: RequestRole.customer,
      openOfferExpiresAt: now.add(const Duration(hours: 24)),
      trip: const RequestTripSummary(
        traveler: PersonSummary(displayName: 'Mariam'),
        placeName: LocalizedText(ar: 'فيلاجيو', en: 'Villaggio Mall'),
      ),
      customer: const PersonSummary(displayName: 'Sara'),
      updatedAt: now,
      createdAt: now,
    );
    _offers[id] = <RequestOffer>[
      RequestOffer(
        id: 'o1-$id',
        byRole: RequestRole.customer,
        feeQar: draft.suggestedFeeQar ?? 0,
        status: OfferStatus.open,
        createdAt: now,
      ),
    ];
    _emit();
    return id;
  }

  ItemRequest _copy(
    ItemRequest r, {
    RequestStatus? status,
    int? fee,
    int? agreed,
    RequestRole? by,
    String? offerId,
    bool closeOffer = false,
    String? closeReason,
    int? offerCount,
  }) => ItemRequest(
    id: r.id,
    tripId: r.tripId,
    customerId: r.customerId,
    travelerId: r.travelerId,
    item: r.item,
    estimatedPriceQar: r.estimatedPriceQar,
    maxBudgetQar: r.maxBudgetQar,
    deliveryMethod: r.deliveryMethod,
    instructions: r.instructions,
    status: status ?? r.status,
    closeReason: closeReason ?? r.closeReason,
    openOfferId: closeOffer ? null : (offerId ?? r.openOfferId),
    openOfferBy: closeOffer ? null : (by ?? r.openOfferBy),
    openOfferExpiresAt: closeOffer ? null : r.openOfferExpiresAt,
    currentFeeQar: fee ?? r.currentFeeQar,
    agreedFeeQar: agreed ?? r.agreedFeeQar,
    offerCount: offerCount ?? r.offerCount,
    trip: r.trip,
    customer: r.customer,
    updatedAt: r.updatedAt.add(const Duration(minutes: 1)),
    createdAt: r.createdAt,
    orderStatus: r.orderStatus,
    isSample: r.isSample,
  );

  void _setOfferStatus(String requestId, OfferStatus status) {
    final List<RequestOffer> list = _offers[requestId] ?? <RequestOffer>[];
    for (int i = 0; i < list.length; i++) {
      final RequestOffer o = list[i];
      if (o.status == OfferStatus.open) {
        list[i] = RequestOffer(
          id: o.id,
          byRole: o.byRole,
          feeQar: o.feeQar,
          note: o.note,
          status: status,
          createdAt: o.createdAt,
        );
      }
    }
  }

  @override
  Future<void> makeOffer({
    required String requestId,
    required String replacesOfferId,
    required int feeQar,
    String? note,
  }) async {
    await _step('makeOffer');
    final ItemRequest r = _requests[requestId]!;
    final RequestRole by = r.openOfferBy == RequestRole.customer
        ? RequestRole.traveler
        : RequestRole.customer;
    _setOfferStatus(requestId, OfferStatus.countered);
    final String id = 'o${r.offerCount + 1}-$requestId';
    _offers[requestId]!.add(
      RequestOffer(
        id: id,
        byRole: by,
        feeQar: feeQar,
        note: note,
        status: OfferStatus.open,
      ),
    );
    _requests[requestId] = _copy(
      r,
      status: RequestStatus.negotiating,
      fee: feeQar,
      by: by,
      offerId: id,
      offerCount: r.offerCount + 1,
    );
    _emit();
  }

  @override
  Future<void> accept({
    required String requestId,
    required String offerId,
    required int feeQar,
  }) async {
    await _step('accept');
    final ItemRequest r = _requests[requestId]!;
    _setOfferStatus(requestId, OfferStatus.accepted);
    _requests[requestId] = _copy(
      r,
      status: RequestStatus.quoteAccepted,
      agreed: feeQar,
      closeOffer: true,
    );
    _emit();
  }

  @override
  Future<void> decline(String requestId, {DeclineReason? reason}) async {
    await _step('decline:${reason?.wire}');
    _setOfferStatus(requestId, OfferStatus.closed);
    _requests[requestId] = _copy(
      _requests[requestId]!,
      status: RequestStatus.rejected,
      closeReason: 'declined',
      closeOffer: true,
    );
    _emit();
  }

  @override
  Future<void> cancel(String requestId) async {
    await _step('cancel');
    _setOfferStatus(requestId, OfferStatus.closed);
    _requests[requestId] = _copy(
      _requests[requestId]!,
      status: RequestStatus.cancelled,
      closeReason: 'by_customer',
      closeOffer: true,
    );
    _emit();
  }

  @override
  Future<void> markSeen(String requestId) async {
    calls.add('markSeen');
    final ItemRequest? r = _requests[requestId];
    if (r != null && r.status == RequestStatus.submitted) {
      _requests[requestId] = _copy(r, status: RequestStatus.reviewing);
      _emit();
    }
  }
}

/// A request builder for tests. [customer] and [traveler] are uids.
ItemRequest testRequest({
  String id = 'r1',
  String customer = 'test-user',
  String traveler = 'mariam',
  RequestStatus status = RequestStatus.submitted,
  RequestRole openBy = RequestRole.customer,
  int fee = 10,
  int? agreed,
  int offerCount = 1,
  DateTime? expires,
  String? closeReason,
  String? name = 'Starbucks coffee',
  String? url,
  String? placeId,
  OrderStatus? orderStatus,
  bool isSample = false,
  DateTime? departure,
  bool travelerDeleted = false,
}) {
  final DateTime now = DateTime(2026, 12, 14, 10);
  return ItemRequest(
    id: id,
    tripId: 'sample_trip_1',
    customerId: customer,
    travelerId: traveler,
    item: RequestItem(
      name: name,
      description: 'Caramel latte',
      quantity: 2,
      brand: 'Starbucks',
      url: url,
      altAllowed: true,
    ),
    estimatedPriceQar: 40,
    maxBudgetQar: 50,
    deliveryMethod: DeliveryMethod.meetPublic,
    instructions: 'No sugar',
    status: status,
    closeReason: closeReason,
    openOfferId: status.isOpen ? 'o-$id' : null,
    openOfferBy: status.isOpen ? openBy : null,
    openOfferExpiresAt: status.isOpen
        ? (expires ?? now.add(const Duration(hours: 20)))
        : null,
    currentFeeQar: fee,
    agreedFeeQar: agreed,
    offerCount: offerCount,
    trip: RequestTripSummary(
      placeId: placeId,
      traveler: travelerDeleted
          ? const PersonSummary(displayName: null, deleted: true)
          : const PersonSummary(displayName: 'Mariam'),
      placeName: const LocalizedText(ar: 'فيلاجيو', en: 'Villaggio Mall'),
      category: TripCategory.malls,
      departureAt: departure,
    ),
    customer: const PersonSummary(displayName: 'Sara'),
    updatedAt: now,
    createdAt: now,
    orderStatus: orderStatus,
    isSample: isSample,
  );
}
