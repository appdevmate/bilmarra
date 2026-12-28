import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../shared/utils/localized_text.dart';
import '../../orders/domain/order_status.dart';
import '../../trips/domain/trip_enums.dart';
import '../domain/item_request.dart';

// ---------- mapping (pure functions, unit tested) ----------

DateTime? _time(Object? v) => v is Timestamp
    ? v.toDate()
    : v is DateTime
    ? v
    : null;

int _int(Object? v, [int fallback = 0]) => v is num ? v.toInt() : fallback;

double _double(Object? v) => v is num ? v.toDouble() : 0;

String? _str(Object? v) => v is String && v.isNotEmpty ? v : null;

LocalizedText? _text(Object? v) {
  if (v is! Map) return null;
  final Object? ar = v['ar'];
  final Object? en = v['en'];
  return ar is String && en is String ? LocalizedText(ar: ar, en: en) : null;
}

RequestRole? _role(Object? v) => switch (v) {
  'customer' => RequestRole.customer,
  'traveler' => RequestRole.traveler,
  _ => null,
};

PersonSummary personFromMap(Object? v) {
  if (v is! Map) return const PersonSummary();
  return PersonSummary(
    displayName: _str(v['displayName']),
    photoPath: _str(v['photoPath']),
    verificationLevel: _int(v['verificationLevel']),
    isTrusted: v['isTrustedTraveler'] == true,
    ratingAvg: _double(v['ratingAvg']),
    ratingCount: _int(v['ratingCount']),
    customerRatingAvg: _double(v['customerRatingAvg']),
    customerRatingCount: _int(v['customerRatingCount']),
    deleted: v['deleted'] == true,
  );
}

/// Request document -> [ItemRequest]. Null when a required field is
/// missing, so one broken document never breaks a list.
ItemRequest? requestFromFirestore(String id, Map<String, dynamic> data) {
  final RequestStatus? status = RequestStatus.fromWire(data['status']);
  final DeliveryMethod? delivery = DeliveryMethod.values
      .asNameMap()[data['deliveryMethod']];
  final String? tripId = _str(data['tripId']);
  final String? customerId = _str(data['customerId']);
  final String? travelerId = _str(data['travelerId']);
  final DateTime? updatedAt =
      _time(data['updatedAt']) ?? _time(data['createdAt']);
  if (status == null ||
      delivery == null ||
      tripId == null ||
      customerId == null ||
      travelerId == null) {
    return null;
  }
  final Map<Object?, Object?> item = data['item'] is Map
      ? data['item'] as Map<Object?, Object?>
      : const <Object?, Object?>{};
  final Map<Object?, Object?> trip = data['tripSummary'] is Map
      ? data['tripSummary'] as Map<Object?, Object?>
      : const <Object?, Object?>{};
  final Object? agreed = data['agreedFeeQar'];
  return ItemRequest(
    id: id,
    tripId: tripId,
    customerId: customerId,
    travelerId: travelerId,
    item: RequestItem(
      name: _str(item['name']),
      description: _str(item['description']),
      quantity: _int(item['quantity'], 1),
      brand: _str(item['brand']),
      url: _str(item['url']),
      imagePath: _str(item['imagePath']),
      altAllowed: item['altAllowed'] == true,
    ),
    estimatedPriceQar: _int(data['estimatedPriceQar']),
    maxBudgetQar: _int(data['maxBudgetQar']),
    deliveryMethod: delivery,
    instructions: _str(data['instructions']),
    status: status,
    closeReason: _str(data['closeReason']),
    declineReason: DeclineReason.fromWire(data['declineReason']),
    openOfferId: _str(data['openOfferId']),
    openOfferBy: _role(data['openOfferBy']),
    currentFeeQar: _int(data['currentFeeQar']),
    openOfferExpiresAt: _time(data['openOfferExpiresAt']),
    agreedFeeQar: agreed is num ? agreed.toInt() : null,
    offerCount: _int(data['offerCount'], 1),
    trip: RequestTripSummary(
      placeId: _str(trip['placeId']),
      placeName: _text(trip['placeName']),
      category: TripCategory.values.asNameMap()[trip['category']],
      departureAt: _time(trip['departureAt']),
      expectedReturnAt: _time(trip['expectedReturnAt']),
      traveler: personFromMap(trip['traveler']),
    ),
    customer: personFromMap(data['customerSummary']),
    createdAt: _time(data['createdAt']),
    // Server time is missing for a moment after a local write.
    updatedAt: updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0),
    agreedAt: _time(data['agreedAt']),
    orderStatus: OrderStatus.fromWire(data['orderStatus']),
    isSample: data['isSample'] == true,
  );
}

/// Offer document -> [RequestOffer]. Null when broken.
RequestOffer? offerFromFirestore(String id, Map<String, dynamic> data) {
  final RequestRole? by = _role(data['byRole']);
  final OfferStatus? status = OfferStatus.values.asNameMap()[data['status']];
  final Object? fee = data['feeQar'];
  if (by == null || status == null || fee is! num) return null;
  return RequestOffer(
    id: id,
    byRole: by,
    feeQar: fee.toInt(),
    note: _str(data['note']),
    status: status,
    expiresAt: _time(data['expiresAt']),
    createdAt: _time(data['createdAt']),
  );
}
