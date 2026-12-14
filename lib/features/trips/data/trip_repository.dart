import '../domain/place.dart';
import '../domain/trip.dart';
import '../domain/trip_draft.dart';

/// Reads and publishes trips.
///
/// Phase 1: only [SampleTripRepository] (MOCK, in memory).
/// Phase 4: a Firestore implementation that publishes through a callable
/// Cloud Function, so the app never writes trip status itself.
abstract interface class TripRepository {
  Future<List<Trip>> fetchTrips();

  Future<List<Place>> fetchPlaces();

  Future<List<Area>> fetchAreas();

  Future<Trip> publish(TripDraft draft);
}
