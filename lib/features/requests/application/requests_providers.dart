import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_providers.dart';
import '../../profile/application/profile_providers.dart';
import '../../trips/application/trip_actions.dart';
import '../data/requests_repository.dart';
import '../domain/item_request.dart';
import '../domain/request_form.dart';

/// The one place that chooses the requests data source. Tests override it
/// with a fake.
final requestsRepositoryProvider = Provider<RequestsRepository>(
  (ref) => FirebaseRequestsRepository(
    ref.watch(firestoreProvider),
    ref.watch(functionsProvider),
    ref.watch(storageProvider),
  ),
);

/// The newest requests of the Sent or Received list, live.
final requestBoxProvider = StreamProvider.autoDispose
    .family<List<ItemRequest>, RequestBox>((ref, RequestBox box) {
      final String? uid = ref.watch(currentUidProvider);
      if (uid == null) return Stream<List<ItemRequest>>.value(const []);
      return ref.watch(requestsRepositoryProvider).watchBox(uid, box);
    });

/// Requests on one of the user's own trips (the trip owner's view).
final tripRequestsProvider = StreamProvider.autoDispose
    .family<List<ItemRequest>, String>((ref, String tripId) {
      final String? uid = ref.watch(currentUidProvider);
      if (uid == null) return Stream<List<ItemRequest>>.value(const []);
      return ref
          .watch(requestsRepositoryProvider)
          .watchTripRequests(uid, tripId);
    });

/// One request, live. Null: missing, or the user is not a party.
final requestProvider = StreamProvider.autoDispose.family<ItemRequest?, String>(
  (ref, String requestId) {
    if (ref.watch(currentUidProvider) == null) {
      return Stream<ItemRequest?>.value(null);
    }
    return ref.watch(requestsRepositoryProvider).watchRequest(requestId);
  },
);

/// The offer history of a request, live.
final requestOffersProvider = StreamProvider.autoDispose
    .family<List<RequestOffer>, String>((ref, String requestId) {
      if (ref.watch(currentUidProvider) == null) {
        return Stream<List<RequestOffer>>.value(const <RequestOffer>[]);
      }
      return ref.watch(requestsRepositoryProvider).watchOffers(requestId);
    });

/// Every request change goes through here (Phase 5). Lists and the request
/// page update by themselves (live queries); trip views are refreshed
/// because the accepted count on a trip changes. A plain [Provider] that is
/// never disposed, so the refresh still runs when the screen has closed.
class RequestActions {
  RequestActions(this._ref);

  final Ref _ref;

  RequestsRepository get _repo => _ref.read(requestsRepositoryProvider);

  /// Sends a new request. Returns its id. Throws RequestFailure.
  Future<String> create(String tripId, RequestDraft draft) async {
    final String? uid = _ref.read(currentUidProvider);
    if (uid == null) throw StateError('Not signed in');
    try {
      return await _repo.create(uid, tripId, draft);
    } finally {
      _refreshTrip(tripId);
    }
  }

  Future<void> counter(ItemRequest r, int feeQar, {String? note}) =>
      _repo.makeOffer(
        requestId: r.id,
        replacesOfferId: r.openOfferId ?? '',
        feeQar: feeQar,
        note: note,
      );

  Future<void> accept(ItemRequest r) async {
    try {
      await _repo.accept(
        requestId: r.id,
        offerId: r.openOfferId ?? '',
        feeQar: r.currentFeeQar,
      );
    } finally {
      _refreshTrip(r.tripId);
    }
  }

  Future<void> decline(ItemRequest r, {DeclineReason? reason}) =>
      _repo.decline(r.id, reason: reason);

  Future<void> cancel(ItemRequest r) async {
    try {
      await _repo.cancel(r.id);
    } finally {
      _refreshTrip(r.tripId);
    }
  }

  /// Best effort: a failure here changes nothing for the user.
  Future<void> markSeen(String requestId) async {
    try {
      await _repo.markSeen(requestId);
    } on Object {
      // The status moves the next time the page opens.
    }
  }

  void _refreshTrip(String tripId) =>
      _ref.read(tripActionsProvider).refresh(tripId);
}

final requestActionsProvider = Provider<RequestActions>(RequestActions.new);

/// "Request again" (SPEC 22-D): a filled-in form waiting for the next
/// request form the customer opens, on an open trip to the same place.
///
/// A plain holder, not provider state: the form reads it once in
/// initState, where changing provider state is not allowed, and no widget
/// needs to rebuild when it changes. It is made again when the signed-in
/// user changes, so the next user never sees the earlier user's item, and
/// it fills only a form for a trip to the same place.
class RepeatRequestController {
  RequestDraft? _pending;
  String? _placeId;

  void start(ItemRequest from) {
    final RequestItem item = from.item;
    _placeId = from.trip.placeId;
    _pending = RequestDraft(
      itemName: item.name ?? '',
      description: item.description ?? '',
      quantityText: '${item.quantity}',
      priceText: '${from.estimatedPriceQar}',
      budgetText: '${from.maxBudgetQar}',
      feeText: '${from.agreedFeeQar ?? from.currentFeeQar}',
      productUrl: item.url ?? '',
      brand: item.brand ?? '',
      altAllowed: item.altAllowed,
      instructions: from.instructions ?? '',
    );
  }

  /// Returns the waiting draft once, then forgets it. Null (and kept) when
  /// the form is for a trip to another place.
  RequestDraft? take(String placeId) {
    final RequestDraft? d = _pending;
    if (d == null || (_placeId != null && _placeId != placeId)) return null;
    _pending = null;
    _placeId = null;
    return d;
  }
}

final repeatRequestProvider = Provider<RepeatRequestController>((Ref ref) {
  ref.watch(currentUidProvider); // a new holder for each signed-in user
  return RepeatRequestController();
});
