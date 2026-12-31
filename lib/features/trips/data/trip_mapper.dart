import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../shared/utils/localized_text.dart';
import '../domain/map_point.dart';
import '../domain/place.dart';
import '../domain/traveler_summary.dart';
import '../domain/trip.dart';
import '../domain/trip_enums.dart';

// ---------- mapping (pure functions, unit tested) ----------

LocalizedText? _text(Object? v) {
  if (v is! Map) return null;
  final Object? ar = v['ar'];
  final Object? en = v['en'];
  if (ar is! String || en is! String) return null;
  return LocalizedText(ar: ar, en: en);
}

MapPoint? _point(Object? v) => v is GeoPoint
    ? MapPoint(v.latitude, v.longitude)
    : v is Map && v['lat'] is num && v['lng'] is num
    ? MapPoint((v['lat'] as num).toDouble(), (v['lng'] as num).toDouble())
    : null;

DateTime? _time(Object? v) => v is Timestamp
    ? v.toDate()
    : v is DateTime
    ? v
    : null;

int _int(Object? v, [int fallback = 0]) => v is num ? v.toInt() : fallback;

const LocalizedText _qatar = LocalizedText(ar: 'قطر', en: 'Qatar');

/// Place document -> [Place]. Null when a required field is missing.
Place? placeFromFirestore(String id, Map<String, dynamic> data) {
  final LocalizedText? name = _text(data['name']);
  final TripCategory? category = TripCategory.values
      .asNameMap()[data['category']];
  if (name == null || category == null) return null;
  return Place(
    id: id,
    name: name,
    category: category,
    area: _text(data['areaName']) ?? _qatar,
    areaId: data['areaId'] as String?,
    point: _point(data['point']),
    isSample: data['isSample'] == true,
  );
}

/// Trip document -> [Trip]. Null when a required field is missing or bad,
/// so one broken document never breaks a whole list.
Trip? tripFromFirestore(
  String id,
  Map<String, dynamic> data,
  String? currentUid,
) {
  final Object? dest = data['destination'];
  final Object? start = data['startArea'];
  final Object? summary = data['travelerSummary'];
  final Object? capacity = data['capacity'];
  final String? travelerId = data['travelerId'] as String?;
  final DateTime? departureAt = _time(data['departureAt']);
  final DateTime? returnAt = _time(data['expectedReturnAt']);
  final TripStatus? status = TripStatus.values.asNameMap()[data['status']];
  if (dest is! Map ||
      start is! Map ||
      summary is! Map ||
      capacity is! Map ||
      travelerId == null ||
      departureAt == null ||
      returnAt == null ||
      status == null) {
    return null;
  }
  final LocalizedText? destName = _text(dest['name']);
  final TripCategory? category = TripCategory.values
      .asNameMap()[data['category'] ?? dest['category']];
  final LocalizedText? startName = _text(start['name']);
  final Object? startId = start['id'];
  final Object? placeId = dest['placeId'];
  final Object? displayName = summary['displayName'];
  if (destName == null ||
      category == null ||
      startName == null ||
      startId is! String ||
      placeId is! String ||
      displayName is! String) {
    return null;
  }
  final int maxRequests = _int(capacity['maxRequests'], 1);
  return Trip(
    id: id,
    traveler: TravelerSummary(
      id: travelerId,
      displayName: displayName,
      rating: (summary['ratingAvg'] as num?)?.toDouble() ?? 0,
      ratingCount: _int(summary['ratingCount']),
      verificationLevel: _int(summary['verificationLevel']),
      photoPath: summary['photoPath'] as String?,
      isTrusted: summary['isTrustedTraveler'] == true,
      isCurrentUser: currentUid != null && currentUid == travelerId,
    ),
    destination: Place(
      id: placeId,
      name: destName,
      category: category,
      area: _text(dest['areaName']) ?? _qatar,
      areaId: dest['areaId'] as String?,
      point: _point(dest['point']),
    ),
    category: category,
    startArea: Area(id: startId, name: startName),
    departureAt: departureAt,
    expectedReturnAt: returnAt,
    deliveryMethods: <DeliveryMethod>{
      for (final Object? m in (data['deliveryMethods'] as List?) ?? <Object?>[])
        ?DeliveryMethod.values.asNameMap()[m],
    },
    capacity: TripCapacity(
      maxRequests: maxRequests,
      smallItemsOnly: capacity['smallItemsOnly'] == true,
      noFragile: capacity['noFragile'] == true,
      maxWeightKg: (capacity['maxWeightKg'] as num?)?.toInt(),
    ),
    minServiceFeeQar: _int(data['minServiceFeeQar']),
    acceptedRequests: _int(data['acceptedRequests']).clamp(0, maxRequests),
    status: status,
    createdAt: _time(data['createdAt']) ?? departureAt,
    notes: data['notes'] as String?,
    isInternational: data['isInternational'] == true,
    isSample: data['isSample'] == true,
    timesRounded: data['timesRounded'] == true,
  );
}
