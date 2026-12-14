import '../domain/place.dart';
import '../domain/traveler_summary.dart';
import '../domain/trip.dart';
import '../domain/trip_draft.dart';
import '../domain/trip_enums.dart';
import 'sample_data.dart';
import 'trip_repository.dart';

/// MOCK repository for Phase 1. Keeps trips in memory only.
///
/// Published trips are lost when the app closes. No backend, no network.
class SampleTripRepository implements TripRepository {
  SampleTripRepository({required this._clock}) {
    _trips = buildSampleTrips(_clock());
  }

  final DateTime Function() _clock;
  late final List<Trip> _trips;
  int _nextId = 1;

  /// The signed-in user does not exist until Phase 2. Sample stand-in.
  static const TravelerSummary sampleCurrentUser = TravelerSummary(
    id: 'sample_current_user',
    displayName: '',
    rating: 0,
    ratingCount: 0,
    verificationLevel: 0,
    isCurrentUser: true,
  );

  @override
  Future<List<Trip>> fetchTrips() async => List<Trip>.unmodifiable(_trips);

  @override
  Future<List<Place>> fetchPlaces() async => SamplePlaces.all;

  @override
  Future<List<Area>> fetchAreas() async => SampleAreas.all;

  @override
  Future<Trip> publish(TripDraft draft) async {
    final Trip trip = Trip(
      id: 'local_trip_${_nextId++}',
      traveler: sampleCurrentUser,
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
      createdAt: _clock(),
      notes: draft.notes.trim().isEmpty ? null : draft.notes.trim(),
    );
    _trips.insert(0, trip);
    return trip;
  }
}
