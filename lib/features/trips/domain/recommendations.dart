import 'trip.dart';
import 'trip_enums.dart';

/// Simple rule-based "For you" list (SPEC 22-G). Runs on the device only;
/// nothing about the user's choices is sent anywhere.
///
/// Score: saved destination +3, followed traveler +3, starts in the user's
/// area +2, a category the user searched recently +1, departs within 24 h
/// +1. Only trips still accepting requests, never the user's own.
abstract final class Recommendations {
  static const int maxResults = 10;

  static List<Trip> forYou(
    List<Trip> trips, {
    required DateTime now,
    Set<String> savedPlaceIds = const <String>{},
    Set<String> followedTravelerIds = const <String>{},
    String? areaId,
    Set<TripCategory> recentCategories = const <TripCategory>{},
    String? currentUid,
  }) {
    final List<({Trip trip, int score})> scored = <({Trip trip, int score})>[];
    for (final Trip t in trips) {
      if (t.availability(now) != TripAvailability.accepting) continue;
      if (t.traveler.isCurrentUser || t.traveler.id == currentUid) continue;
      int score = 0;
      if (savedPlaceIds.contains(t.destination.id)) score += 3;
      if (followedTravelerIds.contains(t.traveler.id)) score += 3;
      if (areaId != null && t.startArea.id == areaId) score += 2;
      if (recentCategories.contains(t.category)) score += 1;
      if (t.departureAt.difference(now) <= const Duration(hours: 24)) {
        score += 1;
      }
      // A trip that only departs soon is not a recommendation.
      if (score >= 2) scored.add((trip: t, score: score));
    }
    scored.sort((a, b) {
      final int c = b.score.compareTo(a.score);
      return c != 0 ? c : a.trip.departureAt.compareTo(b.trip.departureAt);
    });
    return <Trip>[for (final s in scored.take(maxResults)) s.trip];
  }
}
