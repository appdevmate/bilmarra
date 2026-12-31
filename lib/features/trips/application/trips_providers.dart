import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/clock_provider.dart';
import '../../../core/firebase/firebase_providers.dart';
import '../../../core/preferences/preferences_provider.dart';
import '../../authentication/application/auth_providers.dart';
import '../../authentication/domain/auth_user.dart';
import '../../profile/application/profile_providers.dart';
import '../../profile/domain/qatar_area.dart';
import '../../profile/domain/user_profile.dart';
import '../data/firestore_trip_repository.dart';
import '../data/my_trips_repository.dart';
import '../data/recent_searches_repository.dart';
import '../data/report_repository.dart';
import '../data/trip_draft_store.dart';
import '../data/trip_repository.dart';
import '../data/trip_source.dart';
import '../domain/map_point.dart';
import '../domain/place.dart';
import '../domain/trip.dart';
import '../domain/trip_query.dart';

/// What the rules ask for exact trip times and notes (owner decision D4,
/// Phase 10): a confirmed phone, a profile and no suspension. While the
/// profile loads this says yes: most people have one.
final _mayReadExactTripsProvider = Provider<bool>((ref) {
  final bool hasPhone = ref.watch(
    authStateProvider.select(
      (AsyncValue<AuthUser?> a) => a.value?.hasPhone ?? false,
    ),
  );
  if (!hasPhone) return false;
  final bool noProfile = ref.watch(
    myProfileProvider.select(
      (AsyncValue<PublicProfile?> p) => p.hasValue && p.value == null,
    ),
  );
  final bool suspended = ref.watch(
    myPrivateProfileProvider.select(
      (AsyncValue<PrivateProfile?> p) => p.value?.suspensionReason != null,
    ),
  );
  return !noProfile && !suspended;
});

/// The server refused exact times, also with a new token. Lasts for this
/// session, or until the account changes.
class ExactTripsRefused extends Notifier<bool> {
  @override
  bool build() {
    ref.watch(currentUidProvider);
    ref.watch(_mayReadExactTripsProvider);
    return false;
  }

  void refused() => state = true;
}

final exactTripsRefusedProvider = NotifierProvider<ExactTripsRefused, bool>(
  ExactTripsRefused.new,
);

/// Signed in without a confirmed phone: the one case where the person can do
/// something about rounded times.
final phoneOpensExactTimesProvider = Provider<bool>(
  (ref) => ref.watch(
    authStateProvider.select(
      (AsyncValue<AuthUser?> a) => a.value != null && !a.value!.hasPhone,
    ),
  ),
);

/// Which trips collection discovery reads: `trips`, or `trips_public`, the
/// backend copy with rounded times and no notes. A change rebuilds the
/// repository and every list that uses it.
final tripsCollectionProvider = Provider<String>(
  (ref) =>
      ref.watch(_mayReadExactTripsProvider) &&
          !ref.watch(exactTripsRefusedProvider)
      ? TripSource.exact
      : TripSource.public,
);

/// Exact or rounded time labels: follows the data, not the sign-in.
final showsExactTimesProvider = Provider.autoDispose.family<bool, Trip>(
  (ref, Trip trip) =>
      !trip.timesRounded &&
      (trip.traveler.isCurrentUser ||
          ref.watch(tripsCollectionProvider) == TripSource.exact),
);

/// The one place that chooses the trips data source. Firestore (emulator
/// with SAMPLE data until a real project); tests override it with
/// SampleTripRepository.
final tripRepositoryProvider = Provider<TripRepository>(
  (ref) => FirestoreTripRepository(
    ref.watch(firestoreProvider),
    clock: ref.watch(clockProvider),
    currentUid: () => ref.read(currentUidProvider),
    collection: ref.watch(tripsCollectionProvider),
    refreshToken: () => ref.read(authRepositoryProvider).reloadUser(),
    onRefused: () {
      // More than one list can be refused at the same time.
      if (ref.mounted) ref.read(exactTripsRefusedProvider.notifier).refused();
    },
  ),
);

/// Publish, edit, cancel, mark as done and My trips (Phase 4). Tests
/// override it with SampleMyTripsRepository.
final myTripsRepositoryProvider = Provider<MyTripsRepository>(
  (ref) => FirebaseMyTripsRepository(
    ref.watch(firestoreProvider),
    ref.watch(functionsProvider),
  ),
);

/// The signed-in user's trips, newest departure first (any status).
final myTripsProvider = StreamProvider.autoDispose<List<Trip>>((ref) {
  final String? uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream<List<Trip>>.value(const <Trip>[]);
  return ref.watch(myTripsRepositoryProvider).watchMyTrips(uid);
});

/// One of the signed-in user's own trips (edit screen). Null: not found,
/// not theirs, or signed out.
final myTripProvider = FutureProvider.autoDispose.family<Trip?, String>((
  ref,
  String tripId,
) {
  final String? uid = ref.watch(currentUidProvider);
  if (uid == null) return Future<Trip?>.value();
  return ref.watch(myTripsRepositoryProvider).fetchMyTrip(uid, tripId);
});

/// The unfinished trip kept on this device (owner decision D4).
final tripDraftStoreProvider = Provider<TripDraftStore>(
  (ref) => TripDraftStore(ref.watch(sharedPreferencesProvider)),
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

/// Start areas for the "I'm Going" wizard: Qatar municipalities.
final areasProvider = FutureProvider<List<Area>>(
  (ref) => ref.watch(tripRepositoryProvider).fetchAreas(),
);

/// Home screen trips (not the Trips tab state). Three small queries, run
/// together: ending soonest, recently posted, and starting from the chosen
/// area. Each is at most 20 trips (ADR 0006). Loads again when the user
/// signs in or out, so "You" labels stay right.
final homeTripsProvider = FutureProvider<HomeTrips>((ref) async {
  ref.watch(currentUidProvider);
  final String areaId = ref.watch(homeAreaProvider);
  final TripRepository repo = ref.watch(tripRepositoryProvider);
  final List<Object> results = await Future.wait<Object>(<Future<Object>>[
    repo.searchTrips(const TripServerFilter()),
    repo.newestTrips(),
    repo.searchTrips(TripServerFilter(areaId: areaId)),
  ]);
  return HomeTrips(
    soonest: (results[0] as TripPage).trips,
    newest: results[1] as List<Trip>,
    fromArea: (results[2] as TripPage).trips,
  );
});

/// The three Home queries. [all] has each trip once.
class HomeTrips {
  const HomeTrips({
    required this.soonest,
    required this.newest,
    required this.fromArea,
  });

  final List<Trip> soonest;
  final List<Trip> newest;
  final List<Trip> fromArea;

  List<Trip> get all {
    final Set<String> seen = <String>{};
    return <Trip>[
      for (final Trip t in <Trip>[...soonest, ...fromArea, ...newest])
        if (seen.add(t.id)) t,
    ];
  }
}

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

  /// Forgets the chosen area (sign-out). Back to the default.
  Future<void> reset() async {
    await ref.read(sharedPreferencesProvider).remove(prefKey);
    ref.invalidateSelf();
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
  /// [trips]: every trip Home loaded. [newest]: the "recently posted"
  /// query, when it ran (else [trips] sorted by posting time).
  HomeSections.from(
    List<Trip> trips,
    DateTime now, {
    required String areaId,
    List<Trip>? newest,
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
           (List<Trip>.of(newest ?? trips)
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

  bool get isEmpty =>
      recent.isEmpty && nearYou.isEmpty && today.isEmpty && forYou.isEmpty;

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
