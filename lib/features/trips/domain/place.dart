import '../../../shared/utils/localized_text.dart';
import 'map_point.dart';
import 'trip_enums.dart';

/// A public destination (a mall, a shop). From the `places` catalog.
/// Real Google Places search needs an owner-approved key (later).
class Place {
  const Place({
    required this.id,
    required this.name,
    required this.category,
    required this.area,
    this.areaId,
    this.point,
    this.isSample = false,
  });

  final String id;
  final LocalizedText name;
  final TripCategory category;

  /// Area (municipality) name. Approximate only.
  final LocalizedText area;

  /// Municipality id (see QatarArea), when known.
  final String? areaId;

  /// Where the place itself is (public). Never a person's location.
  final MapPoint? point;

  /// Seeded test place (emulator). The UI shows the "Sample data" banner.
  final bool isSample;

  @override
  bool operator ==(Object other) => other is Place && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// An approximate starting area (SPEC section 8, step 5).
class Area {
  const Area({required this.id, required this.name});

  final String id;
  final LocalizedText name;
}
