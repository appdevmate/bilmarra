import 'package:bilmarra/features/trips/application/trips_providers.dart';

import '../helpers/sample_data.dart';
import '../helpers/sample_trip_repository.dart';

import 'package:bilmarra/features/trips/domain/map_point.dart';
import 'package:bilmarra/features/trips/domain/place.dart';
import 'package:bilmarra/features/trips/domain/place_search.dart';
import 'package:bilmarra/features/trips/domain/recommendations.dart';
import 'package:bilmarra/features/trips/domain/traveler_summary.dart';
import 'package:bilmarra/features/trips/domain/trip.dart';
import 'package:bilmarra/features/trips/domain/trip_draft.dart';
import 'package:bilmarra/features/trips/domain/trip_enums.dart';
import 'package:bilmarra/features/trips/domain/trip_query.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/trip_builders.dart';

void main() {
  final DateTime now = DateTime(2026, 12, 14, 10);
  final List<Trip> trips = buildSampleTrips(now);

  group('sample data', () {
    test(
      'every trip is domestic, sample-marked and returns after it departs',
      () {
        for (final Trip t in trips) {
          expect(t.isInternational, isFalse);
          expect(t.isSample, isTrue);
          expect(t.expectedReturnAt.isAfter(t.departureAt), isTrue);
          expect(t.acceptedRequests, lessThanOrEqualTo(t.capacity.maxRequests));
          expect(t.destination.point, isNotNull);
        }
      },
    );
  });

  group('Trip availability (22-F)', () {
    test('accepting, full and closed', () {
      final Trip open = buildTrip(now: now);
      expect(open.availability(now), TripAvailability.accepting);
      expect(
        buildTrip(now: now, accepted: 3, maxRequests: 3).availability(now),
        TripAvailability.full,
      );
      expect(
        buildTrip(now: now, status: TripStatus.cancelled).availability(now),
        TripAvailability.closed,
      );
      expect(open.availability(open.expectedReturnAt), TripAvailability.closed);
    });

    test('a trip already on the way is still accepting', () {
      final Trip onTheWay = buildTrip(now: now, departsInHours: -1);
      expect(onTheWay.availability(now), TripAvailability.accepting);
    });
  });

  group('roundToHour (guest times, decision D4)', () {
    test('rounds to the nearest hour', () {
      expect(
        roundToHour(DateTime(2026, 12, 14, 17, 29)),
        DateTime(2026, 12, 14, 17),
      );
      expect(
        roundToHour(DateTime(2026, 12, 14, 17, 30)),
        DateTime(2026, 12, 14, 18),
      );
      expect(
        roundToHour(DateTime(2026, 12, 14, 23, 45)),
        DateTime(2026, 12, 15),
      );
    });
  });

  group('AreaCentres', () {
    test('rounded km from an area centre to a public place', () {
      final int? km = AreaCentres.roundedKm(
        'al_rayyan',
        SamplePlaces.villaggio.point,
      );
      expect(km, inInclusiveRange(1, 10));
      expect(
        AreaCentres.roundedKm('doha', SamplePlaces.hamadAirport.point),
        greaterThan(5),
      );
      expect(
        AreaCentres.roundedKm('nowhere', SamplePlaces.villaggio.point),
        isNull,
      );
      expect(AreaCentres.roundedKm('doha', null), isNull);
    });

    test('never shows 0 km', () {
      expect(AreaCentres.roundedKm('doha', AreaCentres.byId['doha']), 1);
    });
  });

  group('HomeSections', () {
    final HomeSections s = HomeSections.from(trips, now, areaId: 'al_rayyan');

    test('near you skips full trips and starts with the user area', () {
      expect(s.nearYou.any((Trip t) => t.id == 'sample_trip_6'), isFalse);
      expect(
        s.nearYou.every(
          (Trip t) => t.availability(now) == TripAvailability.accepting,
        ),
        isTrue,
      );
    });

    test('today has only open trips departing today, by departure', () {
      expect(s.today, isNotEmpty);
      expect(s.today.every((Trip t) => t.departsOn(now)), isTrue);
      for (int i = 1; i < s.today.length; i++) {
        expect(
          s.today[i - 1].departureAt.isAfter(s.today[i].departureAt),
          isFalse,
        );
      }
    });

    test('recent is newest first', () {
      for (int i = 1; i < s.recent.length; i++) {
        expect(
          s.recent[i - 1].createdAt.isBefore(s.recent[i].createdAt),
          isFalse,
        );
      }
    });

    test('popular destinations put the most visited place first', () {
      final List<Trip> list = <Trip>[
        buildTrip(now: now, id: 'a', place: SamplePlaces.lulu),
        buildTrip(now: now, id: 'b', place: SamplePlaces.villaggio),
        buildTrip(now: now, id: 'c', place: SamplePlaces.lulu),
        buildTrip(
          now: now,
          id: 'd',
          place: SamplePlaces.souqWaqif,
          status: TripStatus.cancelled,
        ),
      ];
      final HomeSections h = HomeSections.from(list, now, areaId: 'doha');
      expect(h.popularDestinations.first.id, SamplePlaces.lulu.id);
      expect(
        h.popularDestinations.map((Place p) => p.id),
        isNot(contains(SamplePlaces.souqWaqif.id)),
      );
    });

    test('near you puts trips from the user area first', () {
      final List<Trip> list = <Trip>[
        buildTrip(
          now: now,
          id: 'far',
          area: 'al_khor',
          place: SamplePlaces.villaggio,
        ),
        buildTrip(
          now: now,
          id: 'mine',
          area: 'al_wakrah',
          place: SamplePlaces.hamadAirport,
        ),
      ];
      final HomeSections h = HomeSections.from(list, now, areaId: 'al_wakrah');
      expect(h.nearYou.first.id, 'mine');
    });
  });

  group('PlaceSearch', () {
    final List<Place> places = SamplePlaces.all;

    test('partial words in English and Arabic, any case', () {
      expect(
        PlaceSearch.match(places, 'villa').map((Place p) => p.id),
        <String>['villaggio'],
      );
      expect(
        PlaceSearch.match(places, 'VILLAGGIO MALL').single.id,
        'villaggio',
      );
      expect(PlaceSearch.match(places, 'فيلاج').single.id, 'villaggio');
    });

    test('Arabic spelling variants and diacritics match', () {
      // "مطار حمد الدولي" typed with a plain alef and with tashkeel.
      expect(PlaceSearch.match(places, 'الدولى').single.id, 'hamad_airport');
      expect(PlaceSearch.match(places, 'مَطار').single.id, 'hamad_airport');
      expect(PlaceSearch.normalize('إأآ ة ى ٣'), 'ااا ه ي 3');
    });

    test('empty or unknown text matches nothing', () {
      expect(PlaceSearch.match(places, '   '), isEmpty);
      expect(PlaceSearch.match(places, 'zzz'), isEmpty);
    });
  });

  group('TripQuery', () {
    test('round-trips through URL parameters', () {
      const TripQuery q = TripQuery(
        text: 'Villaggio',
        category: TripCategory.malls,
        areaId: 'doha',
        day: DayFilter.today,
        timeOfDay: TimeOfDayFilter.evening,
        minRating: 4,
        verifiedOnly: true,
        feeMin: 5,
        feeMax: 30,
        acceptingOnly: true,
        sort: TripSort.lowestFee,
      );
      expect(TripQuery.fromParameters(q.toParameters()), q);
      expect(TripQuery.empty.toParameters(), isEmpty);
      expect(q.activeFilterCount, 8);
    });

    test('ignores bad URL values', () {
      final TripQuery q = TripQuery.fromParameters(<String, String>{
        'category': 'weapons',
        'area': 'dubai',
        'rating': '9',
        'feeMin': '-1',
        'feeMax': 'lots',
        'sort': 'random',
      });
      expect(q, TripQuery.empty);
    });

    test('matches device filters', () {
      final Trip t = buildTrip(
        now: now,
        fee: 15,
        rating: 4.5,
        level: 1,
        departsInHours: 8, // 18:00, evening
      );
      expect(const TripQuery().matches(t, now), isTrue);
      expect(const TripQuery(feeMax: 10).matches(t, now), isFalse);
      expect(const TripQuery(feeMin: 10, feeMax: 15).matches(t, now), isTrue);
      expect(const TripQuery(minRating: 5).matches(t, now), isFalse);
      expect(const TripQuery(minRating: 4).matches(t, now), isTrue);
      expect(
        const TripQuery(timeOfDay: TimeOfDayFilter.evening).matches(t, now),
        isTrue,
      );
      expect(
        const TripQuery(timeOfDay: TimeOfDayFilter.morning).matches(t, now),
        isFalse,
      );
      expect(const TripQuery(day: DayFilter.today).matches(t, now), isTrue);
      expect(const TripQuery(day: DayFilter.tomorrow).matches(t, now), isFalse);
      expect(
        const TripQuery(verifiedOnly: true)
            .matches(buildTrip(now: now, level: 0), now),
        isFalse,
      );
      expect(
        const TripQuery(acceptingOnly: true)
            .matches(buildTrip(now: now, accepted: 2, maxRequests: 2), now),
        isFalse,
      );
      expect(
        const TripQuery().matches(t, now, placeIds: <String>{'other'}),
        isFalse,
      );
    });

    test('a new traveler (no reviews) does not pass a rating filter', () {
      final Trip t = buildTrip(now: now, rating: 0, ratingCount: 0);
      expect(const TripQuery(minRating: 3).matches(t, now), isFalse);
    });

    test('sorts by fee, rating, newest and nearest', () {
      final List<Trip> list = <Trip>[
        buildTrip(
          now: now,
          id: 'a',
          fee: 20,
          rating: 3,
          createdHoursAgo: 1,
          place: SamplePlaces.hamadAirport,
        ),
        buildTrip(
          now: now,
          id: 'b',
          fee: 5,
          rating: 5,
          createdHoursAgo: 3,
          place: SamplePlaces.villaggio,
        ),
        buildTrip(
          now: now,
          id: 'c',
          fee: 10,
          rating: 4,
          createdHoursAgo: 2,
          place: SamplePlaces.mallOfQatar,
        ),
      ];
      List<String> ids(TripSort s, [String? area]) =>
          TripQuery(sort: s)
              .sorted(list, fromAreaId: area)
              .map((Trip t) => t.id)
              .toList();
      expect(ids(TripSort.lowestFee), <String>['b', 'c', 'a']);
      expect(ids(TripSort.highestRating), <String>['b', 'c', 'a']);
      expect(ids(TripSort.newest), <String>['a', 'c', 'b']);
      expect(ids(TripSort.nearest, 'al_rayyan').first, isNot('a'));
    });

    test('server filters: places alone, or category and area', () {
      final DateTime now = DateTime(2026, 12, 31, 22);
      TripServerFilter from(TripQuery q, [Set<String>? places]) =>
          TripServerFilter.from(q, places, now: now);
      const TripQuery q = TripQuery(
        category: TripCategory.malls,
        areaId: 'doha',
      );
      expect(from(q, <String>{'x'}).placeIds, <String>{'x'});
      expect(from(q, <String>{'x'}).category, isNull);
      expect(from(q).category, TripCategory.malls);
      expect(from(q).areaId, 'doha');
      expect(q.hasClientFilters, isFalse);
      expect(q.copyWith(text: 'mall').hasClientFilters, isTrue);
      expect(from(q).backAfter, isNull);
      expect(
        from(const TripQuery(day: DayFilter.tomorrow)).backAfter,
        DateTime(2027),
      );
      expect(from(const TripQuery(day: DayFilter.today)).backAfter, isNull);
    });
  });

  group('Recommendations (22-G)', () {
    test('scores saved places, followed travelers and the user area', () {
      final List<Trip> list = <Trip>[
        buildTrip(
          now: now,
          id: 'saved',
          place: SamplePlaces.lulu,
          departsInHours: 40,
        ),
        buildTrip(
          now: now,
          id: 'followed',
          travelerId: 'fav',
          departsInHours: 40,
        ),
        buildTrip(now: now, id: 'area', area: 'al_khor', departsInHours: 40),
        buildTrip(now: now, id: 'nothing', departsInHours: 40),
        buildTrip(
          now: now,
          id: 'full',
          place: SamplePlaces.lulu,
          accepted: 1,
          maxRequests: 1,
        ),
        buildTrip(
          now: now,
          id: 'mine',
          place: SamplePlaces.lulu,
          travelerId: 'me',
        ),
      ];
      final List<String> ids = Recommendations.forYou(
        list,
        now: now,
        savedPlaceIds: <String>{SamplePlaces.lulu.id},
        followedTravelerIds: <String>{'fav'},
        areaId: 'al_khor',
        currentUid: 'me',
      ).map((Trip t) => t.id).toList();
      expect(ids, containsAll(<String>['saved', 'followed', 'area']));
      expect(ids, isNot(contains('nothing')));
      expect(ids, isNot(contains('full')));
      expect(ids, isNot(contains('mine')));
    });

    test('returns at most 10', () {
      final List<Trip> many = <Trip>[
        for (int i = 0; i < 20; i++)
          buildTrip(now: now, id: 't$i', area: 'doha'),
      ];
      expect(
        Recommendations.forYou(many, now: now, areaId: 'doha'),
        hasLength(10),
      );
    });
  });

  group('SampleTripRepository (mock)', () {
    test('pages visible trips by expected return, with a cursor', () async {
      final SampleTripRepository repo = SampleTripRepository(
        clock: () => now,
        trips: <Trip>[
          for (int i = 0; i < 45; i++)
            buildTrip(now: now, id: 't$i', departsInHours: i),
          buildTrip(now: now, id: 'cancelled', status: TripStatus.cancelled),
        ],
      );
      final TripPage p1 = await repo.searchTrips(const TripServerFilter());
      expect(p1.trips, hasLength(20));
      final TripPage p2 = await repo.searchTrips(
        const TripServerFilter(),
        after: p1.next,
      );
      final TripPage p3 = await repo.searchTrips(
        const TripServerFilter(),
        after: p2.next,
      );
      expect(p3.trips, hasLength(5));
      expect(p3.next, isNull);
      final Set<String> ids = <String>{
        for (final TripPage p in <TripPage>[p1, p2, p3])
          ...p.trips.map((Trip t) => t.id),
      };
      expect(ids, hasLength(45));
      expect(ids, isNot(contains('cancelled')));
    });

    test(
      'SampleMyTripsRepository publish adds a trip visible in search',
      () async {
        final SampleTripRepository repo = SampleTripRepository(
          clock: () => now,
        );
        final SampleMyTripsRepository mine = SampleMyTripsRepository(
          repo,
          clock: () => now,
        );
        final String id = await mine.publish(
          TripDraft(
            destination: SamplePlaces.lulu,
            category: TripCategory.supermarkets,
            departureAt: now.add(const Duration(hours: 1)),
            expectedReturnAt: now.add(const Duration(hours: 3)),
            startArea: SampleAreas.lusail,
            minServiceFeeText: '20',
            maxWeightKgText: '8',
            notes: '  ',
          ),
        );
        final Trip trip = repo.byId(id)!;
        expect(trip.status, TripStatus.published);
        expect(trip.isSample, isTrue);
        expect(trip.minServiceFeeQar, 20);
        expect(trip.capacity.maxWeightKg, 8);
        expect(trip.notes, isNull);
        expect(await repo.fetchTrip(id), isNotNull);
      },
    );

    test('hidden trips are not found', () async {
      final SampleTripRepository repo = SampleTripRepository(
        clock: () => now,
        trips: <Trip>[buildTrip(now: now, id: 'x', status: TripStatus.draft)],
      );
      expect(await repo.fetchTrip('x'), isNull);
    });
  });

  group('TravelerSummary.initials', () {
    TravelerSummary named(String n) => TravelerSummary(
      id: 'x',
      displayName: n,
      rating: 0,
      ratingCount: 0,
      verificationLevel: 0,
    );

    test('works for English, Arabic, one word and empty', () {
      expect(named('Khalid Al-Kuwari').initials, 'KA');
      expect(named('مريم أحمد').initials, 'م');
      expect(named('Sara').initials, 'S');
      expect(named('  ').initials, '?');
    });
  });
}
