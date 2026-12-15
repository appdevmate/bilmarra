import 'qatar_area.dart';

/// A saved delivery spot (SPEC 22-J). Private to its owner. Phase 2 stores
/// a label, the area and a free-text note; an exact map point comes with
/// maps in Phase 3.
class SavedLocation {
  const SavedLocation({
    required this.id,
    required this.label,
    required this.area,
    this.details,
  });

  /// Max saved addresses per user. Enforced by the security rules through
  /// fixed document IDs `{uid}_0` .. `{uid}_9`.
  static const int maxPerUser = 10;
  static const int labelMax = 40;
  static const int detailsMax = 200;

  final String id;
  final String label;
  final QatarArea area;
  final String? details;

  /// Slot number from the document ID, or null if the ID is not a slot.
  static int? slotOf(String uid, String docId) {
    final String prefix = '${uid}_';
    if (!docId.startsWith(prefix)) return null;
    return int.tryParse(docId.substring(prefix.length));
  }

  /// The first free slot ID, or null when all [maxPerUser] are used.
  static String? freeSlotId(String uid, Iterable<String> usedIds) {
    final Set<int> used = usedIds
        .map((String id) => slotOf(uid, id))
        .whereType<int>()
        .toSet();
    for (int i = 0; i < maxPerUser; i++) {
      if (!used.contains(i)) return '${uid}_$i';
    }
    return null;
  }
}
