import 'package:bilmarra/core/config/clock_provider.dart';
import 'package:bilmarra/core/preferences/preferences_provider.dart';
import 'package:bilmarra/features/authentication/application/auth_providers.dart';
import 'package:bilmarra/features/profile/application/profile_providers.dart';
import 'package:bilmarra/features/trips/application/trip_search_controller.dart';
import 'package:bilmarra/features/trips/application/trips_providers.dart';
import 'package:bilmarra/features/trips/data/recent_searches_repository.dart';
import 'package:bilmarra/features/trips/data/sample_data.dart';
import 'package:bilmarra/features/trips/data/sample_trip_repository.dart';
import 'package:bilmarra/features/trips/domain/trip.dart';
import 'package:bilmarra/features/trips/domain/trip_enums.dart';
import 'package:bilmarra/features/trips/domain/trip_query.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fakes.dart';
import '../helpers/trip_builders.dart';

void main() {
  final DateTime now = DateTime(2026, 12, 14, 10);
  late SampleTripRepository repo;
  late ProviderContainer container;

  Future<ProviderContainer> make(List<Trip> trips) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    repo = SampleTripRepository(clock: () => now, trips: trips);
    container = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(() => now),
        sharedPreferencesProvider.overrideWithValue(prefs),
        tripRepositoryProvider.overrideWithValue(repo),
        authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        profileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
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
    await c.loadMore();
    s = container.read(tripSearchProvider(q));
    expect(s.trips, hasLength(30));
  });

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
