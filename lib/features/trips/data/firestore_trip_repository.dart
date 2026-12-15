import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../shared/utils/localized_text.dart';
import '../domain/map_point.dart';
import '../domain/place.dart';
import '../domain/traveler_summary.dart';
import '../domain/trip.dart';
import '../domain/trip_draft.dart';
import '../domain/trip_enums.dart';
import '../domain/trip_query.dart';
import 'chunk_merge.dart';
import 'sample_data.dart';
import 'sample_trip_repository.dart';
import 'trip_repository.dart';

/// Trips and places from Firestore (Phase 3). Until the owner approves a
/// real Firebase project this reads the local emulator, filled with SAMPLE
/// data by `npm --prefix functions run seed`.
///
/// Read-only: [publish] keeps the trip in memory on this device (MOCK until
/// Phase 4 adds the callable function). Queries match the rules: status
/// filter + limit <= 20 (firestore.rules, trips).
class FirestoreTripRepository implements TripRepository {
  FirestoreTripRepository(
    this._db, {
    required this._clock,
    String? Function()? currentUid,
  }) : _currentUid = currentUid ?? (() => null);

  final FirebaseFirestore _db;
  final DateTime Function() _clock;
  final String? Function() _currentUid;

  /// Trips published with the wizard on this device (MOCK, lost on restart).
  final List<Trip> _local = <Trip>[];
  int _nextLocalId = 1;

  static const List<String> _visibleStatuses = <String>['published', 'active'];

  CollectionReference<Map<String, dynamic>> get _trips =>
      _db.collection('trips');

  Query<Map<String, dynamic>> _visibleQuery() => _trips
      .where('status', whereIn: _visibleStatuses)
      .where(
        'expectedReturnAt',
        isGreaterThanOrEqualTo: Timestamp.fromDate(_clock()),
      );

  @override
  Future<TripPage> searchTrips(
    TripServerFilter filter, {
    TripCursor? after,
    int limit = TripRepository.pageSize,
  }) async {
    final int pageLimit = limit.clamp(1, TripRepository.pageSize);
    final List<String>? placeIds = filter.placeIds?.toList()?..sort();
    if (placeIds != null && placeIds.isEmpty) {
      return const TripPage(trips: <Trip>[]);
    }

    // More place ids than one query allows: one query per chunk of ids,
    // merged in order. The cursor keeps each chunk's own position.
    if (placeIds != null && placeIds.length > TripRepository.placeIdsPerQuery) {
      return _searchChunked(placeIds, filter, after, pageLimit);
    }

    Query<Map<String, dynamic>> q = _visibleQuery();
    if (placeIds != null) {
      q = q.where('destination.placeId', whereIn: placeIds);
    } else if (filter.category != null) {
      q = q.where('category', isEqualTo: filter.category!.name);
    } else if (filter.areaId != null) {
      q = q.where('startArea.id', isEqualTo: filter.areaId);
    }
    q = q.orderBy('expectedReturnAt').limit(pageLimit);
    final Object? token = after?.token;
    if (token is DocumentSnapshot<Map<String, dynamic>>) {
      q = q.startAfterDocument(token);
    }
    final QuerySnapshot<Map<String, dynamic>> snap = await _run(q);
    final List<Trip> trips = _parseAll(snap.docs);
    if (after == null) trips.insertAll(0, _localMatching(filter));
    return TripPage(
      trips: trips,
      next: snap.docs.length == pageLimit ? TripCursor(snap.docs.last) : null,
    );
  }

  Future<TripPage> _searchChunked(
    List<String> placeIds,
    TripServerFilter filter,
    TripCursor? after,
    int pageLimit,
  ) async {
    final Object? token = after?.token;
    final List<_ChunkCursor> cursors = token is List<_ChunkCursor>
        ? token
        : <_ChunkCursor>[
            for (
              int i = 0;
              i < placeIds.length && i < TripRepository.maxPlaceIds;
              i += TripRepository.placeIdsPerQuery
            )
              _ChunkCursor(
                placeIds.sublist(
                  i,
                  (i + TripRepository.placeIdsPerQuery).clamp(
                    0,
                    placeIds.length.clamp(0, TripRepository.maxPlaceIds),
                  ),
                ),
              ),
          ];
    final List<List<QueryDocumentSnapshot<Map<String, dynamic>>>> fetched =
        await Future.wait(
          <Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>>>[
            for (final _ChunkCursor c in cursors)
              if (c.done)
                Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>>.value(
                  const <QueryDocumentSnapshot<Map<String, dynamic>>>[],
                )
              else
                _run(_chunkQuery(c, pageLimit))
                    .then((QuerySnapshot<Map<String, dynamic>> s) => s.docs),
          ],
        );
    final ChunkMerge<QueryDocumentSnapshot<Map<String, dynamic>>> merged =
        mergeSortedChunks(fetched, pageLimit, _compareDocs);
    final List<_ChunkCursor> next = <_ChunkCursor>[
      for (int i = 0; i < cursors.length; i++)
        cursors[i].done
            ? cursors[i]
            : _ChunkCursor(
                cursors[i].ids,
                after: merged.takenPerChunk[i] > 0
                    ? fetched[i][merged.takenPerChunk[i] - 1]
                    : cursors[i].after,
                done: !chunkHasMore(
                  fetched: fetched[i].length,
                  taken: merged.takenPerChunk[i],
                  fetchLimit: pageLimit,
                ),
              ),
    ];
    final List<Trip> trips = _parseAll(merged.items);
    if (after == null) trips.insertAll(0, _localMatching(filter));
    return TripPage(
      trips: trips,
      next: next.every((_ChunkCursor c) => c.done)
          ? null
          : TripCursor(List<_ChunkCursor>.unmodifiable(next)),
    );
  }

