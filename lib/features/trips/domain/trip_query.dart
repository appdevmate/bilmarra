import 'map_point.dart';
import 'trip.dart';
import 'trip_enums.dart';

/// Sort orders on the results screen (Phase 3 plan, section 4).
///
/// Only [endingSoonest] pages from the server. The others sort a capped
/// window of loaded trips on the device (ADR 0006).
enum TripSort { endingSoonest, newest, lowestFee, highestRating, nearest }

/// Day filter.
enum DayFilter { any, today, tomorrow }

/// Part of the day the trip departs.
enum TimeOfDayFilter {
  any,
  morning, // 05:00-11:59
  afternoon, // 12:00-16:59
  evening, // 17:00-20:59
  night; // 21:00-04:59

  bool contains(DateTime t) => switch (this) {
    TimeOfDayFilter.any => true,
    TimeOfDayFilter.morning => t.hour >= 5 && t.hour < 12,
    TimeOfDayFilter.afternoon => t.hour >= 12 && t.hour < 17,
    TimeOfDayFilter.evening => t.hour >= 17 && t.hour < 21,
    TimeOfDayFilter.night => t.hour >= 21 || t.hour < 5,
  };
}

/// Everything the user chose on the search and filter screens. Immutable
/// with value equality, so a Riverpod family can be keyed on it. Converts
/// to and from the Trips tab URL (`/trips?q=...&category=...`).
class TripQuery {
  const TripQuery({
    this.text = '',
    this.category,
    this.areaId,
    this.day = DayFilter.any,
    this.timeOfDay = TimeOfDayFilter.any,
    this.minRating,
    this.verifiedOnly = false,
    this.feeMin,
    this.feeMax,
    this.acceptingOnly = false,
    this.sort = TripSort.endingSoonest,
  });

  /// Destination search text (place names, Arabic or English).
  final String text;
  final TripCategory? category;

  /// Start area (municipality id).
  final String? areaId;
  final DayFilter day;
  final TimeOfDayFilter timeOfDay;

  /// Minimum traveler rating (1-5). Null: any.
  final int? minRating;
  final bool verifiedOnly;

  /// Range of the traveler's minimum fee, whole QAR (information only).
  final int? feeMin;
  final int? feeMax;
  final bool acceptingOnly;
  final TripSort sort;

  static const TripQuery empty = TripQuery();

  /// Filters other than the search text and sort.
  int get activeFilterCount =>
      (category != null ? 1 : 0) +
      (areaId != null ? 1 : 0) +
      (day != DayFilter.any ? 1 : 0) +
      (timeOfDay != TimeOfDayFilter.any ? 1 : 0) +
      (minRating != null ? 1 : 0) +
      (verifiedOnly ? 1 : 0) +
      (feeMin != null || feeMax != null ? 1 : 0) +
      (acceptingOnly ? 1 : 0);

  bool get isEmpty => text.trim().isEmpty && activeFilterCount == 0;

  /// True when filters run on the device (they can empty a server page).
  bool get hasClientFilters =>
      day != DayFilter.any ||
      timeOfDay != TimeOfDayFilter.any ||
      minRating != null ||
      verifiedOnly ||
      feeMin != null ||
      feeMax != null ||
      acceptingOnly ||
      // The server filters by places, or by category and area (ADR 0006).
      (text.trim().isNotEmpty && (category != null || areaId != null));

  /// Device-side check for one trip. [placeIds] are the ids that matched
  /// [text] (null when there is no text).
  bool matches(Trip trip, DateTime now, {Set<String>? placeIds}) {
    if (placeIds != null && !placeIds.contains(trip.destination.id)) {
      return false;
    }
    if (category != null && trip.category != category) return false;
    if (areaId != null && trip.startArea.id != areaId) return false;
    if (!_dayMatches(trip.departureAt, now)) return false;
    if (!timeOfDay.contains(trip.departureAt)) return false;
    if (minRating != null &&
        (trip.traveler.ratingCount == 0 || trip.traveler.rating < minRating!)) {
      return false;
    }
    if (verifiedOnly && trip.traveler.verificationLevel < 1) return false;
    if (feeMin != null && trip.minServiceFeeQar < feeMin!) return false;
    if (feeMax != null && trip.minServiceFeeQar > feeMax!) return false;
    if (acceptingOnly && trip.availability(now) != TripAvailability.accepting) {
      return false;
    }
    return true;
  }

