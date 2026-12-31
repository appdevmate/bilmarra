import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/place.dart';
import '../domain/start_areas.dart';
import '../domain/trip.dart';
import '../domain/trip_query.dart';
import 'chunk_merge.dart';
import 'trip_mapper.dart';
import 'trip_repository.dart';
import 'trip_source.dart';

/// Trips and places from Firestore (Phase 3). Until the owner approves a
/// real Firebase project this reads the local emulator, filled with SAMPLE
/// data by `npm --prefix functions run seed`.
///
/// Read-only. People with a confirmed phone read `trips`; everyone else reads
/// `trips_public`, the backend copy with times rounded to the hour and no
/// notes (owner decision D4, Phase 10). [collection] picks one (see
/// tripsCollectionProvider).
/// Queries match the rules: status filter + limit <= 20. Every combination of
/// filters needs an index (functions/test/indexes.test.ts).
/// Publishing and the user's own trips: [MyTripsRepository].
class FirestoreTripRepository implements TripRepository {
  FirestoreTripRepository(
    this._db, {
    required this._clock,
    String? Function()? currentUid,
    String collection = TripSource.exact,
    Future<void> Function()? refreshToken,
    void Function()? onRefused,
  }) : _currentUid = currentUid ?? (() => null),
       _source = TripSource(
         collection,
         refreshToken: refreshToken,
         onRefused: onRefused,
       );

  final FirebaseFirestore _db;
  final DateTime Function() _clock;
  final String? Function() _currentUid;

  /// `trips` or `trips_public`.
  final TripSource _source;

  static const List<String> _visibleStatuses = <String>['published', 'active'];

  CollectionReference<Map<String, dynamic>> get _trips =>
      _db.collection(_source.collection);

  Query<Map<String, dynamic>> _visibleQuery([DateTime? backAfter]) => _trips
      .where('status', whereIn: _visibleStatuses)
      .where(
        'expectedReturnAt',
        isGreaterThanOrEqualTo: Timestamp.fromDate(backAfter ?? _clock()),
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

    final QuerySnapshot<Map<String, dynamic>> snap = await _source.readList(
      () => _pageQuery(filter, placeIds, after, pageLimit).get(),
    );
    return TripPage(
      trips: _parseAll(snap.docs),
      next: snap.docs.length == pageLimit ? TripCursor(snap.docs.last) : null,
    );
  }

  Query<Map<String, dynamic>> _pageQuery(
    TripServerFilter filter,
    List<String>? placeIds,
    TripCursor? after,
    int pageLimit,
  ) {
    Query<Map<String, dynamic>> q = _visibleQuery(filter.backAfter);
    if (placeIds != null) {
      q = q.where('destination.placeId', whereIn: placeIds);
    } else {
      if (filter.category != null) {
        q = q.where('category', isEqualTo: filter.category!.name);
      }
      if (filter.areaId != null) {
        q = q.where('startArea.id', isEqualTo: filter.areaId);
      }
    }
    q = q.orderBy('expectedReturnAt').limit(pageLimit);
    final Object? token = after?.token;
    if (token is DocumentSnapshot<Map<String, dynamic>>) {
      q = q.startAfterDocument(token);
    }
    return q;
  }

  Future<TripPage> _searchChunked(
    List<String> placeIds,
    TripServerFilter filter,
    TripCursor? after,
    int pageLimit,
  ) async {
    final Object? token = after?.token;
    final List<ChunkCursor<_Doc>> cursors = token is List<ChunkCursor<_Doc>>
        ? token
        : firstChunkCursors<_Doc>(
            placeIds,
            chunkSize: TripRepository.placeIdsPerQuery,
            maxIds: TripRepository.maxPlaceIds,
          );
    final ChunkedPage<_Doc> page = await fetchChunkedPage<_Doc>(
      cursors,
      pageLimit,
      (List<String> ids, _Doc? last, int limit) async {
        final QuerySnapshot<Map<String, dynamic>> snap = await _source.readList(
          () {
            Query<Map<String, dynamic>> q = _visibleQuery(filter.backAfter)
                .where('destination.placeId', whereIn: ids)
                .orderBy('expectedReturnAt')
                .limit(limit);
            if (last != null) q = q.startAfterDocument(last);
            return q.get();
          },
        );
        return snap.docs;
      },
      _compareDocs,
    );
    final List<ChunkCursor<_Doc>>? next = page.next;
    return TripPage(
      trips: _parseAll(page.items),
      next: next == null ? null : TripCursor(next),
    );
  }

  /// Firestore's order for `orderBy('expectedReturnAt')`: then document id.
  static int _compareDocs(_Doc a, _Doc b) {
    final Object? ta = a.data()['expectedReturnAt'];
    final Object? tb = b.data()['expectedReturnAt'];
    if (ta is Timestamp && tb is Timestamp) {
      final int byTime = ta.compareTo(tb);
      if (byTime != 0) return byTime;
    }
    return a.id.compareTo(b.id);
  }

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
    final QuerySnapshot<Map<String, dynamic>> snap = await _source.readList(
      () => _trips
          .where('status', whereIn: _visibleStatuses)
          .orderBy('createdAt', descending: true)
          .limit(TripRepository.pageSize)
          .get(),
    );
    final DateTime now = _clock();
    return _parseAll(snap.docs)
        .where((Trip t) => t.expectedReturnAt.isAfter(now))
        .toList();
  }

  @override
  Future<Trip?> fetchTrip(String id) async {
    final String first = _source.collection;
    final Trip? trip = await _fetchFrom(first, id);
    if (trip != null || _currentUid() == null) return trip;
    // The public copy has open trips only: a closed trip of their own is
    // still in `trips` for its traveler, also without a phone or suspended.
    // And when `trips` said no, an open trip is still in the public copy.
    return _fetchFrom(
      first == TripSource.public ? TripSource.exact : TripSource.public,
      id,
    );
  }

  Future<Trip?> _fetchFrom(String from, String id) async {
    try {
      final DocumentSnapshot<Map<String, dynamic>> d = await _source.read(
        () => _db.collection(from).doc(id).get(),
      );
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
    final QuerySnapshot<Map<String, dynamic>> snap = await _source.readList(
      () => _visibleQuery()
          .where('travelerId', isEqualTo: travelerId)
          .orderBy('expectedReturnAt')
          .limit(TripRepository.pageSize)
          .get(),
    );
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
    // No connection: Firestore answers from the phone's cache. An empty
    // cache is not "no places", it is an error the user can retry.
    if (places.isEmpty && snap.metadata.isFromCache) {
      throw StateError('places-offline');
    }
    // No sample fallback: the backend accepts only listed places (D2), so
    // an empty catalog shows the empty state (run the seed on the emulator).
    return places;
  }

  /// Qatar municipalities, the ids the backend accepts (Phase 4).
  @override
  Future<List<Area>> fetchAreas() async => StartAreas.all;
}

typedef _Doc = QueryDocumentSnapshot<Map<String, dynamic>>;