  Query<Map<String, dynamic>> _chunkQuery(_ChunkCursor c, int pageLimit) {
    Query<Map<String, dynamic>> q = _visibleQuery()
        .where('destination.placeId', whereIn: c.ids)
        .orderBy('expectedReturnAt')
        .limit(pageLimit);
    final DocumentSnapshot<Map<String, dynamic>>? after = c.after;
    if (after != null) q = q.startAfterDocument(after);
    return q;
  }

  /// Firestore's order for `orderBy('expectedReturnAt')`: then document id.
  static int _compareDocs(
    QueryDocumentSnapshot<Map<String, dynamic>> a,
    QueryDocumentSnapshot<Map<String, dynamic>> b,
  ) {
    final Object? ta = a.data()['expectedReturnAt'];
    final Object? tb = b.data()['expectedReturnAt'];
    if (ta is Timestamp && tb is Timestamp) {
      final int byTime = ta.compareTo(tb);
      if (byTime != 0) return byTime;
    }
    return a.id.compareTo(b.id);
  }

  Future<QuerySnapshot<Map<String, dynamic>>> _run(
    Query<Map<String, dynamic>> q,
  ) => q.get();

  List<Trip> _localMatching(TripServerFilter f) => _local
      .where(
        (Trip t) =>
            t.expectedReturnAt.isAfter(_clock()) &&
            (f.placeIds == null || f.placeIds!.contains(t.destination.id)) &&
            (f.category == null || t.category == f.category) &&
            (f.areaId == null || t.startArea.id == f.areaId),
      )
      .toList();

  List<Trip> _parseAll(List<QueryDocumentSnapshot<Map<String, dynamic>>> docs) {
    final List<Trip> out = <Trip>[];
    for (final QueryDocumentSnapshot<Map<String, dynamic>> d in docs) {
      final Trip? t = tripFromFirestore(d.id, d.data(), _currentUid());
      // International trips stay hidden while the flag is off (SPEC 20).
      if (t != null && !t.isInternational) out.add(t);
    }
    return out;
  }

  @override
  Future<List<Trip>> newestTrips() async {
    // Ordered by createdAt, so the "not over yet" check runs here, on the
    // device (index: status + createdAt desc).
    final QuerySnapshot<Map<String, dynamic>> snap = await _trips
        .where('status', whereIn: _visibleStatuses)
        .orderBy('createdAt', descending: true)
        .limit(TripRepository.pageSize)
        .get();
    final DateTime now = _clock();
    return <Trip>[
      ..._local.where((Trip t) => t.expectedReturnAt.isAfter(now)),
      ..._parseAll(snap.docs)
          .where((Trip t) => t.expectedReturnAt.isAfter(now)),
    ];
  }

  @override
  Future<Trip?> fetchTrip(String id) async {
    for (final Trip t in _local) {
      if (t.id == id) return t;
    }
    try {
      final DocumentSnapshot<Map<String, dynamic>> d = await _trips
          .doc(id)
          .get();
      final Map<String, dynamic>? data = d.data();
      if (data == null) return null;
      final Trip? t = tripFromFirestore(d.id, data, _currentUid());
      return t == null || t.isInternational ? null : t;
    } on FirebaseException catch (e) {
      // Rules deny hidden trips: show "not found", not an error.
      if (e.code == 'permission-denied') return null;
      rethrow;
    }
  }

  @override
  Future<List<Trip>> tripsByTraveler(String travelerId) async {
    final QuerySnapshot<Map<String, dynamic>> snap = await _visibleQuery()
        .where('travelerId', isEqualTo: travelerId)
        .orderBy('expectedReturnAt')
        .limit(TripRepository.pageSize)
        .get();
    return _parseAll(snap.docs);
  }

  @override
  Future<List<Place>> fetchPlaces() async {
    final QuerySnapshot<Map<String, dynamic>> snap = await _db
        .collection('places')
        .limit(100)
        .get();
    final List<Place> places = <Place>[
      for (final QueryDocumentSnapshot<Map<String, dynamic>> d in snap.docs)
        ?placeFromFirestore(d.id, d.data()),
    ];
    // An empty emulator (not seeded yet) still lets the wizard work.
    return places.isEmpty ? SamplePlaces.all : places;
  }

  @override
  Future<List<Area>> fetchAreas() async => SampleAreas.all;

  @override
  Future<Trip> publish(TripDraft draft) async {
    final Trip trip = buildLocalTrip(
      draft,
      id: 'local_trip_${_nextLocalId++}',
      now: _clock(),
    );
    _local.insert(0, trip);
    return trip;
  }
}

/// One chunk's position in a chunked place search.
class _ChunkCursor {
  const _ChunkCursor(this.ids, {this.after, this.done = false});

  final List<String> ids;
  final DocumentSnapshot<Map<String, dynamic>>? after;
  final bool done;
}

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
  );
}
