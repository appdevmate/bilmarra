/// What a user follows or saved (SPEC 22-A, 22-B). Private to the user.
enum FavoriteType { traveler, destination }

class Favorites {
  const Favorites({
    this.travelerIds = const <String>{},
    this.placeIds = const <String>{},
  });

  static const Favorites none = Favorites();

  final Set<String> travelerIds;
  final Set<String> placeIds;

  bool contains(FavoriteType type, String id) => switch (type) {
    FavoriteType.traveler => travelerIds.contains(id),
    FavoriteType.destination => placeIds.contains(id),
  };
}

/// Why a favorite change failed (shown as a message).
enum FavoriteFailure {
  limitReached,
  tooManyRequests,
  notFound,
  network,
  unknown,
}

class FavoriteException implements Exception {
  const FavoriteException(this.failure);

  final FavoriteFailure failure;

  @override
  String toString() => 'FavoriteException($failure)';
}
