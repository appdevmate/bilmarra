import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

import '../domain/item_request.dart';
import '../domain/request_failure.dart';
import '../domain/request_form.dart';
import 'request_mapper.dart';

/// Which list on the Requests tab.
enum RequestBox {
  /// Requests the user sent as a customer.
  sent,

  /// Requests on the user's trips (as a traveler).
  received,
}

/// One page of older requests (cursor paging; rules allow 20 per query).
class RequestPage {
  const RequestPage(this.items, {required this.hasMore});

  final List<ItemRequest> items;
  final bool hasMore;
}

/// Item requests (Phase 5, ADR 0008): reads of the user's requests and the
/// callables that change them. The app never writes `trip_requests` or
/// offers (golden rule: status and agreed fee only through the backend).
abstract interface class RequestsRepository {
  /// Firestore rules allow at most 20 requests per list query.
  static const int pageSize = 20;

  /// The newest [pageSize] requests of [box], live.
  Stream<List<ItemRequest>> watchBox(String uid, RequestBox box);

  /// The next older page after [last].
  Future<RequestPage> fetchOlder(String uid, RequestBox box, ItemRequest last);

  /// Requests on one of the user's own trips (newest first, live).
  Stream<List<ItemRequest>> watchTripRequests(String uid, String tripId);

  /// One request, live. Null when missing or the user is not a party.
  Stream<ItemRequest?> watchRequest(String requestId);

  /// The offer history of a request, oldest first, live.
  Stream<List<RequestOffer>> watchOffers(String requestId);

  /// Uploads the photo (if any) to the user's slot, then sends the
  /// request. Returns the new request id. Throws [RequestFailure].
  Future<String> create(String uid, String tripId, RequestDraft draft);

  Future<void> makeOffer({
    required String requestId,
    required String replacesOfferId,
    required int feeQar,
    String? note,
  });

  Future<void> accept({
    required String requestId,
    required String offerId,
    required int feeQar,
  });

  Future<void> decline(String requestId, {DeclineReason? reason});

  Future<void> cancel(String requestId);

  /// The traveler opened the request (submitted -> reviewing).
  Future<void> markSeen(String requestId);
}

/// Storage slot for the photo of the request being written (plan section 4).
String requestUploadSlot(String uid) => 'request_uploads/$uid/pending.jpg';

class FirebaseRequestsRepository implements RequestsRepository {
  FirebaseRequestsRepository(this._db, this._fn, this._files);

  final FirebaseFirestore _db;
  final FirebaseFunctions _fn;
  final FirebaseStorage _files;

  CollectionReference<Map<String, dynamic>> get _requests =>
      _db.collection('trip_requests');

  Query<Map<String, dynamic>> _box(String uid, RequestBox box) => _requests
      .where(
        box == RequestBox.sent ? 'customerId' : 'travelerId',
        isEqualTo: uid,
      )
      .orderBy('updatedAt', descending: true)
      .orderBy(FieldPath.documentId, descending: true);

  static List<ItemRequest> _map(QuerySnapshot<Map<String, dynamic>> snap) =>
      <ItemRequest>[
        for (final QueryDocumentSnapshot<Map<String, dynamic>> d in snap.docs)
          ?requestFromFirestore(d.id, d.data()),
      ];

  Future<Object?> _call(String name, Map<String, Object?> data) async {
    try {
      final HttpsCallableResult<Object?> result = await _fn
          .httpsCallable(name)
          .call<Object?>(data);
      return result.data;
    } on FirebaseFunctionsException catch (e) {
      if (kDebugMode) debugPrint('Bilmarra backend error: $name ${e.code}');
      throw mapRequestCallableError(e.code, e.message);
    }
  }

  @override
  Stream<List<ItemRequest>> watchBox(String uid, RequestBox box) =>
      _box(uid, box).limit(RequestsRepository.pageSize).snapshots().map(_map);

