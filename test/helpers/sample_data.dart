// MOCK DATA (test only, BLM-T-0054). Realistic sample data for widget tests and the in-memory
// "I'm Going" publish (until Phase 4). The emulator seed has the same places
// (functions/src/sample/sample_data.ts).
// These are not real people, trips or reviews. Replaced by Firestore data
// (through the emulator first) in Phases 2 to 4.

import 'package:bilmarra/shared/utils/localized_text.dart';
import 'package:bilmarra/features/trips/domain/map_point.dart';
import 'package:bilmarra/features/trips/domain/place.dart';
import 'package:bilmarra/features/trips/domain/traveler_summary.dart';
import 'package:bilmarra/features/trips/domain/trip.dart';
import 'package:bilmarra/features/trips/domain/trip_enums.dart';

abstract final class SampleAreas {
  static const Area westBay = Area(
    id: 'west_bay',
    name: LocalizedText(ar: 'الخليج الغربي', en: 'West Bay'),
  );
  static const Area thePearl = Area(
    id: 'the_pearl',
    name: LocalizedText(ar: 'اللؤلؤة', en: 'The Pearl'),
  );
  static const Area alSadd = Area(
    id: 'al_sadd',
    name: LocalizedText(ar: 'السد', en: 'Al Sadd'),
  );
  static const Area lusail = Area(
    id: 'lusail',
    name: LocalizedText(ar: 'لوسيل', en: 'Lusail'),
  );
  static const Area alWakrah = Area(
    id: 'al_wakrah',
    name: LocalizedText(ar: 'الوكرة', en: 'Al Wakrah'),
  );
  static const Area msheireb = Area(
    id: 'msheireb',
    name: LocalizedText(ar: 'مشيرب', en: 'Msheireb'),
  );
  static const Area alRayyan = Area(
    id: 'al_rayyan',
    name: LocalizedText(ar: 'الريان', en: 'Al Rayyan'),
  );
  static const Area oldAirport = Area(
    id: 'old_airport',
    name: LocalizedText(ar: 'المطار القديم', en: 'Old Airport'),
  );

  static const List<Area> all = <Area>[
    westBay,
    thePearl,
    alSadd,
    lusail,
    alWakrah,
    msheireb,
    alRayyan,
    oldAirport,
  ];
}

abstract final class SamplePlaces {
  static const Place dohaFestivalCity = Place(
    id: 'doha_festival_city',
    name: LocalizedText(ar: 'دوحة فستيفال سيتي', en: 'Doha Festival City'),
    category: TripCategory.malls,
    area: LocalizedText(ar: 'أم صلال', en: 'Umm Salal'),
    areaId: 'umm_salal',
    point: MapPoint(25.382, 51.439),
  );
  static const Place villaggio = Place(
    id: 'villaggio',
    name: LocalizedText(ar: 'فيلاجيو مول', en: 'Villaggio Mall'),
    category: TripCategory.malls,
    area: LocalizedText(ar: 'الوعب', en: 'Al Waab'),
    areaId: 'al_rayyan',
    point: MapPoint(25.2603, 51.4436),
  );
  static const Place placeVendome = Place(
    id: 'place_vendome',
    name: LocalizedText(ar: 'بلاس فاندوم', en: 'Place Vendome'),
    category: TripCategory.malls,
    area: LocalizedText(ar: 'لوسيل', en: 'Lusail'),
    areaId: 'al_daayen',
    point: MapPoint(25.4053, 51.5091),
  );
  static const Place cityCenter = Place(
    id: 'city_center_doha',
    name: LocalizedText(ar: 'سيتي سنتر الدوحة', en: 'City Center Doha'),
    category: TripCategory.malls,
    area: LocalizedText(ar: 'الخليج الغربي', en: 'West Bay'),
    areaId: 'doha',
    point: MapPoint(25.3257, 51.5297),
  );
  static const Place mallOfQatar = Place(
    id: 'mall_of_qatar',
    name: LocalizedText(ar: 'مول قطر', en: 'Mall of Qatar'),
    category: TripCategory.malls,
    area: LocalizedText(ar: 'الريان', en: 'Al Rayyan'),
    areaId: 'al_rayyan',
    point: MapPoint(25.326, 51.347),
  );
  static const Place starbucks = Place(
    id: 'starbucks_west_bay',
    name: LocalizedText(ar: 'ستاربكس', en: 'Starbucks'),
    category: TripCategory.coffee,
    area: LocalizedText(ar: 'الخليج الغربي', en: 'West Bay'),
    areaId: 'doha',
    point: MapPoint(25.322, 51.53),
  );
  static const Place carrefour = Place(
    id: 'carrefour_city_center',
    name: LocalizedText(ar: 'كارفور', en: 'Carrefour'),
    category: TripCategory.supermarkets,
    area: LocalizedText(ar: 'الخليج الغربي', en: 'West Bay'),
    areaId: 'doha',
    point: MapPoint(25.3262, 51.529),
  );
  static const Place lulu = Place(
    id: 'lulu_d_ring',
    name: LocalizedText(ar: 'لولو هايبر ماركت', en: 'Lulu Hypermarket'),
    category: TripCategory.supermarkets,
    area: LocalizedText(ar: 'الدائري الرابع', en: 'D Ring Road'),
    areaId: 'doha',
    point: MapPoint(25.262, 51.553),
  );
  static const Place hamadAirport = Place(
    id: 'hamad_airport',
    name: LocalizedText(
      ar: 'مطار حمد الدولي',
      en: 'Hamad International Airport',
    ),
    category: TripCategory.travel,
    area: LocalizedText(ar: 'المطار', en: 'Airport'),
    areaId: 'doha',
    point: MapPoint(25.2731, 51.6081),
  );
  static const Place souqWaqif = Place(
    id: 'souq_waqif',
    name: LocalizedText(ar: 'سوق واقف', en: 'Souq Waqif'),
    category: TripCategory.other,
    area: LocalizedText(ar: 'مشيرب', en: 'Msheireb'),
    areaId: 'doha',
    point: MapPoint(25.2867, 51.5333),
  );

