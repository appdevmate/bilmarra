import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/clock_provider.dart';
import '../../../core/firebase/firebase_providers.dart';
import '../../../core/preferences/preferences_provider.dart';
import '../../profile/application/profile_providers.dart';
import '../../profile/domain/qatar_area.dart';
import '../../profile/domain/user_profile.dart';
import '../data/firestore_trip_repository.dart';
import '../data/recent_searches_repository.dart';
import '../data/report_repository.dart';
import '../data/trip_repository.dart';
import '../domain/map_point.dart';
import '../domain/place.dart';
import '../domain/trip.dart';
import '../domain/trip_query.dart';

/// The one place that chooses the trips data source. Firestore (emulator
/// with SAMPLE data until a real project); tests override it with
/// SampleTripRepository.
final tripRepositoryProvider = Provider<TripRepository>(
  (ref) => FirestoreTripRepository(
    ref.watch(firestoreProvider),
    clock: ref.watch(clockProvider),
    currentUid: () => ref.read(currentUidProvider),
  ),
);

final reportRepositoryProvider = Provider<ReportRepository>(
  (ref) => FirebaseReportRepository(ref.watch(functionsProvider)),
);

final recentSearchesRepositoryProvider = Provider<RecentSearchesRepository>(
  (ref) => PrefsRecentSearchesRepository(ref.watch(sharedPreferencesProvider)),
);

/// The destination catalog (small; loaded once).
final placesProvider = FutureProvider<List<Place>>(
  (ref) => ref.watch(tripRepositoryProvider).fetchPlaces(),
);

/// Start areas for the "I'm Going" wizard (sample until Phase 4).
final areasProvider = FutureProvider<List<Area>>(
  (ref) => ref.watch(tripRepositoryProvider).fetchAreas(),
);

/// Home screen trips: one small query of its own (not the Trips tab state).
final homeTripsProvider = FutureProvider<List<Trip>>((ref) async {
  final TripPage page = await ref
      .watch(tripRepositoryProvider)
      .searchTrips(const TripServerFilter());
  return page.trips;
});

/// One trip for the details page. Null: not found or no longer visible.
final tripDetailsProvider = FutureProvider.autoDispose.family<Trip?, String>(
  (ref, String id) => ref.watch(tripRepositoryProvider).fetchTrip(id),
);

/// A traveler's upcoming trips (public profile page).
final travelerTripsProvider = FutureProvider.autoDispose
    .family<List<Trip>, String>(
      (ref, String uid) =>
          ref.watch(tripRepositoryProvider).tripsByTraveler(uid),
    );

/// A traveler's public profile (signed-in users only, firestore.rules).
final travelerProfileProvider = StreamProvider.autoDispose
    .family<PublicProfile?, String>(
      (ref, String uid) =>
          ref.watch(profileRepositoryProvider).watchPublicProfile(uid),
    );

/// The area used for "near you" and distances (owner decision D3: the
/// user picks it; no GPS). Default: the profile city, else Doha.
class HomeAreaController extends Notifier<String> {
  static const String prefKey = 'home_area';

  @override
  String build() {
    final String? stored = ref
        .watch(sharedPreferencesProvider)
        .getString(prefKey);
    if (stored != null && AreaCentres.byId.containsKey(stored)) return stored;
    final QatarArea? city = ref.watch(
      myProfileProvider.select((AsyncValue<PublicProfile?> p) => p.value?.city),
    );
    return city?.id ?? QatarArea.doha.id;
  }

  Future<void> choose(QatarArea area) async {
    state = area.id;
    await ref.read(sharedPreferencesProvider).setString(prefKey, area.id);
  }
}

final homeAreaProvider = NotifierProvider<HomeAreaController, String>(
  HomeAreaController.new,
);

/// Recent searches on this device (max 10, newest first).
class RecentSearchesController extends Notifier<List<RecentSearch>> {
  RecentSearchesRepository get _repo =>
      ref.read(recentSearchesRepositoryProvider);

  @override
  List<RecentSearch> build() =>
      ref.watch(recentSearchesRepositoryProvider).load();

  Future<void> add(RecentSearch search) async {
    if (search.text.trim().isEmpty && search.category == null) return;
    final RecentSearch clean = RecentSearch(
      text: search.text.trim(),
      category: search.category,
    );
    state = <RecentSearch>[
      clean,
      ...state.where((RecentSearch s) => s != clean),
    ].take(RecentSearchesRepository.maxEntries).toList();
    await _repo.save(state);
  }

  Future<void> remove(RecentSearch search) async {
    state = state.where((RecentSearch s) => s != search).toList();
    await _repo.save(state);
  }

  Future<void> clear() async {
    state = const <RecentSearch>[];
    await _repo.clear();
  }
}

final recentSearchesProvider =
    NotifierProvider<RecentSearchesController, List<RecentSearch>>(
      RecentSearchesController.new,
    );

/// Home screen groupings (SPEC section 7). Pure: unit tested.
class HomeSections {
  HomeSections.from(
    List<Trip> trips,
    DateTime now, {
    required String areaId,
    this.forYou = const <Trip>[],
  }) : nearYou = _nearYou(trips, now, areaId),
       today =
           trips
               .where(
                 (Trip t) =>
                     t.departsOn(now) &&
                     t.availability(now) != TripAvailability.closed,
               )
               .toList()
             ..sort((Trip a, Trip b) => a.departureAt.compareTo(b.departureAt)),
       recent =
           (List<Trip>.of(trips)
                 ..sort((Trip a, Trip b) => b.createdAt.compareTo(a.createdAt)))
               .take(_rowMax)
               .toList(),
       popularDestinations = _popular(trips, now);

  static const int _rowMax = 10;

  final List<Trip> forYou;
  final List<Trip> nearYou;
  final List<Trip> today;
  final List<Trip> recent;
  final List<Place> popularDestinations;

  bool get isEmpty => recent.isEmpty;

  /// Accepting trips from the user's area first, then by distance from the
  /// area centre to the destination (approximate).
  static List<Trip> _nearYou(List<Trip> trips, DateTime now, String areaId) {
    int km(Trip t) =>
        AreaCentres.roundedKm(areaId, t.destination.point) ?? 1 << 20;
    return (trips
            .where(
              (Trip t) => t.availability(now) == TripAvailability.accepting,
            )
            .toList()
          ..sort((Trip a, Trip b) {
            final int sa = a.startArea.id == areaId ? 0 : 1;
            final int sb = b.startArea.id == areaId ? 0 : 1;
            if (sa != sb) return sa.compareTo(sb);
            return km(a).compareTo(km(b));
          }))
        .take(_rowMax)
        .toList();
  }

  /// Places with the most open trips.
  static List<Place> _popular(List<Trip> trips, DateTime now) {
    final Map<String, int> counts = <String, int>{};
    final Map<String, Place> byId = <String, Place>{};
    for (final Trip t in trips) {
      if (t.availability(now) == TripAvailability.closed) continue;
      counts.update(t.destination.id, (int c) => c + 1, ifAbsent: () => 1);
      byId[t.destination.id] = t.destination;
    }
    final List<String> ids = counts.keys.toList()
      ..sort((String a, String b) => counts[b]!.compareTo(counts[a]!));
    return <Place>[for (final String id in ids) byId[id]!];
  }
}
