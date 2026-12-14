import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/config/clock_provider.dart';
import '../data/sample_trip_repository.dart';
import '../data/trip_repository.dart';
import '../domain/place.dart';
import '../domain/trip.dart';
import '../domain/trip_enums.dart';

/// Phase 1 uses the MOCK repository. Phase 4 swaps in Firestore here.
final tripRepositoryProvider = Provider<TripRepository>(
  (ref) => SampleTripRepository(clock: ref.watch(clockProvider)),
);

/// Trips the user may see. International trips are removed here while the
/// feature flag is off, so no screen can show them by mistake.
final tripsProvider = FutureProvider<List<Trip>>((ref) async {
  final List<Trip> trips = await ref.watch(tripRepositoryProvider).fetchTrips();
  return visibleTrips(trips);
});

List<Trip> visibleTrips(
  List<Trip> trips, {
  bool internationalEnabled = AppConfig.internationalTripsEnabled,
}) => internationalEnabled
    ? trips
    : trips.where((Trip t) => !t.isInternational).toList();

final placesProvider = FutureProvider<List<Place>>(
  (ref) => ref.watch(tripRepositoryProvider).fetchPlaces(),
);

final areasProvider = FutureProvider<List<Area>>(
  (ref) => ref.watch(tripRepositoryProvider).fetchAreas(),
);

/// Home screen groupings (SPEC section 7). Pure functions: unit tested.
class HomeSections {
  HomeSections.from(List<Trip> trips, DateTime now)
    : nearYou =
          (trips
              .where(
                (Trip t) => !t.isInternational && t.isAcceptingRequests(now),
              )
              .toList()
            ..sort(
              (Trip a, Trip b) => (a.approxDistanceKm ?? double.infinity)
                  .compareTo(b.approxDistanceKm ?? double.infinity),
            )),
      today = trips
          .where(
            (Trip t) => t.departsOn(now) && now.isBefore(t.expectedReturnAt),
          )
          .toList(),
      international = trips.where((Trip t) => t.isInternational).toList(),
      recent = (List<Trip>.of(trips)
        ..sort((Trip a, Trip b) => b.createdAt.compareTo(a.createdAt))),
      popularDestinations = _popular(trips);

  final List<Trip> nearYou;
  final List<Trip> today;
  final List<Trip> international;
  final List<Trip> recent;
  final List<Place> popularDestinations;

  static List<Place> _popular(List<Trip> trips) {
    final Map<String, int> counts = <String, int>{};
    final Map<String, Place> byId = <String, Place>{};
    for (final Trip t in trips) {
      counts.update(t.destination.id, (int c) => c + 1, ifAbsent: () => 1);
      byId[t.destination.id] = t.destination;
    }
    final List<String> ids = counts.keys.toList()
      ..sort((String a, String b) => counts[b]!.compareTo(counts[a]!));
    return <Place>[for (final String id in ids) byId[id]!];
  }
}

/// Filter for the Trips tab (search text or category from Home).
class TripFilter {
  const TripFilter({this.query = '', this.category});

  final String query;
  final TripCategory? category;

  bool get isEmpty => query.trim().isEmpty && category == null;

  List<Trip> apply(List<Trip> trips) => trips
      .where(
        (Trip t) =>
            (category == null || t.category == category) &&
            (t.destination.name.matches(query) ||
                t.startArea.name.matches(query)),
      )
      .toList();
}
