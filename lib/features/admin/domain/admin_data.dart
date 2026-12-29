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

  /// Times travel as milliseconds.
  DateTime? time(String key) {
    final num? v = number(key);
    return v == null ? null : DateTime.fromMillisecondsSinceEpoch(v.toInt());
  }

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
