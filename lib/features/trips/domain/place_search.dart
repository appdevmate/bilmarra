import 'place.dart';

/// Destination search on the device (Phase 3 plan, section 4). The place
/// catalog is small, so this is fast and works with partial words and
/// common Arabic spelling variants.
abstract final class PlaceSearch {
  static final RegExp _arabicMarks = RegExp('[ً-ٰٟـ]');

  /// Lower case, no Arabic diacritics or tatweel, one alef / ya / ha form,
  /// Arabic-Indic digits as Western digits, single spaces.
  static String normalize(String input) {
    final StringBuffer out = StringBuffer();
    for (final int rune
        in input.toLowerCase().replaceAll(_arabicMarks, '').runes) {
      out.write(switch (rune) {
        0x0622 || 0x0623 || 0x0625 || 0x0671 => 'ا', // آ أ إ ٱ
        0x0649 => 'ي', // ى
        0x0629 => 'ه', // ة
        0x0624 => 'و', // ؤ
        0x0626 => 'ي', // ئ
        >= 0x0660 && <= 0x0669 => String.fromCharCode(0x30 + rune - 0x0660),
        >= 0x06F0 && <= 0x06F9 => String.fromCharCode(0x30 + rune - 0x06F0),
        _ => String.fromCharCode(rune),
      });
    }
    return out.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  /// Places whose Arabic or English name contains every word of [query].
  /// An empty query matches nothing (the caller shows all trips instead).
  static List<Place> match(List<Place> places, String query) {
    final List<String> words = normalize(query)
        .split(' ')
        .where((String w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return const <Place>[];
    return places.where((Place p) {
      final String names =
          '${normalize(p.name.ar)} ${normalize(p.name.en)} '
          '${normalize(p.area.ar)} ${normalize(p.area.en)}';
      return words.every(names.contains);
    }).toList();
  }
}
