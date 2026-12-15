import 'package:shared_preferences/shared_preferences.dart';

import '../domain/recent_search.dart';
import '../domain/trip_enums.dart';

export '../domain/recent_search.dart';

String _encode(RecentSearch e) => '${e.category?.name ?? ''}|${e.text}';

RecentSearch? _decode(String raw) {
  final int bar = raw.indexOf('|');
  if (bar < 0) return null;
  final String text = raw.substring(bar + 1);
  final TripCategory? category = TripCategory.values
      .asNameMap()[raw.substring(0, bar)];
  if (text.trim().isEmpty && category == null) return null;
  return RecentSearch(text: text, category: category);
}

/// Recent searches, kept ON THIS DEVICE ONLY (never sent to the backend
/// or Analytics). Cleared on sign-out and account deletion.
abstract interface class RecentSearchesRepository {
  static const int maxEntries = 10;

  List<RecentSearch> load();

  Future<void> save(List<RecentSearch> entries);

  Future<void> clear();
}

class PrefsRecentSearchesRepository implements RecentSearchesRepository {
  PrefsRecentSearchesRepository(this._prefs);

  static const String key = 'recent_searches';

  final SharedPreferences _prefs;

  @override
  List<RecentSearch> load() => <RecentSearch>[
    for (final String raw in _prefs.getStringList(key) ?? const <String>[])
      ?_decode(raw),
  ].take(RecentSearchesRepository.maxEntries).toList();

  @override
  Future<void> save(List<RecentSearch> entries) =>
      _prefs.setStringList(key, <String>[
        for (final RecentSearch e in entries.take(
          RecentSearchesRepository.maxEntries,
        ))
          _encode(e),
      ]);

  @override
  Future<void> clear() => _prefs.remove(key);
}
