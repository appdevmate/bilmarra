import '../../../shared/utils/localized_text.dart';
import 'trip_enums.dart';

/// A destination a traveler can go to. Phase 1: sample catalog only.
/// Phase 3 adds Google Places search (needs an owner-approved API key).
class Place {
  const Place({
    required this.id,
    required this.name,
    required this.category,
    required this.area,
  });

  final String id;
  final LocalizedText name;
  final TripCategory category;

  /// Approximate area only. Never an exact private location.
  final LocalizedText area;
}

/// An approximate starting area (SPEC section 8, step 5).
class Area {
  const Area({required this.id, required this.name});

  final String id;
  final LocalizedText name;
}
