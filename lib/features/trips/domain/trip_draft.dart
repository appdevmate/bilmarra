import 'place.dart';
import 'trip_enums.dart';

/// Parses a whole number typed with Western (0-9), Arabic-Indic (٠-٩) or
/// Eastern Arabic-Indic (۰-۹) digits. Arabic keyboards type the last two.
int? parseWholeNumber(String text) {
  final StringBuffer out = StringBuffer();
  for (final int c in text.trim().runes) {
    if (c >= 0x0660 && c <= 0x0669) {
      out.writeCharCode(0x30 + c - 0x0660);
    } else if (c >= 0x06F0 && c <= 0x06F9) {
      out.writeCharCode(0x30 + c - 0x06F0);
    } else {
      out.writeCharCode(c);
    }
  }
  final String digits = out.toString();
  // Only plain digits: no sign, no hex, no spaces inside.
  if (!RegExp(r'^[0-9]+$').hasMatch(digits)) return null;
  return int.parse(digits);
}

/// The trip being built in the "I'm Going" wizard. Immutable.
class TripDraft {
  const TripDraft({
    this.destination,
    this.category,
    this.departureAt,
    this.expectedReturnAt,
    this.startArea,
    this.deliveryMethods = const <DeliveryMethod>{DeliveryMethod.meetPublic},
    this.maxRequests = 3,
    this.smallItemsOnly = false,
    this.noFragile = false,
    this.maxWeightKgText = '',
    this.minServiceFeeText = '',
    this.notes = '',
  });

  final Place? destination;
  final TripCategory? category;
  final DateTime? departureAt;
  final DateTime? expectedReturnAt;
  final Area? startArea;
  final Set<DeliveryMethod> deliveryMethods;
  final int maxRequests;
  final bool smallItemsOnly;
  final bool noFragile;

  /// Raw text from the form; parsed and checked by the validator.
  final String maxWeightKgText;
  final String minServiceFeeText;
  final String notes;

  int? get maxWeightKg => parseWholeNumber(maxWeightKgText);
  int? get minServiceFeeQar => parseWholeNumber(minServiceFeeText);

  TripDraft copyWith({
    Place? destination,
    TripCategory? category,
    DateTime? departureAt,
    DateTime? expectedReturnAt,
    Area? startArea,
    Set<DeliveryMethod>? deliveryMethods,
    int? maxRequests,
    bool? smallItemsOnly,
    bool? noFragile,
    String? maxWeightKgText,
    String? minServiceFeeText,
    String? notes,
  }) {
    return TripDraft(
      destination: destination ?? this.destination,
      category: category ?? this.category,
      departureAt: departureAt ?? this.departureAt,
      expectedReturnAt: expectedReturnAt ?? this.expectedReturnAt,
      startArea: startArea ?? this.startArea,
      deliveryMethods: deliveryMethods ?? this.deliveryMethods,
      maxRequests: maxRequests ?? this.maxRequests,
      smallItemsOnly: smallItemsOnly ?? this.smallItemsOnly,
      noFragile: noFragile ?? this.noFragile,
      maxWeightKgText: maxWeightKgText ?? this.maxWeightKgText,
      minServiceFeeText: minServiceFeeText ?? this.minServiceFeeText,
      notes: notes ?? this.notes,
    );
  }
}
