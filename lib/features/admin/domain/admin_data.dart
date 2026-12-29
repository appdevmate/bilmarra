/// One object from an admin callable. The server decides the exact fields of
/// each page (functions/src/admin_read.ts); the dashboard only shows them, so
/// it reads them by name. A missing or wrong field reads as empty.
extension type const AdminData(Map<String, Object?> json) {
  static AdminData from(Object? value) => AdminData(
    value is Map
        ? <String, Object?>{
            for (final MapEntry<Object?, Object?> e in value.entries)
              '${e.key}': e.value,
          }
        : const <String, Object?>{},
  );

  String? text(String key) {
    final Object? v = json[key];
    return v is String && v.isNotEmpty ? v : null;
  }

  int count(String key) => number(key)?.toInt() ?? 0;

  /// Null when the field is missing (0 is a real value).
  num? number(String key) {
    final Object? v = json[key];
    return v is num ? v : null;
  }

  bool flag(String key) => json[key] == true;

  /// Times travel as milliseconds. The dashboard shows Qatar time on every
  /// PC, like the days of the numbers.
  DateTime? time(String key) => switch (number(key)) {
    final num v => QatarTime.at(v.toInt()),
    null => null,
  };

  AdminData? child(String key) =>
      json[key] is Map ? AdminData.from(json[key]) : null;

  List<AdminData> list(String key) => <AdminData>[
    if (json[key] case final List<Object?> items)
      for (final Object? i in items) AdminData.from(i),
  ];

  List<String> strings(String key) => <String>[
    if (json[key] case final List<Object?> items) ...items.whereType<String>(),
  ];

  /// A name saved in both languages.
  String? localized(String key, String languageCode) =>
      child(key)?.text(languageCode);
}

/// Qatar is always 3 hours before UTC (no summer time). A value here has the
/// clock of Qatar in its fields: only for showing, never for comparing.
abstract final class QatarTime {
  static const Duration _offset = Duration(hours: 3);

  static DateTime at(int ms) =>
      DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true).add(_offset);

  static DateTime today() {
    final DateTime now = at(DateTime.now().millisecondsSinceEpoch);
    return DateTime(now.year, now.month, now.day);
  }

  /// The moment when a day starts in Qatar, in milliseconds.
  static int startOf(DateTime day, {int plusDays = 0}) => DateTime.utc(
    day.year,
    day.month,
    day.day + plusDays,
  ).subtract(_offset).millisecondsSinceEpoch;
}