  @override
  Future<RequestPage> fetchOlder(
    String uid,
    RequestBox box,
    ItemRequest last,
  ) async {
    final QuerySnapshot<Map<String, dynamic>> snap = await _box(uid, box)
        .startAfter(<Object>[Timestamp.fromDate(last.updatedAt), last.id])
        .limit(RequestsRepository.pageSize)
        .get();
    return RequestPage(
      _map(snap),
      hasMore: snap.docs.length == RequestsRepository.pageSize,
    );
  }

  @override
  Stream<List<ItemRequest>> watchTripRequests(String uid, String tripId) =>
      _requests
          .where('travelerId', isEqualTo: uid)
          .where('tripId', isEqualTo: tripId)
          .orderBy('updatedAt', descending: true)
          .limit(RequestsRepository.pageSize)
          .snapshots()
          .map(_map);

  @override
  Stream<ItemRequest?> watchRequest(String requestId) => _requests
      .doc(requestId)
      .snapshots()
      .map((DocumentSnapshot<Map<String, dynamic>> d) {
        final Map<String, dynamic>? data = d.data();
        return data == null ? null : requestFromFirestore(d.id, data);
      })
      .transform(
        StreamTransformer<ItemRequest?, ItemRequest?>.fromHandlers(
          handleError: (Object e, StackTrace st, EventSink<ItemRequest?> sink) {
            // A stranger is refused by the rules: "not available".
            if (e is FirebaseException && e.code == 'permission-denied') {
              sink.add(null);
            } else {
              sink.addError(e, st);
            }
          },
        ),
      );

  @override
  Stream<List<RequestOffer>> watchOffers(String requestId) => _requests
      .doc(requestId)
      .collection('offers')
      .orderBy('createdAt')
      .limit(RequestRules.maxOffers + 10)
      .snapshots()
      .map(
        (QuerySnapshot<Map<String, dynamic>> snap) => <RequestOffer>[
          for (final QueryDocumentSnapshot<Map<String, dynamic>> d in snap.docs)
            ?offerFromFirestore(d.id, d.data()),
        ],
      );

  @override
  Future<String> create(String uid, String tripId, RequestDraft draft) async {
    final Uint8List? photo = draft.photo;
    if (photo != null) {
      try {
        await _files
            .ref(requestUploadSlot(uid))
            .putData(photo, SettableMetadata(contentType: 'image/jpeg'));
      } on FirebaseException catch (e) {
        if (kDebugMode) debugPrint('Bilmarra upload error: ${e.code}');
        throw RequestFailure(
          e.code == 'unauthorized'
              ? RequestFailureCode.photoInvalid
              : RequestFailureCode.network,
        );
      }
    }
    final Object? data = await _call('createRequest', draft.toPayload(tripId));
    // Android and iOS return Map<Object?, Object?>: never cast the map.
    final Object? id = data is Map ? data['requestId'] : null;
    if (id is! String) throw const RequestFailure(RequestFailureCode.unknown);
    return id;
  }

  @override
  Future<void> makeOffer({
    required String requestId,
    required String replacesOfferId,
    required int feeQar,
    String? note,
  }) async {
    final String? cleanNote = note == null || note.trim().isEmpty
        ? null
        : note.trim();
    await _call('makeOffer', <String, Object?>{
      'requestId': requestId,
      'replacesOfferId': replacesOfferId,
      'feeQar': feeQar,
      'note': cleanNote,
    });
  }

  @override
  Future<void> accept({
    required String requestId,
    required String offerId,
    required int feeQar,
  }) async {
    await _call('acceptOffer', <String, Object?>{
      'requestId': requestId,
      'offerId': offerId,
      'feeQar': feeQar,
    });
  }

  @override
  Future<void> decline(String requestId, {DeclineReason? reason}) async {
    await _call('declineRequest', <String, Object?>{
      'requestId': requestId,
      'reason': reason?.wire,
    });
  }

  @override
  Future<void> cancel(String requestId) async {
    await _call('cancelRequest', <String, Object?>{'requestId': requestId});
  }

  @override
  Future<void> markSeen(String requestId) async {
    await _call('markRequestSeen', <String, Object?>{'requestId': requestId});
  }
}
