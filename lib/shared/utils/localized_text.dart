import 'dart:ui';

/// User or catalog content stored in both languages (place and area names).
///
/// UI labels never use this: they live in the ARB files.
class LocalizedText {
  const LocalizedText({required this.ar, required this.en});

  final String ar;
  final String en;

  String resolve(Locale locale) => locale.languageCode == 'ar' ? ar : en;

  bool matches(String query) {
    final String q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return ar.toLowerCase().contains(q) || en.toLowerCase().contains(q);
  }

  @override
  bool operator ==(Object other) =>
      other is LocalizedText && other.ar == ar && other.en == en;

  @override
  int get hashCode => Object.hash(ar, en);
}
