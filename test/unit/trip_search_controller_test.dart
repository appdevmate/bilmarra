import 'package:bilmarra/core/config/clock_provider.dart';
import 'package:bilmarra/core/preferences/preferences_provider.dart';
import 'package:bilmarra/features/authentication/application/auth_providers.dart';
import 'package:bilmarra/features/profile/application/profile_providers.dart';
import 'package:bilmarra/features/profile/domain/qatar_area.dart';
import 'package:bilmarra/features/trips/application/trip_search_controller.dart';
import 'package:bilmarra/features/trips/application/trips_providers.dart';
import 'package:bilmarra/features/trips/data/recent_searches_repository.dart';

import '../helpers/sample_data.dart';
import '../helpers/sample_trip_repository.dart';

import 'package:bilmarra/features/trips/domain/place.dart';
import 'package:bilmarra/features/trips/domain/trip.dart';
import 'package:bilmarra/features/trips/domain/trip_enums.dart';
import 'package:bilmarra/features/trips/domain/trip_query.dart';
import 'package:bilmarra/shared/utils/localized_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fakes.dart';
import '../helpers/trip_builders.dart';

void main() {
  final DateTime now = DateTime(2026, 12, 14, 10);
  late SampleTripRepository repo;
  late ProviderContainer container;

  Future<ProviderContainer> make(
    List<Trip> trips, {
    List<Override> extra = const <Override>[],
    SampleTripRepository? custom,
  }) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    repo = custom ?? SampleTripRepository(clock: () => now, trips: trips);
    container = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(() => now),
        sharedPreferencesProvider.overrideWithValue(prefs),
        tripRepositoryProvider.overrideWithValue(repo),
        authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        profileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
        ...extra,
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  Future<TripSearchState> settle(TripQuery q) async {
    container.listen(tripSearchProvider(q), (_, _) {});
    for (
      int i = 0;
      i < 20 && container.read(tripSearchProvider(q)).loading;
      i++
    ) {
      await Future<void>.delayed(Duration.zero);
    }
    return container.read(tripSearchProvider(q));
  }

  List<Trip> many(int n, {int Function(int i)? fee}) => <Trip>[
    for (int i = 0; i < n; i++)
      buildTrip(
        now: now,
        id: 't$i',
        departsInHours: i,
        fee: fee?.call(i) ?? 10,
      ),
  ];

  test('tomorrow: trips that end today are not read (Phase 10)', () async {
    // 70 trips today would fill three pages before the first one tomorrow.
    await make(<Trip>[
      for (int i = 0; i < 70; i++)
        buildTrip(now: now, id: 'today$i', departsInHours: 1),
      buildTrip(now: now, id: 'tomorrow', departsInHours: 24),
    ]);
    final TripSearchState s = await settle(
      const TripQuery(day: DayFilter.tomorrow),
    );
    expect(s.trips.map((Trip t) => t.id), <String>['tomorrow']);
    expect(repo.searchCalls, 1);
  });

  test('first page, then load more, no duplicates, then the end', () async {
    await make(many(45));
    const TripQuery q = TripQuery();
    TripSearchState s = await settle(q);
    expect(s.trips, hasLength(20));
    expect(s.hasMore, isTrue);
    final TripSearchController c = container.read(
      tripSearchProvider(q).notifier,
    );
    await c.loadMore();
    await c.loadMore();
    s = container.read(tripSearchProvider(q));
    expect(s.trips, hasLength(45));
    expect(s.trips.map((Trip t) => t.id).toSet(), hasLength(45));
    expect(s.hasMore, isFalse);
  });

  test('device filters fetch again, at most 3 times per action', () async {
    // Only every 10th trip passes the fee filter.
    await make(many(200, fee: (int i) => i % 10 == 0 ? 50 : 5));
    const TripQuery q = TripQuery(feeMin: 40);
    final TripSearchState s = await settle(q);
    expect(repo.searchCalls, 3);
    expect(s.trips, hasLength(6));
    expect(s.trips.every((Trip t) => t.minServiceFeeQar == 50), isTrue);
    expect(s.hasMore, isTrue);
  });

  test('other sorts use a capped window of 100 and say so', () async {
    await make(many(150, fee: (int i) => 150 - i));
    const TripQuery q = TripQuery(sort: TripSort.lowestFee);
    final TripSearchState s = await settle(q);
    expect(s.trips, hasLength(100));
    expect(s.windowCapped, isTrue);
    expect(s.hasMore, isFalse);
    final List<int> fees = s.trips.map((Trip t) => t.minServiceFeeQar).toList();
    expect(fees, List<int>.of(fees)..sort());
  });

  test('search text finds trips to matching places only', () async {
    await make(<Trip>[
      buildTrip(now: now, id: 'v', place: SamplePlaces.villaggio),
      buildTrip(now: now, id: 'l', place: SamplePlaces.lulu),
    ]);
    final TripSearchState s = await settle(const TripQuery(text: 'فيلاجيو'));
    expect(s.trips.map((Trip t) => t.id), <String>['v']);
  });

  test(
    'places failed offline: refresh loads them again and recovers',
    () async {
      final _PlacesFailOnce flaky = _PlacesFailOnce(
        clock: () => now,
        trips: <Trip>[
          buildTrip(now: now, id: 'v', place: SamplePlaces.villaggio),
        ],
      );
      await make(const <Trip>[], custom: flaky);
      const TripQuery q = TripQuery(text: 'فيلاجيو');
      TripSearchState s = await settle(q);
      expect(s.error, isNotNull);
      await container.read(tripSearchProvider(q).notifier).refresh();
      s = container.read(tripSearchProvider(q));
      expect(s.error, isNull);
      expect(s.trips.map((Trip t) => t.id), <String>['v']);
    },
  );

  test('text that matches no place says so without a server call', () async {
    await make(many(5));
    final TripSearchState s = await settle(const TripQuery(text: 'zzzz'));
    expect(s.noPlaceMatch, isTrue);
    expect(s.trips, isEmpty);
    expect(repo.searchCalls, 0);
  });

  test(
    'category and area both apply (one on the server, one on device)',
    () async {
      await make(<Trip>[
        buildTrip(
          now: now,
          id: 'mall-doha',
          place: SamplePlaces.villaggio,
          area: 'doha',
        ),
        buildTrip(
          now: now,
          id: 'mall-khor',
          place: SamplePlaces.villaggio,
          area: 'al_khor',
        ),
        buildTrip(
          now: now,
          id: 'shop-doha',
          place: SamplePlaces.lulu,
          area: 'doha',
        ),
      ]);
      final TripSearchState s = await settle(
        const TripQuery(category: TripCategory.malls, areaId: 'doha'),
      );
      expect(s.trips.map((Trip t) => t.id), <String>['mall-doha']);
    },
  );

  test('an error shows the error state, refresh recovers', () async {
    await make(many(3));
    repo.failNext = StateError('offline');
    const TripQuery q = TripQuery();
    TripSearchState s = await settle(q);
    expect(s.error, isNotNull);
    await container.read(tripSearchProvider(q).notifier).refresh();
    s = container.read(tripSearchProvider(q));
    expect(s.error, isNull);
    expect(s.trips, hasLength(3));
  });

  test('a failed load-more keeps the list and offers a retry', () async {
    await make(many(30));
    const TripQuery q = TripQuery();
    await settle(q);
    repo.failNext = StateError('offline');
    final TripSearchController c = container.read(
      tripSearchProvider(q).notifier,
    );
    await c.loadMore();
    TripSearchState s = container.read(tripSearchProvider(q));
    expect(s.loadMoreFailed, isTrue);
    expect(s.trips, hasLength(20));
    await c.loadMore(retry: true);
    s = container.read(tripSearchProvider(q));
    expect(s.trips, hasLength(30));
  });

  test(
    'more than 30 matching places: first 30 searched, and it says so',
    () async {
      final List<Place> places = <Place>[
        for (int i = 0; i < 35; i++)
          Place(
            id: 'mall$i',
            name: LocalizedText(ar: 'مول $i', en: 'Mall $i'),
            category: TripCategory.malls,
            area: const LocalizedText(ar: 'الدوحة', en: 'Doha'),
          ),
      ];
      await make(
        <Trip>[
          for (int i = 0; i < 35; i++)
            buildTrip(now: now, id: 't$i', place: places[i], departsInHours: i),
        ],
        extra: <Override>[
          placesProvider.overrideWith((Ref ref) async => places),
        ],
      );
      final TripSearchState s = await settle(const TripQuery(text: 'mall'));
      expect(s.placesCapped, isTrue);
      final List<Trip> all = <Trip>[...s.trips];
      expect(all, hasLength(20));
      final TripSearchController c = container.read(
        tripSearchProvider(const TripQuery(text: 'mall')).notifier,
      );
      await c.loadMore();
      final TripSearchState s2 = container.read(
        tripSearchProvider(const TripQuery(text: 'mall')),
      );
      expect(s2.trips, hasLength(30));
      expect(s2.trips.map((Trip t) => t.id).toSet(), hasLength(30));
      expect(s2.hasMore, isFalse);
    },
  );

  test('infinite scroll does not repeat a failed page; retry does', () async {
    await make(many(45));
    const TripQuery q = TripQuery();
    await settle(q);
    final TripSearchController c = container.read(
      tripSearchProvider(q).notifier,
    );
    repo.failNext = StateError('offline');
    await c.loadMore();
    final int calls = repo.searchCalls;
    await c.loadMore();
    expect(repo.searchCalls, calls, reason: 'no request without retry');
    await c.loadMore(retry: true);
    expect(container.read(tripSearchProvider(q)).trips, hasLength(40));
  });

  test('pull-to-refresh keeps the list on screen while it loads', () async {
    await make(many(25));
    const TripQuery q = TripQuery();
    await settle(q);
    final TripSearchController c = container.read(
      tripSearchProvider(q).notifier,
    );
    final Future<void> running = c.refresh();
    final TripSearchState during = container.read(tripSearchProvider(q));
    expect(during.refreshing, isTrue);
    expect(during.loading, isFalse);
    expect(during.trips, hasLength(20));
    await running;
    expect(container.read(tripSearchProvider(q)).refreshing, isFalse);
  });

  test(
    'a failed refresh keeps the list and says so; no paging meanwhile',
    () async {
      await make(many(25));
      const TripQuery q = TripQuery();
      await settle(q);
      final TripSearchController c = container.read(
        tripSearchProvider(q).notifier,
      );
      repo.failNext = StateError('offline');
      final Future<void> running = c.refresh();
      final int calls = repo.searchCalls;
      await c.loadMore(); // ignored while refreshing
      expect(repo.searchCalls, calls);
      await running;
      final TripSearchState s = container.read(tripSearchProvider(q));
      expect(s.error, isNull);
      expect(s.refreshFailed, isTrue);
      expect(s.trips, hasLength(20));
      // Changing the home area keeps the kept list (re-sorted).
      await container
          .read(homeAreaProvider.notifier)
          .choose(QatarArea.alWakrah);
      final TripSearchState after = container.read(tripSearchProvider(q));
      expect(after.trips, hasLength(20));
      expect(after.refreshFailed, isTrue);
      await c.refresh();
      final TripSearchState ok = container.read(tripSearchProvider(q));
      expect(ok.refreshFailed, isFalse);
      expect(ok.hasMore, isTrue);
    },
  );

  group('recent searches (device only)', () {
    test('newest first, no duplicates, max 10, clear', () async {
      await make(const <Trip>[]);
      final RecentSearchesController c = container.read(
        recentSearchesProvider.notifier,
      );
      for (int i = 0; i < 12; i++) {
        await c.add(RecentSearch(text: 'place $i'));
      }
      await c.add(const RecentSearch(text: 'PLACE 5'));
      final List<RecentSearch> list = container.read(recentSearchesProvider);
      expect(list, hasLength(10));
      expect(list.first.text, 'PLACE 5');
      expect(
        list.where((RecentSearch r) => r.text.toLowerCase() == 'place 5'),
        hasLength(1),
      );
      await c.add(const RecentSearch(category: TripCategory.coffee));
      expect(
        container.read(recentSearchesProvider).first.category,
        TripCategory.coffee,
      );
      // Saved on the device and read back.
      expect(
        container.read(recentSearchesRepositoryProvider).load(),
        hasLength(10),
      );
      await c.clear();
      expect(container.read(recentSearchesProvider), isEmpty);
      expect(container.read(recentSearchesRepositoryProvider).load(), isEmpty);
    });

    test('blank searches are not saved', () async {
      await make(const <Trip>[]);
      await container
          .read(recentSearchesProvider.notifier)
          .add(const RecentSearch(text: '  '));
      expect(container.read(recentSearchesProvider), isEmpty);
    });
  });
}

/// Places that fail once, as with no connection. Test code.
class _PlacesFailOnce extends SampleTripRepository {
  _PlacesFailOnce({required super.clock, super.trips});

  bool failed = false;

  @override
  Future<List<Place>> fetchPlaces() {
    if (!failed) {
      failed = true;
      return Future<List<Place>>.error(StateError('places-offline'));
    }
    return super.fetchPlaces();
  }
}