  bool _dayMatches(DateTime departure, DateTime now) {
    switch (day) {
      case DayFilter.any:
        return true;
      case DayFilter.today:
        // Includes trips already on the way today.
        return _sameDay(departure, now);
      case DayFilter.tomorrow:
        return _sameDay(departure, now.add(const Duration(days: 1)));
    }
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Sorts [trips] for this query. [fromAreaId] is the viewer's area
  /// (for "nearest").
  List<Trip> sorted(List<Trip> trips, {String? fromAreaId}) {
    final List<Trip> out = List<Trip>.of(trips);
    int byDeparture(Trip a, Trip b) => a.departureAt.compareTo(b.departureAt);
    switch (sort) {
      case TripSort.endingSoonest:
        out.sort(
          (Trip a, Trip b) => a.expectedReturnAt.compareTo(b.expectedReturnAt),
        );
      case TripSort.newest:
        out.sort((Trip a, Trip b) => b.createdAt.compareTo(a.createdAt));
      case TripSort.lowestFee:
        out.sort((Trip a, Trip b) {
          final int c = a.minServiceFeeQar.compareTo(b.minServiceFeeQar);
          return c != 0 ? c : byDeparture(a, b);
        });
      case TripSort.highestRating:
        out.sort((Trip a, Trip b) {
          final int c = b.traveler.rating.compareTo(a.traveler.rating);
          return c != 0 ? c : byDeparture(a, b);
        });
      case TripSort.nearest:
        int km(Trip t) =>
            AreaCentres.roundedKm(fromAreaId, t.destination.point) ?? 1 << 20;
        out.sort((Trip a, Trip b) {
          final int c = km(a).compareTo(km(b));
          return c != 0 ? c : byDeparture(a, b);
        });
    }
    return out;
  }

  TripQuery copyWith({
    String? text,
    TripCategory? Function()? category,
    String? Function()? areaId,
    DayFilter? day,
    TimeOfDayFilter? timeOfDay,
    int? Function()? minRating,
    bool? verifiedOnly,
    int? Function()? feeMin,
    int? Function()? feeMax,
    bool? acceptingOnly,
    TripSort? sort,
  }) => TripQuery(
    text: text ?? this.text,
    category: category != null ? category() : this.category,
    areaId: areaId != null ? areaId() : this.areaId,
    day: day ?? this.day,
    timeOfDay: timeOfDay ?? this.timeOfDay,
    minRating: minRating != null ? minRating() : this.minRating,
    verifiedOnly: verifiedOnly ?? this.verifiedOnly,
    feeMin: feeMin != null ? feeMin() : this.feeMin,
    feeMax: feeMax != null ? feeMax() : this.feeMax,
    acceptingOnly: acceptingOnly ?? this.acceptingOnly,
    sort: sort ?? this.sort,
  );

  /// Keeps the text and sort, clears every filter.
  TripQuery withoutFilters() => TripQuery(text: text, sort: sort);

  /// URL query parameters for the Trips tab.
  Map<String, String> toParameters() => <String, String>{
    if (text.trim().isNotEmpty) 'q': text.trim(),
    'category': ?category?.name,
    'area': ?areaId,
    if (day != DayFilter.any) 'day': day.name,
    if (timeOfDay != TimeOfDayFilter.any) 'time': timeOfDay.name,
    if (minRating != null) 'rating': '$minRating',
    if (verifiedOnly) 'verified': '1',
    if (feeMin != null) 'feeMin': '$feeMin',
    if (feeMax != null) 'feeMax': '$feeMax',
    if (acceptingOnly) 'open': '1',
    if (sort != TripSort.endingSoonest) 'sort': sort.name,
  };

  /// Reads [toParameters] back. Unknown or invalid values are ignored.
  factory TripQuery.fromParameters(Map<String, String> p) {
    int? intIn(String? v, int min, int max) {
      final int? n = int.tryParse(v ?? '');
      return n == null || n < min || n > max ? null : n;
    }

    final String? area = p['area'];
    return TripQuery(
      text: (p['q'] ?? '').trim(),
      category: TripCategory.values.asNameMap()[p['category']],
      areaId: area != null && AreaCentres.byId.containsKey(area) ? area : null,
      day: DayFilter.values.asNameMap()[p['day']] ?? DayFilter.any,
      timeOfDay:
          TimeOfDayFilter.values.asNameMap()[p['time']] ?? TimeOfDayFilter.any,
      minRating: intIn(p['rating'], 1, 5),
      verifiedOnly: p['verified'] == '1',
      feeMin: intIn(p['feeMin'], 0, 1000),
      feeMax: intIn(p['feeMax'], 0, 1000),
      acceptingOnly: p['open'] == '1',
      sort: TripSort.values.asNameMap()[p['sort']] ?? TripSort.endingSoonest,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is TripQuery &&
      other.text == text &&
      other.category == category &&
      other.areaId == areaId &&
      other.day == day &&
      other.timeOfDay == timeOfDay &&
      other.minRating == minRating &&
      other.verifiedOnly == verifiedOnly &&
      other.feeMin == feeMin &&
      other.feeMax == feeMax &&
      other.acceptingOnly == acceptingOnly &&
      other.sort == sort;

  @override
  int get hashCode => Object.hash(
    text,
    category,
    areaId,
    day,
    timeOfDay,
    minRating,
    verifiedOnly,
    feeMin,
    feeMax,
    acceptingOnly,
    sort,
  );
}

/// The filters that run on the server; each combination has its own index
/// (ADR 0006). Place ids alone, or category and start area together.
/// [backAfter] fits every combination.
class TripServerFilter {
  const TripServerFilter({
    this.placeIds,
    this.category,
    this.areaId,
    this.backAfter,
  });

  /// From [query] and the place ids that matched its text.
  /// Who leaves tomorrow comes back tomorrow or later: trips that end today
  /// are not read at all.
  factory TripServerFilter.from(
    TripQuery query,
    Set<String>? placeIds, {
    required DateTime now,
  }) {
    final DateTime? backAfter = query.day == DayFilter.tomorrow
        ? DateTime(now.year, now.month, now.day + 1)
        : null;
    return placeIds != null
        ? TripServerFilter(placeIds: placeIds, backAfter: backAfter)
        : TripServerFilter(
            category: query.category,
            areaId: query.areaId,
            backAfter: backAfter,
          );
  }

  final Set<String>? placeIds;
  final TripCategory? category;
  final String? areaId;

  /// Only trips that end at this time or later. Null: that have not ended.
  final DateTime? backAfter;

  @override
  bool operator ==(Object other) =>
      other is TripServerFilter &&
      _setEquals(other.placeIds, placeIds) &&
      other.category == category &&
      other.areaId == areaId &&
      other.backAfter == backAfter;

  @override
  int get hashCode => Object.hash(
    placeIds == null ? null : Object.hashAllUnordered(placeIds!),
    category,
    areaId,
    backAfter,
  );

  static bool _setEquals(Set<String>? a, Set<String>? b) => a == null
      ? b == null
      : b != null && a.length == b.length && a.containsAll(b);
}

/// Where the next page starts. Opaque: only the repository that made it
/// can read it, so screens never depend on Firestore types.
class TripCursor {
  const TripCursor(this.token);

  final Object token;
}

/// One page of trips from the repository.
class TripPage {
  const TripPage({required this.trips, this.next});

  final List<Trip> trips;

  /// Null when there are no more trips.
  final TripCursor? next;
}
