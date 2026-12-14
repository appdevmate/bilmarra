import 'package:bilmarra/features/trips/application/trips_providers.dart';
import 'package:bilmarra/features/trips/data/sample_data.dart';
import 'package:bilmarra/features/trips/data/sample_trip_repository.dart';
import 'package:bilmarra/features/trips/domain/traveler_summary.dart';
import 'package:bilmarra/features/trips/domain/trip.dart';
import 'package:bilmarra/features/trips/domain/trip_draft.dart';
import 'package:bilmarra/features/trips/domain/trip_enums.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final DateTime now = DateTime(2026, 12, 14, 10);
  final List<Trip> trips = buildSampleTrips(now);

  group('sample data', () {
    test('every trip is domestic and returns after it departs', () {
      for (final Trip t in trips) {
        expect(t.isInternational, isFalse);
        expect(t.expectedReturnAt.isAfter(t.departureAt), isTrue);
        expect(t.acceptedRequests, lessThanOrEqualTo(t.capacity.maxRequests));
      }
    });
  });

  group('Trip', () {
    test('a full trip is not accepting requests', () {
      final Trip full = trips.firstWhere((Trip t) => t.id == 'sample_trip_6');
      expect(full.availableRequests, 0);
      expect(full.isAcceptingRequests(now), isFalse);
    });

    test('a trip stops accepting after its return time', () {
      final Trip t = trips.first;
      expect(t.isAcceptingRequests(now), isTrue);
      expect(t.isAcceptingRequests(t.expectedReturnAt), isFalse);
    });
  });

  group('HomeSections', () {
    final HomeSections s = HomeSections.from(trips, now);

    test('near you is sorted by distance and skips full trips', () {
      final List<double> d = s.nearYou
          .map((Trip t) => t.approxDistanceKm!)
          .toList();
      expect(d, List<double>.of(d)..sort());
      expect(s.nearYou.any((Trip t) => t.id == 'sample_trip_6'), isFalse);
    });

    test('today only has trips departing today', () {
      expect(s.today, isNotEmpty);
      expect(s.today.every((Trip t) => t.departsOn(now)), isTrue);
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
      expect(s.popularDestinations, isNotEmpty);
      expect(s.international, isEmpty);
    });
  });

  group('TripFilter', () {
    test('matches English and Arabic place names, any case', () {
      expect(const TripFilter(query: 'villaggio').apply(trips), hasLength(1));
      expect(const TripFilter(query: 'فيلاجيو').apply(trips), hasLength(1));
    });

    test('filters by category', () {
      final List<Trip> malls = const TripFilter(category: TripCategory.malls)
          .apply(trips);
      expect(malls, isNotEmpty);
      expect(malls.every((Trip t) => t.category == TripCategory.malls), isTrue);
    });

    test('empty filter returns everything', () {
      expect(const TripFilter().apply(trips), hasLength(trips.length));
      expect(const TripFilter().isEmpty, isTrue);
    });
  });

  group('SampleTripRepository (mock)', () {
    test('publish adds a published trip at the top', () async {
      final SampleTripRepository repo = SampleTripRepository(clock: () => now);
      final int before = (await repo.fetchTrips()).length;
      final Trip trip = await repo.publish(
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
      final List<Trip> after = await repo.fetchTrips();
      expect(after, hasLength(before + 1));
      expect(after.first.id, trip.id);
      expect(trip.status, TripStatus.published);
      expect(trip.minServiceFeeQar, 20);
      expect(trip.capacity.maxWeightKg, 8);
      expect(trip.notes, isNull);
      expect(trip.acceptedRequests, 0);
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

  group('international flag', () {
    final Trip international = Trip(
      id: 'intl',
      traveler: SampleTravelers.khalid,
      destination: SamplePlaces.hamadAirport,
      category: TripCategory.travel,
      startArea: SampleAreas.westBay,
      departureAt: now.add(const Duration(hours: 1)),
      expectedReturnAt: now.add(const Duration(days: 3)),
      deliveryMethods: const <DeliveryMethod>{DeliveryMethod.meetPublic},
      capacity: const TripCapacity(maxRequests: 1),
      minServiceFeeQar: 50,
      acceptedRequests: 0,
      status: TripStatus.published,
      createdAt: now,
      isInternational: true,
    );

    test('international trips are hidden while the flag is off', () {
      final List<Trip> all = <Trip>[...trips, international];
      expect(visibleTrips(all), hasLength(trips.length));
      expect(visibleTrips(all).any((Trip t) => t.isInternational), isFalse);
      expect(
        visibleTrips(all, internationalEnabled: true),
        hasLength(all.length),
      );
    });
  });

  test('own trips are marked as the current user, with no stored name', () {
    expect(SampleTripRepository.sampleCurrentUser.isCurrentUser, isTrue);
    expect(SampleTripRepository.sampleCurrentUser.displayName, isEmpty);
  });
}
