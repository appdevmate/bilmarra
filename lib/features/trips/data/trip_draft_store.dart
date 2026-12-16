import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/place.dart';
import '../domain/trip_draft.dart';
import '../domain/trip_enums.dart';

/// Keeps one unfinished "I'm Going" trip on this device only (owner
/// decision D4, Phase 4). Stored per user, cleared on sign-out and account
/// deletion, never logged and never sent to the server.
///
/// Places and areas are stored by id and looked up again when the draft is
/// restored, so a place that left the list is simply dropped.
class TripDraftStore {
  TripDraftStore(this._prefs);

  final SharedPreferences _prefs;

  static const String _prefix = 'trip_draft_';

  static String keyFor(String uid) => '$_prefix$uid';

  Future<void> save(String uid, TripDraft draft) =>
      _prefs.setString(keyFor(uid), jsonEncode(draftToJson(draft)));

  /// The saved draft, or null when there is none or it cannot be read.
  TripDraft? load(
    String uid, {
    required List<Place> places,
    required List<Area> areas,
  }) {
    final String? raw = _prefs.getString(keyFor(uid));
    if (raw == null) return null;
    try {
      final Object? json = jsonDecode(raw);
      if (json is! Map<String, Object?>) return null;
      return draftFromJson(json, places: places, areas: areas);
    } on FormatException {
      return null;
    }
  }

  bool has(String uid) => _prefs.containsKey(keyFor(uid));

  Future<void> clear(String uid) => _prefs.remove(keyFor(uid));
}

/// Pure mapping, unit tested.
Map<String, Object?> draftToJson(TripDraft d) => <String, Object?>{
  'placeId': d.destination?.id,
  'category': d.category?.name,
  'departureAt': d.departureAt?.millisecondsSinceEpoch,
  'expectedReturnAt': d.expectedReturnAt?.millisecondsSinceEpoch,
  'startAreaId': d.startArea?.id,
  'delivery': <String>[
    for (final DeliveryMethod m in d.deliveryMethods) m.name,
  ],
  'maxRequests': d.maxRequests,
  'smallItemsOnly': d.smallItemsOnly,
  'noFragile': d.noFragile,
  'maxWeightKgText': d.maxWeightKgText,
  'minServiceFeeText': d.minServiceFeeText,
  'notes': d.notes,
};

TripDraft draftFromJson(
  Map<String, Object?> j, {
  required List<Place> places,
  required List<Area> areas,
}) {
  T? find<T>(List<T> items, String Function(T) id, Object? value) {
    for (final T item in items) {
      if (id(item) == value) return item;
    }
    return null;
  }

  DateTime? time(Object? v) =>
      v is int ? DateTime.fromMillisecondsSinceEpoch(v) : null;
  String text(Object? v) => v is String ? v : '';
  final Object? delivery = j['delivery'];
  final Set<DeliveryMethod> methods = <DeliveryMethod>{
    if (delivery is List)
      for (final Object? m in delivery) ?DeliveryMethod.values.asNameMap()[m],
  };
  final Object? maxRequests = j['maxRequests'];
  return TripDraft(
    destination: find<Place>(places, (Place p) => p.id, j['placeId']),
    category: TripCategory.values.asNameMap()[j['category']],
    departureAt: time(j['departureAt']),
    expectedReturnAt: time(j['expectedReturnAt']),
    startArea: find<Area>(areas, (Area a) => a.id, j['startAreaId']),
    deliveryMethods: methods.isEmpty
        ? const <DeliveryMethod>{DeliveryMethod.meetPublic}
        : methods,
    maxRequests: maxRequests is int ? maxRequests : 3,
    smallItemsOnly: j['smallItemsOnly'] == true,
    noFragile: j['noFragile'] == true,
    maxWeightKgText: text(j['maxWeightKgText']),
    minServiceFeeText: text(j['minServiceFeeText']),
    notes: text(j['notes']),
  );
}
