import 'place.dart';
import 'traveler_summary.dart';
import 'trip_enums.dart';

/// Whether a trip still takes requests (SPEC 22-F).
enum TripAvailability { accepting, full, closed }

/// Rounds a time to the nearest hour. Guests see trip times this way
/// (owner decision D4, Phase 3): it is a screen-only privacy measure.
DateTime roundToHour(DateTime t) {
  final DateTime hour = DateTime(t.year, t.month, t.day, t.hour);
  return t.minute >= 30 ? hour.add(const Duration(hours: 1)) : hour;
}

/// What a traveler can carry on one trip (SPEC section 8, step 7).
class TripCapacity {
  const TripCapacity({
    required this.maxRequests,
    this.smallItemsOnly = false,
    this.noFragile = false,
    this.maxWeightKg,
  });

  final int maxRequests;
  final bool smallItemsOnly;
  final bool noFragile;
  final int? maxWeightKg;
}

/// A published trip. Mirrors the planned `trips` collection
/// (docs/data-model.md). Fees are information only, in QAR.
class Trip {
  const Trip({
    required this.id,
    required this.traveler,
    required this.destination,
    required this.category,
    required this.startArea,
    required this.departureAt,
    required this.expectedReturnAt,
    required this.deliveryMethods,
    required this.capacity,
    required this.minServiceFeeQar,
    required this.acceptedRequests,
    required this.status,
    required this.createdAt,
    this.notes,
    this.isInternational = false,
    this.isSample = false,
    this.timesRounded = false,
  });

  final String id;
  final TravelerSummary traveler;
  final Place destination;
  final TripCategory category;
  final Area startArea;
  final DateTime departureAt;
  final DateTime expectedReturnAt;
  final Set<DeliveryMethod> deliveryMethods;
  final TripCapacity capacity;

  /// Minimum service fee the traveler expects, whole QAR. Information only.
  final int minServiceFeeQar;
  final int acceptedRequests;
  final TripStatus status;
  final DateTime createdAt;
  final String? notes;

  final bool isInternational;

  /// Seeded test data (emulator). The UI shows the "Sample data" banner.
  final bool isSample;

  /// From the copy for people who may not see exact times (`trips_public`):
  /// times are whole hours and there are no notes.
  final bool timesRounded;

  int get availableRequests =>
      (capacity.maxRequests - acceptedRequests).clamp(0, capacity.maxRequests);

  /// Still taking requests: published or active, has room, not yet back.
  bool isAcceptingRequests(DateTime now) =>
      (status == TripStatus.published || status == TripStatus.active) &&
      availableRequests > 0 &&
      now.isBefore(expectedReturnAt);

  /// Availability shown on cards and details (SPEC 22-F).
  TripAvailability availability(DateTime now) {
    final bool open =
        (status == TripStatus.published || status == TripStatus.active) &&
        now.isBefore(expectedReturnAt);
    if (!open) return TripAvailability.closed;
    return availableRequests > 0
        ? TripAvailability.accepting
        : TripAvailability.full;
  }

  bool departsOn(DateTime day) =>
      departureAt.year == day.year &&
      departureAt.month == day.month &&
      departureAt.day == day.day;
}
