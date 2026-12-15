/// The three documents every user accepts at sign-up (SPEC 5).
enum PolicyType { terms, privacy, guidelines }

/// Current version of each policy. Source of truth: app_settings/public
/// (read-only for the app). The backend refuses any other version.
class PolicyVersions {
  const PolicyVersions({
    required this.terms,
    required this.privacy,
    required this.guidelines,
  });

  /// Used when app_settings has no versions yet. Same values as the backend
  /// default (functions/src/config.ts). Texts are drafts for legal review.
  static const PolicyVersions fallback = PolicyVersions(
    terms: '2026-12-15-draft',
    privacy: '2026-12-15-draft',
    guidelines: '2026-12-15-draft',
  );

  final String terms;
  final String privacy;
  final String guidelines;

  String of(PolicyType type) => switch (type) {
    PolicyType.terms => terms,
    PolicyType.privacy => privacy,
    PolicyType.guidelines => guidelines,
  };

  Map<String, String> toJson() => <String, String>{
    'terms': terms,
    'privacy': privacy,
    'guidelines': guidelines,
  };

  static PolicyVersions fromJson(Object? json) {
    if (json is! Map) return fallback;
    String pick(String key, String orElse) {
      final Object? v = json[key];
      return v is String && v.isNotEmpty ? v : orElse;
    }

    return PolicyVersions(
      terms: pick('terms', fallback.terms),
      privacy: pick('privacy', fallback.privacy),
      guidelines: pick('guidelines', fallback.guidelines),
    );
  }
}
