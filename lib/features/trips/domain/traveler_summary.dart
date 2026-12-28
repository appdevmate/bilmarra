/// Public traveler info shown on a trip card. No contact details.
class TravelerSummary {
  const TravelerSummary({
    required this.id,
    required this.displayName,
    required this.rating,
    required this.ratingCount,
    required this.verificationLevel,
    this.photoPath,
    this.isTrusted = false,
    this.isCurrentUser = false,
  });

  /// Storage path of the profile photo. Only signed-in users can load it
  /// (storage.rules); guests see the initials instead.
  final String? photoPath;

  /// True for the signed-in user's own trips. The UI shows "You".
  final bool isCurrentUser;

  final String id;
  final String displayName;

  /// Average rating from 1 to 5. Zero when there are no reviews yet.
  final double rating;
  final int ratingCount;

  /// 0 = not verified, 1 = email and phone, 2 = identity. Set only by the
  /// backend (from Phase 2).
  final int verificationLevel;

  /// "Trusted traveler" badge (Phase 8). Worked out by the backend.
  final bool isTrusted;

  /// One or two letters for the avatar. Works for Arabic and English names.
  String get initials {
    final List<String> parts = displayName
        .trim()
        .split(RegExp(r'\s+'))
        .where((String p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    String firstLetter(String word) => String.fromCharCode(word.runes.first);
    final int first = parts.first.runes.first;
    final bool arabicScript = first >= 0x0600 && first <= 0x06FF;
    // Two joined Arabic letters read as a word, so Arabic uses one letter.
    if (parts.length == 1 || arabicScript) return firstLetter(parts.first);
    return firstLetter(parts.first) + firstLetter(parts.last);
  }
}
