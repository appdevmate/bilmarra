import 'qatar_area.dart';

/// Public profile (users/{uid}). Readable by signed-in users. Never holds
/// email or phone. verificationLevel and ratings are set only by the
/// backend.
class PublicProfile {
  const PublicProfile({
    required this.uid,
    required this.displayName,
    required this.city,
    this.photoPath,
    this.bio,
    this.verificationLevel = 0,
    this.ratingAvg = 0,
    this.ratingCount = 0,
    this.customerRatingAvg = 0,
    this.customerRatingCount = 0,
    this.isTrustedTraveler = false,
    this.completedOrders = 0,
    this.isSample = false,
  });

  final String uid;
  final String displayName;
  final QatarArea? city;
  final String? photoPath;
  final String? bio;
  final int verificationLevel;

  /// As a traveler.
  final double ratingAvg;
  final int ratingCount;

  /// As a customer (Phase 8).
  final double customerRatingAvg;
  final int customerRatingCount;

  /// "Trusted traveler" badge (SPEC 6, Level 3). Worked out by the backend.
  final bool isTrustedTraveler;
  final int completedOrders;

  /// Seeded test traveler (emulator). The UI shows the "Sample data" banner.
  final bool isSample;

  static PublicProfile fromJson(String uid, Map<String, Object?> json) =>
      PublicProfile(
        uid: uid,
        displayName: (json['displayName'] as String?) ?? '',
        city: QatarArea.fromId(json['city'] as String?),
        photoPath: json['photoPath'] as String?,
        bio: json['bio'] as String?,
        verificationLevel: (json['verificationLevel'] as num?)?.toInt() ?? 0,
        ratingAvg: (json['ratingAvg'] as num?)?.toDouble() ?? 0,
        ratingCount: (json['ratingCount'] as num?)?.toInt() ?? 0,
        customerRatingAvg: (json['customerRatingAvg'] as num?)?.toDouble() ?? 0,
        customerRatingCount:
            (json['customerRatingCount'] as num?)?.toInt() ?? 0,
        isTrustedTraveler: json['isTrustedTraveler'] == true,
        completedOrders: (json['completedOrders'] as num?)?.toInt() ?? 0,
        isSample: json['isSample'] == true,
      );
}

/// Private profile (user_private/{uid}). Only the owner can read it.
class PrivateProfile {
  const PrivateProfile({
    required this.preferredLanguage,
    this.email,
    this.phone,
    this.ageConfirmed18 = false,
    this.suspensionReason,
  });

  final String preferredLanguage;
  final String? email;
  final String? phone;
  final bool ageConfirmed18;

  /// The reason group while the account is suspended, else null.
  final String? suspensionReason;

  static PrivateProfile fromJson(Map<String, Object?> json) => PrivateProfile(
    preferredLanguage: (json['preferredLanguage'] as String?) ?? 'ar',
    email: json['email'] as String?,
    phone: json['phone'] as String?,
    ageConfirmed18: json['ageConfirmed18'] == true,
    suspensionReason: switch (json['suspension']) {
      {'reason': final String reason} => reason,
      null => null,
      _ => 'other',
    },
  );
}

/// What the "complete profile" form sends to the createProfile function.
class NewProfile {
  const NewProfile({
    required this.displayName,
    required this.city,
    required this.preferredLanguage,
    required this.ageConfirmed18,
    required this.acceptedPolicies,
    this.bio,
    this.inviteCode,
  });

  final String displayName;
  final QatarArea city;
  final String preferredLanguage;
  final String? bio;
  final bool ageConfirmed18;
  final Map<String, String> acceptedPolicies;

  /// Optional code of a friend (Phase 8). A wrong one never stops the
  /// profile.
  final String? inviteCode;

  Map<String, Object?> toCallableData() => <String, Object?>{
    'displayName': displayName.trim(),
    'city': city.id,
    'preferredLanguage': preferredLanguage,
    'bio': bio?.trim(),
    'ageConfirmed18': ageConfirmed18,
    'acceptedPolicyVersions': acceptedPolicies,
    'inviteCode': ?inviteCode,
  };
}
