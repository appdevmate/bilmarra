import 'package:bilmarra/features/trips/data/firestore_trip_repository.dart';
import 'package:bilmarra/features/trips/domain/place.dart';
import 'package:bilmarra/features/trips/domain/trip.dart';
import 'package:bilmarra/features/trips/domain/trip_enums.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

/// Same shape as the emulator seed (functions/src/sample/sample_data.ts).
Map<String, dynamic> tripDoc({Map<String, dynamic> overrides = const {}}) =>
    <String, dynamic>{
      'travelerId': 'sample_traveler_1',
      'travelerSummary': <String, dynamic>{
        'displayName': 'مريم أحمد',
        'photoPath': null,
        'ratingAvg': 4.9,
        'ratingCount': 38,
        'verificationLevel': 3,
      },
      'destination': <String, dynamic>{
        'placeId': 'villaggio',
        'name': <String, dynamic>{'ar': 'فيلاجيو مول', 'en': 'Villaggio Mall'},
        'category': 'malls',
        'areaId': 'al_rayyan',
        'areaName': <String, dynamic>{'ar': 'الريان', 'en': 'Al Rayyan'},
        'point': const GeoPoint(25.2603, 51.4436),
      },
      'category': 'malls',
      'startArea': <String, dynamic>{
        'id': 'doha',
        'name': <String, dynamic>{'ar': 'الدوحة', 'en': 'Doha'},
      },
      'departureAt': Timestamp.fromDate(DateTime.utc(2026, 12, 15, 12)),
      'expectedReturnAt': Timestamp.fromDate(DateTime.utc(2026, 12, 15, 15)),
      'deliveryMethods': <String>['meetPublic', 'unknownMethod'],
      'capacity': <String, dynamic>{
        'maxRequests': 3,
        'smallItemsOnly': true,
        'noFragile': false,
        'maxWeightKg': 10,
      },
      'minServiceFeeQar': 15,
      'acceptedRequests': 9,
      'status': 'published',
      'isInternational': false,
      'notes': 'Small bags only, please.',
      'createdAt': Timestamp.fromDate(DateTime.utc(2026, 12, 15, 8)),
      'isSample': true,
      ...overrides,
    };

void main() {
  test('maps a seeded trip document', () {
    final Trip t = tripFromFirestore('sample_trip_01', tripDoc(), null)!;
    expect(t.id, 'sample_trip_01');
    expect(t.traveler.displayName, 'مريم أحمد');
    expect(t.traveler.rating, 4.9);
    expect(t.traveler.verificationLevel, 3);
    expect(t.traveler.isCurrentUser, isFalse);
    expect(t.destination.id, 'villaggio');
    expect(t.destination.point!.lat, closeTo(25.26, 0.01));
    expect(t.category, TripCategory.malls);
    expect(t.startArea.id, 'doha');
    expect(t.deliveryMethods, <DeliveryMethod>{DeliveryMethod.meetPublic});
    expect(t.capacity.smallItemsOnly, isTrue);
    expect(t.capacity.maxWeightKg, 10);
    // Accepted requests can never exceed capacity on screen.
    expect(t.acceptedRequests, 3);
    expect(t.status, TripStatus.published);
    expect(t.isSample, isTrue);
  });

  test('marks the signed-in user own trip', () {
    expect(
      tripFromFirestore(
        'x',
        tripDoc(),
        'sample_traveler_1',
      )!.traveler.isCurrentUser,
      isTrue,
    );
  });

  test('a broken document is skipped, not a crash', () {
    expect(
      tripFromFirestore('x', tripDoc(overrides: {'status': 'weird'}), null),
      isNull,
    );
    expect(
      tripFromFirestore('x', tripDoc(overrides: {'departureAt': 'soon'}), null),
      isNull,
    );
    expect(
      tripFromFirestore('x', tripDoc(overrides: {'destination': null}), null),
      isNull,
    );
    expect(
      tripFromFirestore('x', tripDoc(overrides: {'travelerSummary': 7}), null),
      isNull,
    );
    expect(tripFromFirestore('x', <String, dynamic>{}, null), isNull);
  });

  test('maps a place and falls back to "Qatar" for a missing area name', () {
    final Place p = placeFromFirestore('villaggio', <String, dynamic>{
      'name': <String, dynamic>{'ar': 'فيلاجيو مول', 'en': 'Villaggio Mall'},
      'category': 'malls',
      'areaId': 'al_rayyan',
      'point': const GeoPoint(25.26, 51.44),
    })!;
    expect(p.area.en, 'Qatar');
    expect(p.areaId, 'al_rayyan');
    expect(
      placeFromFirestore('x', <String, dynamic>{'category': 'malls'}),
      isNull,
    );
    expect(
      placeFromFirestore('x', <String, dynamic>{
        'name': <String, dynamic>{'ar': 'a', 'en': 'b'},
        'category': 'weapons',
      }),
      isNull,
    );
  });
}
