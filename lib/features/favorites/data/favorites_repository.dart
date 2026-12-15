import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../domain/favorites.dart';

/// Reads the user's favorites and changes them through the `setFavorite`
/// callable (the app never writes `favorites`: firestore.rules).
abstract interface class FavoritesRepository {
  Stream<Favorites> watch(String uid);

  Future<void> setFavorite(FavoriteType type, String targetId, bool saved);
}

class FirebaseFavoritesRepository implements FavoritesRepository {
  FirebaseFavoritesRepository({
    required FirebaseFirestore firestore,
    required FirebaseFunctions functions,
  }) : _db = firestore,
       _fn = functions;

  final FirebaseFirestore _db;
  final FirebaseFunctions _fn;

  @override
  Stream<Favorites> watch(String uid) => _db
      .collection('favorites')
      .where('uid', isEqualTo: uid)
      .snapshots()
      .map((QuerySnapshot<Map<String, dynamic>> s) {
        final Set<String> travelers = <String>{};
        final Set<String> places = <String>{};
        for (final QueryDocumentSnapshot<Map<String, dynamic>> d in s.docs) {
          final Object? target = d.data()['targetId'];
          if (target is! String) continue;
          switch (d.data()['type']) {
            case 'traveler':
              travelers.add(target);
            case 'destination':
              places.add(target);
          }
        }
        return Favorites(travelerIds: travelers, placeIds: places);
      });

  @override
  Future<void> setFavorite(
    FavoriteType type,
    String targetId,
    bool saved,
  ) async {
    try {
      await _fn.httpsCallable('setFavorite').call<Object?>(<String, Object>{
        'type': type.name,
        'targetId': targetId,
        'saved': saved,
      });
    } on FirebaseFunctionsException catch (e) {
      throw FavoriteException(switch ((e.code, e.message)) {
        ('resource-exhausted', 'favorites-limit') =>
          FavoriteFailure.limitReached,
        ('resource-exhausted', _) => FavoriteFailure.tooManyRequests,
        ('not-found', _) => FavoriteFailure.notFound,
        ('unavailable', _) ||
        ('deadline-exceeded', _) => FavoriteFailure.network,
        _ => FavoriteFailure.unknown,
      });
    }
  }
}
