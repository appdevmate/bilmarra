import '../domain/place.dart';
import '../domain/traveler_summary.dart';
import '../domain/trip.dart';
import '../domain/trip_draft.dart';
import '../domain/trip_enums.dart';
import '../domain/trip_query.dart';
import 'sample_data.dart';
import 'trip_repository.dart';

/// MOCK repository. Keeps trips in memory only (widget tests, and the
/// in-memory "I'm Going" publish until Phase 4). No backend, no network.
class SampleTripRepository implements TripRepository {
  SampleTripRepository({required this._clock, List<Trip>? trips}) {
    _trips = trips ?? buildSampleTrips(_clock());
  }

  final DateTime Function() _clock;
  late final List<Trip> _trips;
  int _nextId = 1;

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
      if (t.id == id) return _visible(t, _clock()) ? t : null;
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

  @override
  Future<Trip> publish(TripDraft draft) async {
    final Trip trip = buildLocalTrip(
      draft,
      id: 'local_trip_${_nextId++}',
      now: _clock(),
    );
    _trips.insert(0, trip);
    return trip;
  }
}

/// A trip published on this device only (MOCK until Phase 4).
Trip buildLocalTrip(
  TripDraft draft, {
  required String id,
  required DateTime now,
}) => Trip(
  id: id,
  traveler: SampleTripRepository.sampleCurrentUser,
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
  status: TripStatus.published,
  createdAt: now,
  notes: draft.notes.trim().isEmpty ? null : draft.notes.trim(),
  isSample: true,
);
