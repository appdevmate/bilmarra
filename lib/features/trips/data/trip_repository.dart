import '../domain/place.dart';
import '../domain/trip.dart';
import '../domain/trip_draft.dart';
import '../domain/trip_query.dart';

/// Reads trips and places (Phase 3) and publishes trips.
///
/// - [FirestoreTripRepository]: trips and places from Firestore (the
///   emulator with seeded SAMPLE data until a real project is approved).
/// - [SampleTripRepository]: in memory, for widget tests.
///
/// [publish] stays an in-memory MOCK until Phase 4 adds the callable
/// function, so the app never writes trip status itself.
abstract interface class TripRepository {
  /// Firestore rules allow at most 20 trips per list query.
  static const int pageSize = 20;

  /// Most place ids in one query: 2 statuses x 15 ids = 30 disjunctions,
  /// Firestore's limit.
  static const int placeIdsPerQuery = 15;

  /// Most place ids searched at all (two queries, merged, each with its
  /// own cursor). The search screen says when more places matched.
  static const int maxPlaceIds = 30;

  /// Visible trips (published or active, not yet back), ordered by
  /// expected return time. Pass [after] from the previous page.
  Future<TripPage> searchTrips(
    TripServerFilter filter, {
    TripCursor? after,
    int limit = pageSize,
  });

  /// The most recently posted visible trips that are not over yet
  /// (Home "Recently posted"), newest first, at most [pageSize].
  Future<List<Trip>> newestTrips();

  /// One visible trip, or null when it does not exist or is hidden.
  Future<Trip?> fetchTrip(String id);

  /// Upcoming visible trips of one traveler (max [pageSize]).
  Future<List<Trip>> tripsByTraveler(String travelerId);

  Future<List<Place>> fetchPlaces();

  Future<List<Area>> fetchAreas();

  Future<Trip> publish(TripDraft draft);
}
