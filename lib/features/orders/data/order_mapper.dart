import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;

import '../../../shared/utils/localized_text.dart';
import '../../requests/domain/item_request.dart' show RequestRole;
import '../../trips/domain/trip_enums.dart';
import '../domain/order.dart';

// ---------- mapping (pure functions, unit tested) ----------

DateTime? _time(Object? v) => v is Timestamp
    ? v.toDate()
    : v is DateTime
    ? v
    : null;

int _int(Object? v, [int fallback = 0]) => v is num ? v.toInt() : fallback;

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

MeetingPoint? _meeting(Object? v) {
  if (v is! Map) return null;
  final RequestRole? by = _role(v['byRole']);
  if (by == null) return null;
  return MeetingPoint(
    version: _int(v['version']),
    byRole: by,
    agreed: v['agreed'] == true,
    placeId: _str(v['placeId']),
    placeName: _text(v['placeName']),
    areaName: _text(v['areaName']),
    address: _str(v['address']),
    note: _str(v['note']),
    meetAt: _time(v['meetAt']),
  );
}

OrderDispute? _dispute(Object? v) {
  if (v is! Map) return null;
  final Object? s = v['statements'];
  return OrderDispute(
    id: _str(v['id']) ?? '',
    openedBy: _role(v['byRole']),
    reason: DisputeReason.fromWire(v['reason']),
    fromStatus: OrderStatus.fromWire(v['fromStatus']),
    openedAt: _time(v['openedAt']),
    customerAnswered: s is Map && s['customer'] == true,
    travelerAnswered: s is Map && s['traveler'] == true,
  );
}

/// Order document -> [Order]. Null when a required field is missing or the
/// status is newer than this app.
Order? orderFromFirestore(String id, Map<String, dynamic> data) {
  final OrderStatus? status = OrderStatus.fromWire(data['status']);
  final String? tripId = _str(data['tripId']);
  final String? customerId = _str(data['customerId']);
  final String? travelerId = _str(data['travelerId']);
  if (status == null ||
      tripId == null ||
      customerId == null ||
      travelerId == null) {
    return null;
  }
  final Object? counts = data['disputeCounts'];
  return Order(
    id: id,
    tripId: tripId,
    customerId: customerId,
    travelerId: travelerId,
    deliveryMethod: DeliveryMethod.values.asNameMap()[data['deliveryMethod']],
    agreedFeeQar: _int(data['agreedFeeQar']),
    status: status,
    version: _int(data['version']),
    tripDepartureAt: _time(data['tripDepartureAt']),
    deadlineAt: _time(data['deadlineAt']),
    closeReason: _str(data['closeReason']),
    closedAt: _time(data['closedAt']),
    meetingPoint: _meeting(data['meetingPoint']),
    dispute: _dispute(data['dispute']),
    customerDisputes: counts is Map ? _int(counts['customer']) : 0,
    travelerDisputes: counts is Map ? _int(counts['traveler']) : 0,
  );
}

/// Event document -> [OrderEvent]. Null when broken.
OrderEvent? orderEventFromFirestore(Map<String, dynamic> data) {
  final OrderStatus? to = OrderStatus.fromWire(data['to']);
  return to == null ? null : OrderEvent(to: to, at: _time(data['at']));
}
