import 'dart:async';

import 'package:bilmarra/features/trips/domain/place.dart';
import 'package:bilmarra/features/trips/domain/traveler_summary.dart';
import 'package:bilmarra/features/trips/domain/trip.dart';
import 'package:bilmarra/features/trips/domain/trip_action_failure.dart';
import 'package:bilmarra/features/trips/domain/trip_draft.dart';
import 'package:bilmarra/features/trips/domain/trip_enums.dart';
import 'package:bilmarra/features/trips/domain/trip_query.dart';
import 'package:bilmarra/features/trips/data/my_trips_repository.dart';

import 'sample_data.dart';

import 'package:bilmarra/features/trips/data/trip_repository.dart';

/// MOCK repository for tests. Keeps trips in memory only. No backend, no
/// network. The app itself reads Firestore (FirestoreTripRepository).
class SampleTripRepository implements TripRepository {
  SampleTripRepository({required this._clock, List<Trip>? trips}) {
    _trips = trips ?? buildSampleTrips(_clock());
  }

  final DateTime Function() _clock;
  late final List<Trip> _trips;

  /// The signed-in user in tests (set by [SampleMyTripsRepository]): their
  /// own trips can be opened in any status, as the rules allow.
  String? ownerUid;

  /// Number of [searchTrips] calls (tests check paging).
  int searchCalls = 0;

  /// The next call throws this, once (tests check error states).
  Object? failNext;

  /// The signed-in user's own trips published on this device. Sample.
  static const TravelerSummary sampleCurrentUser = TravelerSummary(
    id: 'sample_current_user',
    displayName: '',
    rating: 0,
    ratingCount: 0,
    verificationLevel: 0,
    isCurrentUser: true,
  );

  void _maybeFail() {
    final Object? f = failNext;
    if (f != null) {
      failNext = null;
      throw f;
    }
  }

  bool _visible(Trip t, DateTime now) =>
      (t.status == TripStatus.published || t.status == TripStatus.active) &&
      t.expectedReturnAt.isAfter(now) &&
      !t.isInternational;

  @override
  Future<List<Trip>> newestTrips() async {
    _maybeFail();
    final DateTime now = _clock();
    return (_trips.where((Trip t) => _visible(t, now)).toList()
          ..sort((Trip a, Trip b) => b.createdAt.compareTo(a.createdAt)))
        .take(TripRepository.pageSize)
        .toList();
  }

  @override
  Future<TripPage> searchTrips(
    TripServerFilter filter, {
    TripCursor? after,
    int limit = TripRepository.pageSize,
  }) async {
    searchCalls++;
    _maybeFail();
    final DateTime now = _clock();
    final List<Trip> all =
        _trips
            .where(
              (Trip t) =>
                  _visible(t, now) &&
                  (filter.backAfter == null ||
                      !t.expectedReturnAt.isBefore(filter.backAfter!)) &&
                  (filter.placeIds == null ||
                      filter.placeIds!.contains(t.destination.id)) &&
                  (filter.category == null || t.category == filter.category) &&
                  (filter.areaId == null || t.startArea.id == filter.areaId),
            )
            .toList()
          ..sort(
            (Trip a, Trip b) =>
                a.expectedReturnAt.compareTo(b.expectedReturnAt),
          );
    final int start = (after?.token as int?) ?? 0;
    final int end = (start + limit).clamp(0, all.length);
    return TripPage(
      trips: all.sublist(start.clamp(0, all.length), end),
      next: end < all.length ? TripCursor(end) : null,
    );
  }

  @override
  Future<Trip?> fetchTrip(String id) async {
    _maybeFail();
    for (final Trip t in _trips) {
      // The owner may open their own trip in any status (firestore.rules).
      if (t.id == id) {
        final bool own = t.traveler.isCurrentUser || t.traveler.id == ownerUid;
        return _visible(t, _clock()) || own ? t : null;
      }
    }
    return null;
  }

  @override
  Future<List<Trip>> tripsByTraveler(String travelerId) async {
    _maybeFail();
    final DateTime now = _clock();
    return _trips
        .where((Trip t) => t.traveler.id == travelerId && _visible(t, now))
        .take(TripRepository.pageSize)
        .toList();
  }

  @override
  Future<List<Place>> fetchPlaces() async => SamplePlaces.all;

  @override
  Future<List<Area>> fetchAreas() async => SampleAreas.all;

  /// Adds or replaces a trip (used by [SampleMyTripsRepository]).
  void put(Trip trip) {
    _trips.removeWhere((Trip t) => t.id == trip.id);
    _trips.insert(0, trip);
  }

  /// Every trip, any status (tests).
  List<Trip> get all => List<Trip>.unmodifiable(_trips);

  /// Any trip by id, whatever its status (owner views in tests).
  Trip? byId(String id) {
    for (final Trip t in _trips) {
      if (t.id == id) return t;
    }
    return null;
  }
}

