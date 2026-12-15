import 'trip_enums.dart';

/// One past search: the text and/or a category.
class RecentSearch {
  const RecentSearch({this.text = '', this.category});

  final String text;
  final TripCategory? category;

  @override
  bool operator ==(Object other) =>
      other is RecentSearch &&
      other.text.trim().toLowerCase() == text.trim().toLowerCase() &&
      other.category == category;

  @override
  int get hashCode => Object.hash(text.trim().toLowerCase(), category);
}
