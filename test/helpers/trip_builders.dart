import 'sample_data.dart';

import 'package:bilmarra/features/trips/domain/place.dart';
import 'package:bilmarra/features/trips/domain/traveler_summary.dart';
import 'package:bilmarra/features/trips/domain/trip.dart';
import 'package:bilmarra/features/trips/domain/trip_enums.dart';
import 'package:bilmarra/shared/utils/localized_text.dart';

/// Builds one test trip. Test code (not shipped).
Trip buildTrip({
  required DateTime now,
  String id = 'trip',
  String travelerId = 'traveler',
  String travelerName = 'Test Traveler',
  Place? place,
  String area = 'doha',
  int departsInHours = 2,
  Duration? departsIn,
  int durationHours = 3,
  int maxRequests = 3,
  int accepted = 0,
  int fee = 10,
  double rating = 4.5,
  int ratingCount = 10,
  int level = 1,
  int createdHoursAgo = 1,
  TripStatus status = TripStatus.published,
  bool isSample = false,
  bool timesRounded = false,
}) {
  final Place p = place ?? SamplePlaces.villaggio;
  final DateTime departure = now.add(
    departsIn ?? Duration(hours: departsInHours),
  );
  return Trip(
    id: id,
    traveler: TravelerSummary(
      id: travelerId,
      displayName: travelerName,
      rating: rating,
      ratingCount: ratingCount,
      verificationLevel: level,
    ),
    destination: p,
    category: p.category,
    startArea: Area(
      id: area,
      name: LocalizedText(ar: area, en: area),
    ),
    departureAt: departure,
    expectedReturnAt: departure.add(Duration(hours: durationHours)),
    deliveryMethods: const <DeliveryMethod>{DeliveryMethod.meetPublic},
    capacity: TripCapacity(maxRequests: maxRequests),
    minServiceFeeQar: fee,
    acceptedRequests: accepted,
    status: status,
    createdAt: now.subtract(Duration(hours: createdHoursAgo)),
    isSample: isSample,
    timesRounded: timesRounded,
  );
}