/// A trip built from a draft, in memory (MOCK, tests only).
Trip buildLocalTrip(
  TripDraft draft, {
  required String id,
  required DateTime now,
  TravelerSummary traveler = SampleTripRepository.sampleCurrentUser,
  TripStatus status = TripStatus.published,
}) => Trip(
  id: id,
  traveler: traveler,
  destination: draft.destination!,
  category: draft.category!,
  startArea: draft.startArea!,
  departureAt: draft.departureAt!,
  expectedReturnAt: draft.expectedReturnAt!,
  deliveryMethods: Set<DeliveryMethod>.unmodifiable(draft.deliveryMethods),
  capacity: TripCapacity(
    maxRequests: draft.maxRequests,
    smallItemsOnly: draft.smallItemsOnly,
    noFragile: draft.noFragile,
    maxWeightKg: draft.maxWeightKg,
  ),
  minServiceFeeQar: draft.minServiceFeeQar!,
  acceptedRequests: 0,
  status: status,
  createdAt: now,
  notes: draft.notes.trim().isEmpty ? null : draft.notes.trim(),
  isSample: true,
);

/// MOCK [MyTripsRepository] for tests: publishes into a
/// [SampleTripRepository] in memory, so the trip shows in discovery too.
/// Follows the backend state table (functions/src/trips.ts).
class SampleMyTripsRepository implements MyTripsRepository {
  SampleMyTripsRepository(
    this.trips, {
    required this.clock,
    this.uid = 'test-user',
  }) {
    trips.ownerUid = uid;
  }

  final SampleTripRepository trips;
  final DateTime Function() clock;
  final String uid;
  int _nextId = 1;

  /// The next action throws this, once (tests check error states).
  TripActionFailure? failNext;

  final StreamController<void> _changes = StreamController<void>.broadcast();

  TravelerSummary get _me => TravelerSummary(
    id: uid,
    displayName: 'Sara',
    rating: 0,
    ratingCount: 0,
    verificationLevel: 0,
    isCurrentUser: true,
  );

  void _maybeFail() {
    final TripActionFailure? f = failNext;
    if (f != null) {
      failNext = null;
      throw f;
    }
  }

  Trip _require(String id) {
    final Trip? t = trips.byId(id);
    if (t == null || t.traveler.id != uid) {
      throw const TripActionFailure(TripActionFailureCode.notFound);
    }
    return t;
  }

  Trip _withStatus(Trip t, TripStatus status) => Trip(
    id: t.id,
    traveler: t.traveler,
    destination: t.destination,
    category: t.category,
    startArea: t.startArea,
    departureAt: t.departureAt,
    expectedReturnAt: t.expectedReturnAt,
    deliveryMethods: t.deliveryMethods,
    capacity: t.capacity,
    minServiceFeeQar: t.minServiceFeeQar,
    acceptedRequests: t.acceptedRequests,
    status: status,
    createdAt: t.createdAt,
    notes: t.notes,
    isInternational: t.isInternational,
    isSample: t.isSample,
  );

  @override
  Future<String> publish(TripDraft draft) async {
    _maybeFail();
    final String id = 'my_trip_${_nextId++}';
    trips.put(buildLocalTrip(draft, id: id, now: clock(), traveler: _me));
    _changes.add(null);
    return id;
  }

  @override
  Future<void> update(String tripId, TripDraft draft) async {
    _maybeFail();
    final Trip old = _require(tripId);
    if (old.status != TripStatus.published) {
      throw const TripActionFailure(TripActionFailureCode.notEditable);
    }
    trips.put(
      buildLocalTrip(draft, id: tripId, now: old.createdAt, traveler: _me),
    );
    _changes.add(null);
  }

  @override
  Future<void> cancel(String tripId) async {
    _maybeFail();
    final Trip t = _require(tripId);
    if (t.status != TripStatus.published && t.status != TripStatus.active) {
      throw const TripActionFailure(TripActionFailureCode.notAllowedNow);
    }
    trips.put(_withStatus(t, TripStatus.cancelled));
    _changes.add(null);
  }

  @override
  Future<void> complete(String tripId) async {
    _maybeFail();
    final Trip t = _require(tripId);
    final bool started =
        t.status == TripStatus.active ||
        (t.status == TripStatus.published && !t.departureAt.isAfter(clock()));
    if (!started) {
      throw const TripActionFailure(TripActionFailureCode.notAllowedNow);
    }
    trips.put(_withStatus(t, TripStatus.completed));
    _changes.add(null);
  }

  List<Trip> _mine() =>
      trips.all.where((Trip t) => t.traveler.id == uid).toList()
        ..sort((Trip a, Trip b) => b.departureAt.compareTo(a.departureAt));

  @override
  Stream<List<Trip>> watchMyTrips(String uid) async* {
    yield _mine();
    yield* _changes.stream.map((_) => _mine());
  }

  @override
  Future<Trip?> fetchMyTrip(String uid, String tripId) async {
    final Trip? t = trips.byId(tripId);
    return t != null && t.traveler.id == uid ? t : null;
  }
}