  static const List<Place> all = <Place>[
    dohaFestivalCity,
    villaggio,
    placeVendome,
    cityCenter,
    mallOfQatar,
    starbucks,
    carrefour,
    lulu,
    hamadAirport,
    souqWaqif,
  ];
}

abstract final class SampleTravelers {
  static const TravelerSummary mariam = TravelerSummary(
    id: 'sample_traveler_1',
    displayName: 'مريم أحمد',
    rating: 4.9,
    ratingCount: 38,
    verificationLevel: 3,
  );
  static const TravelerSummary khalid = TravelerSummary(
    id: 'sample_traveler_2',
    displayName: 'Khalid Al-Kuwari',
    rating: 4.7,
    ratingCount: 21,
    verificationLevel: 2,
  );
  static const TravelerSummary sara = TravelerSummary(
    id: 'sample_traveler_3',
    displayName: 'سارة منصور',
    rating: 4.8,
    ratingCount: 12,
    verificationLevel: 1,
  );
  static const TravelerSummary omar = TravelerSummary(
    id: 'sample_traveler_4',
    displayName: 'عمر السليطي',
    rating: 0,
    ratingCount: 0,
    verificationLevel: 1,
  );
}

/// Builds sample trips relative to [now], so "today" sections stay filled.
List<Trip> buildSampleTrips(DateTime now) {
  DateTime at(int hoursFromNow, [int minutes = 0]) =>
      now.add(Duration(hours: hoursFromNow, minutes: minutes));

  return <Trip>[
    Trip(
      id: 'sample_trip_1',
      traveler: SampleTravelers.mariam,
      destination: SamplePlaces.villaggio,
      category: TripCategory.malls,
      startArea: SampleAreas.alRayyan,
      departureAt: at(2),
      expectedReturnAt: at(5),
      deliveryMethods: const <DeliveryMethod>{DeliveryMethod.meetPublic},
      capacity: const TripCapacity(maxRequests: 3, noFragile: true),
      minServiceFeeQar: 10,
      acceptedRequests: 1,
      status: TripStatus.published,
      isSample: true,
      createdAt: at(-3),
    ),
    Trip(
      id: 'sample_trip_2',
      traveler: SampleTravelers.khalid,
      destination: SamplePlaces.starbucks,
      category: TripCategory.coffee,
      startArea: SampleAreas.westBay,
      departureAt: at(0, 45),
      expectedReturnAt: at(1, 30),
      deliveryMethods: const <DeliveryMethod>{
        DeliveryMethod.meetPublic,
        DeliveryMethod.deliverToCustomer,
      },
      capacity: const TripCapacity(maxRequests: 2, smallItemsOnly: true),
      minServiceFeeQar: 5,
      acceptedRequests: 0,
      status: TripStatus.published,
      isSample: true,
      createdAt: at(-1),
    ),
    Trip(
      id: 'sample_trip_3',
      traveler: SampleTravelers.sara,
      destination: SamplePlaces.lulu,
      category: TripCategory.supermarkets,
      startArea: SampleAreas.oldAirport,
      departureAt: at(26),
      expectedReturnAt: at(28),
      deliveryMethods: const <DeliveryMethod>{DeliveryMethod.arrangePickup},
      capacity: const TripCapacity(maxRequests: 5, maxWeightKg: 10),
      minServiceFeeQar: 15,
      acceptedRequests: 2,
      status: TripStatus.published,
      isSample: true,
      createdAt: at(-6),
    ),
    Trip(
      id: 'sample_trip_4',
      traveler: SampleTravelers.omar,
      destination: SamplePlaces.mallOfQatar,
      category: TripCategory.malls,
      startArea: SampleAreas.alRayyan,
      departureAt: at(4),
      expectedReturnAt: at(8),
      deliveryMethods: const <DeliveryMethod>{DeliveryMethod.meetPublic},
      capacity: const TripCapacity(maxRequests: 4),
      minServiceFeeQar: 20,
      acceptedRequests: 0,
      status: TripStatus.published,
      isSample: true,
      createdAt: at(0, -20),
    ),
    Trip(
      id: 'sample_trip_5',
      traveler: SampleTravelers.mariam,
      destination: SamplePlaces.cityCenter,
      category: TripCategory.malls,
      startArea: SampleAreas.westBay,
      departureAt: at(30),
      expectedReturnAt: at(33),
      deliveryMethods: const <DeliveryMethod>{
        DeliveryMethod.meetPublic,
        DeliveryMethod.arrangePickup,
      },
      capacity: const TripCapacity(maxRequests: 3),
      minServiceFeeQar: 12,
      acceptedRequests: 0,
      status: TripStatus.published,
      isSample: true,
      createdAt: at(-10),
    ),
    Trip(
      id: 'sample_trip_6',
      traveler: SampleTravelers.khalid,
      destination: SamplePlaces.souqWaqif,
      category: TripCategory.other,
      startArea: SampleAreas.msheireb,
      departureAt: at(3),
      expectedReturnAt: at(6),
      deliveryMethods: const <DeliveryMethod>{DeliveryMethod.meetPublic},
      capacity: const TripCapacity(maxRequests: 2, noFragile: true),
      minServiceFeeQar: 10,
      acceptedRequests: 2,
      status: TripStatus.published,
      isSample: true,
      createdAt: at(-2),
    ),
  ];
}
