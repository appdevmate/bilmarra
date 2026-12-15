import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_providers.dart';
import '../../profile/application/profile_providers.dart';
import '../data/favorites_repository.dart';
import '../domain/favorites.dart';

final favoritesRepositoryProvider = Provider<FavoritesRepository>(
  (ref) => FirebaseFavoritesRepository(
    firestore: ref.watch(firestoreProvider),
    functions: ref.watch(functionsProvider),
  ),
);

/// The signed-in user's favorites. Empty when signed out.
final favoritesProvider = StreamProvider<Favorites>((ref) {
  final String? uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream<Favorites>.value(Favorites.none);
  return ref.watch(favoritesRepositoryProvider).watch(uid);
});
