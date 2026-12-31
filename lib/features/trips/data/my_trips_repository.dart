import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';

import '../domain/trip.dart';
import '../domain/trip_action_failure.dart';
import '../domain/trip_draft.dart';
import 'trip_mapper.dart';

/// The signed-in traveler's own trips (Phase 4, ADR 0007): publish, edit,
/// cancel, mark as done, and the My trips list. Kept apart from the
/// discovery reads in [FirestoreTripRepository].
///
/// The app never writes `trips`: every change is a callable function
/// (golden rule: status only through the backend state machine).
abstract interface class MyTripsRepository {
  /// Firestore rules allow at most 20 trips per list query.
  static const int pageSize = 20;

  /// Publishes [draft]. Returns the new trip id.
  /// Throws [TripActionFailure].
  Future<String> publish(TripDraft draft);

  /// Replaces the trip's details. Throws [TripActionFailure].
  Future<void> update(String tripId, TripDraft draft);

  Future<void> cancel(String tripId);

  Future<void> complete(String tripId);

  /// The user's newest trips in any status, newest departure first
  /// (at most [pageSize]). Updates live.
  Stream<List<Trip>> watchMyTrips(String uid);

  /// One of the user's own trips in any status, or null.
  Future<Trip?> fetchMyTrip(String uid, String tripId);
}

/// The callable payload for a draft (times in epoch milliseconds). Only the
/// keys the backend accepts (functions/src/trips.ts TRIP_INPUT_KEYS).
Map<String, Object?> tripPayload(TripDraft draft) => <String, Object?>{
  'placeId': draft.destination?.id,
  'category': draft.category?.name,
  'departureAt': draft.departureAt?.millisecondsSinceEpoch,
  'expectedReturnAt': draft.expectedReturnAt?.millisecondsSinceEpoch,
  'startAreaId': draft.startArea?.id,
  'deliveryMethods': <String>[for (final m in draft.deliveryMethods) m.name],
  'capacity': <String, Object?>{
    'maxRequests': draft.maxRequests,
    'smallItemsOnly': draft.smallItemsOnly,
    'noFragile': draft.noFragile,
    'maxWeightKg': draft.maxWeightKgText.trim().isEmpty
        ? null
        : draft.maxWeightKg,
  },
  'minServiceFeeQar': draft.minServiceFeeQar,
  'notes': draft.notes.trim().isEmpty ? null : draft.notes.trim(),
};

/// Maps a callable error to [TripActionFailure]. Pure: unit tested.
TripActionFailure mapTripCallableError(String code, String? message) {
  final TripActionFailureCode failure = switch ((code, message)) {
    ('failed-precondition', 'phone-required') =>
      TripActionFailureCode.phoneRequired,
    ('failed-precondition', 'international-disabled') =>
      TripActionFailureCode.internationalDisabled,
    ('failed-precondition', 'not-editable') =>
      TripActionFailureCode.notEditable,
    ('failed-precondition', 'has-commitments') =>
      TripActionFailureCode.hasCommitments,
    ('failed-precondition', 'has-purchased-orders') =>
      TripActionFailureCode.hasPurchasedOrders,
    ('failed-precondition', 'not-cancellable') ||
    (
      'failed-precondition',
      'not-completable',
    ) => TripActionFailureCode.notAllowedNow,
    ('failed-precondition', 'profile-required') ||
    ('unauthenticated', _) => TripActionFailureCode.signInRequired,
    ('resource-exhausted', 'open-trips-limit') =>
      TripActionFailureCode.openTripsLimit,
    ('resource-exhausted', _) => TripActionFailureCode.rateLimited,
    ('invalid-argument', 'contact-info') => TripActionFailureCode.contactInfo,
    ('invalid-argument', 'item-not-allowed') =>
      TripActionFailureCode.itemNotAllowed,
    ('invalid-argument', _) => TripActionFailureCode.invalidInput,
    ('not-found', 'place-not-found') => TripActionFailureCode.placeNotFound,
    ('not-found', _) => TripActionFailureCode.notFound,
    ('permission-denied', 'account-blocked') => TripActionFailureCode.blocked,
    ('permission-denied', _) => TripActionFailureCode.suspended,
    ('unavailable', _) ||
    ('deadline-exceeded', _) => TripActionFailureCode.network,
    _ => TripActionFailureCode.unknown,
  };
  // "invalid-departureAt" -> "departureAt": the wizard opens that step.
  final String? field =
      failure == TripActionFailureCode.invalidInput &&
          message != null &&
          message.startsWith('invalid-')
      ? message.substring('invalid-'.length)
      : null;
  return TripActionFailure(failure, field);
}

class FirebaseMyTripsRepository implements MyTripsRepository {
  FirebaseMyTripsRepository(this._db, this._fn);

  final FirebaseFirestore _db;
  final FirebaseFunctions _fn;

  Future<Object?> _call(String name, Map<String, Object?> data) async {
    try {
      final HttpsCallableResult<Object?> result = await _fn
          .httpsCallable(name)
          .call<Object?>(data);
      return result.data;
    } on FirebaseFunctionsException catch (e) {
      if (kDebugMode) debugPrint('Bilmarra backend error: $name ${e.code}');
      throw mapTripCallableError(e.code, e.message);
    }
  }

  @override
  Future<String> publish(TripDraft draft) async {
    final Object? data = await _call('publishTrip', tripPayload(draft));
    // Android and iOS return Map<Object?, Object?>: never cast the map.
    final Object? id = data is Map ? data['tripId'] : null;
    if (id is! String) {
      throw const TripActionFailure(TripActionFailureCode.unknown);
    }
    return id;
  }

  @override
  Future<void> update(String tripId, TripDraft draft) async {
    await _call('updateTrip', <String, Object?>{
      'tripId': tripId,
      ...tripPayload(draft),
    });
  }

  @override
  Future<void> cancel(String tripId) async {
    await _call('cancelTrip', <String, Object?>{'tripId': tripId});
  }

  @override
  Future<void> complete(String tripId) async {
    await _call('completeTrip', <String, Object?>{'tripId': tripId});
  }

  @override
  Stream<List<Trip>> watchMyTrips(String uid) => _db
      .collection('trips')
      .where('travelerId', isEqualTo: uid)
      .orderBy('departureAt', descending: true)
      .limit(MyTripsRepository.pageSize)
      .snapshots()
      .map(
        (QuerySnapshot<Map<String, dynamic>> snap) => <Trip>[
          for (final QueryDocumentSnapshot<Map<String, dynamic>> d in snap.docs)
            ?tripFromFirestore(d.id, d.data(), uid),
        ],
      );

  @override
  Future<Trip?> fetchMyTrip(String uid, String tripId) async {
    try {
      final DocumentSnapshot<Map<String, dynamic>> d = await _db
          .collection('trips')
          .doc(tripId)
          .get();
      final Map<String, dynamic>? data = d.data();
      if (data == null) return null;
      final Trip? trip = tripFromFirestore(d.id, data, uid);
      return trip != null && trip.traveler.id == uid ? trip : null;
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') return null;
      rethrow;
    }
  }
}
