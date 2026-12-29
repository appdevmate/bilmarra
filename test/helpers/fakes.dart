import 'dart:async';
import 'dart:typed_data';

import 'package:bilmarra/features/authentication/data/auth_repository.dart';
import 'package:bilmarra/core/errors/app_failure.dart';
import 'package:bilmarra/features/authentication/domain/auth_user.dart';
import 'package:bilmarra/features/authentication/domain/phone_verification.dart';
import 'package:bilmarra/features/profile/data/profile_repository.dart';
import 'package:bilmarra/features/profile/data/saved_location_repository.dart';
import 'package:bilmarra/features/profile/domain/policy.dart';
import 'package:bilmarra/features/profile/domain/profile_validators.dart';
import 'package:bilmarra/features/profile/domain/qatar_area.dart';
import 'package:bilmarra/features/profile/domain/saved_location.dart';
import 'package:bilmarra/features/profile/domain/user_profile.dart';
import 'package:bilmarra/features/favorites/data/favorites_repository.dart';
import 'package:bilmarra/features/favorites/domain/favorites.dart';
import 'package:bilmarra/features/trips/data/report_repository.dart';
import 'package:bilmarra/features/trips/domain/trip_report.dart';

/// A stream that first emits [current] and then every later value.
Stream<T> _replay<T>(T Function() current, Stream<T> changes) =>
    Stream<T>.multi((MultiStreamController<T> c) {
      c.add(current());
      final StreamSubscription<T> sub = changes.listen(
        c.add,
        onError: c.addError,
      );
      c.onCancel = sub.cancel;
    });

/// In-memory [AuthRepository] for widget tests. Test code (not shipped).
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({AuthUser? signedIn, this.usesTestAccounts = true})
    : _user = signedIn;

  AuthUser? _user;
  final StreamController<AuthUser?> _changes =
      StreamController<AuthUser?>.broadcast();

  @override
  final bool usesTestAccounts;

  /// Accounts: email -> password.
  final Map<String, String> passwords = <String, String>{};
  final List<String> calls = <String>[];

  /// The next call throws this failure, once.
  AppFailure? failNext;

  /// Emulator phone code accepted by [confirmPhoneCode].
  static const String testCode = '123456';

  void emit(AuthUser? user) {
    _user = user;
    _changes.add(user);
  }

  void _maybeFail() {
    final AppFailure? f = failNext;
    if (f != null) {
      failNext = null;
      throw f;
    }
  }

  @override
  Stream<AuthUser?> authStateChanges() => _replay(() => _user, _changes.stream);

  @override
  AuthUser? get currentUser => _user;

  /// What [checkAccount] answers (BLM-T-0045 tests).
  AccountCheck accountCheck = AccountCheck.ok;

  @override
  Future<AccountCheck> checkAccount() async {
    calls.add('checkAccount');
    return _user == null ? AccountCheck.ok : accountCheck;
  }

  @override
  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {
    calls.add('signInWithEmail');
    _maybeFail();
    if (passwords[email.trim()] != password) {
      throw const AppFailure(AppFailureCode.invalidCredentials);
    }
    emit(
      AuthUser(
        uid: 'uid-${email.trim()}',
        email: email.trim(),
        providerIds: const <String>{'password'},
      ),
    );
  }

  @override
  Future<void> signUpWithEmail({
    required String email,
    required String password,
  }) async {
    calls.add('signUpWithEmail');
    _maybeFail();
    if (passwords.containsKey(email.trim())) {
      throw const AppFailure(AppFailureCode.emailInUse);
    }
    passwords[email.trim()] = password;
    emit(
      AuthUser(
        uid: 'uid-${email.trim()}',
        email: email.trim(),
        providerIds: const <String>{'password'},
      ),
    );
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    calls.add('sendPasswordReset');
    _maybeFail();
  }

  @override
  Future<void> sendEmailVerification() async {
    calls.add('sendEmailVerification');
    _maybeFail();
  }

  /// Marks the email verified on the next [reloadUser] (like opening the link).
  bool verifyOnReload = false;

  @override
  Future<void> reloadUser() async {
    calls.add('reloadUser');
    _maybeFail();
    if (verifyOnReload && _user != null) {
      emit(
        AuthUser(
          uid: _user!.uid,
          email: _user!.email,
          emailVerified: true,
          phoneNumber: _user!.phoneNumber,
          providerIds: _user!.providerIds,
        ),
      );
    }
  }

  @override
  Future<PhoneVerificationStart> startPhoneVerification({
    required String phoneE164,
    required PhoneFlow flow,
    int? resendToken,
  }) async {
    calls.add('startPhoneVerification:$phoneE164');
    _maybeFail();
    return PhoneCodeSent(verificationId: 'vid:$phoneE164', resendToken: 1);
  }

  @override
  Future<void> confirmPhoneCode({
    required String verificationId,
    required String smsCode,
    required PhoneFlow flow,
  }) async {
    calls.add('confirmPhoneCode:$smsCode');
    _maybeFail();
    if (smsCode != testCode) {
      throw const AppFailure(AppFailureCode.invalidCode);
    }
    final String phone = verificationId.substring(4);
    final AuthUser? u = _user;
    emit(
      flow == PhoneFlow.link && u != null
          ? AuthUser(
              uid: u.uid,
              email: u.email,
              emailVerified: u.emailVerified,
              phoneNumber: phone,
              providerIds: <String>{...u.providerIds, 'phone'},
            )
          : AuthUser(
              uid: 'uid-$phone',
              phoneNumber: phone,
              providerIds: const <String>{'phone'},
            ),
    );
  }

  @override
  Future<void> signInWithProvider(SocialProvider provider) async {
    calls.add('signInWithProvider:${provider.name}');
    _maybeFail();
    throw const AppFailure(AppFailureCode.notAvailable);
  }

  @override
  Future<void> signInWithTestAccount({
    required SocialProvider provider,
    required String email,
  }) async {
    calls.add('signInWithTestAccount:${provider.name}');
    _maybeFail();
    emit(
      AuthUser(
        uid: 'uid-${provider.name}-$email',
        email: email,
        emailVerified: true,
        providerIds: <String>{'${provider.name}.com'},
      ),
    );
  }

  @override
  Future<void> linkEmailPassword({
    required String email,
    required String password,
  }) async {
    calls.add('linkEmailPassword');
    _maybeFail();
    final AuthUser u = _user!;
    emit(
      AuthUser(
        uid: u.uid,
        email: email,
        phoneNumber: u.phoneNumber,
        providerIds: <String>{...u.providerIds, 'password'},
      ),
    );
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    calls.add('changePassword');
    _maybeFail();
  }

  @override
  Future<bool> hasAdminClaim() async => false;

  @override
  Future<void> signOut() async {
    calls.add('signOut');
    emit(null);
  }
}

/// In-memory [ProfileRepository]. Mirrors the backend rules that matter
/// for the UI (18+ required, name and bio rules, no overwrite).
class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository({Map<String, PublicProfile>? profiles})
    : _public = <String, PublicProfile>{...?profiles};

  final Map<String, PublicProfile> _public;
  final Map<String, PrivateProfile> _private = <String, PrivateProfile>{};
  final StreamController<void> _changes = StreamController<void>.broadcast();
  final List<String> calls = <String>[];

  /// uid used by [createProfile] (the fake has no auth token).
  String? currentUid;

  /// The only invite code this fake backend knows.
  String inviteCode = 'ABCD2345';

  /// Level returned by createProfile / refreshVerification.
  int level = 0;

  AppFailure? failNext;
  NewProfile? lastCreated;

  /// Live profile reads fail while true.
  bool _offline = false;
  set offline(bool value) {
    _offline = value;
    _changes.add(null);
  }

  /// Suspends the signed-in person (their own banner).
  void suspend(String uid, String? reason) {
    _private[uid] = PrivateProfile(
      preferredLanguage: 'en',
      suspensionReason: reason,
    );
    _notify();
  }

  PublicProfile? profileOf(String uid) => _public[uid];

  /// Adds another user's public profile (for example a sample traveler).
  void putPublicProfile(PublicProfile profile) {
    _public[profile.uid] = profile;
    _changes.add(null);
  }

  /// Adds another user's public profile (for traveler pages).
  void addPublic({
    required String uid,
    required String displayName,
    double ratingAvg = 0,
    int ratingCount = 0,
    int level = 0,
    int completedOrders = 0,
    double customerRatingAvg = 0,
    int customerRatingCount = 0,
    bool trusted = false,
  }) {
    _public[uid] = PublicProfile(
      uid: uid,
      displayName: displayName,
      city: QatarArea.doha,
      verificationLevel: level,
      ratingAvg: ratingAvg,
      ratingCount: ratingCount,
      completedOrders: completedOrders,
      customerRatingAvg: customerRatingAvg,
      customerRatingCount: customerRatingCount,
      isTrustedTraveler: trusted,
    );
    _notify();
  }

  void _maybeFail() {
    final AppFailure? f = failNext;
    if (f != null) {
      failNext = null;
      throw f;
    }
  }

  void _notify() => _changes.add(null);

  @override
  Stream<PublicProfile?> watchPublicProfile(String uid) => _replay(
    () => _public[uid],
    _changes.stream.map(
      (_) => _offline ? throw StateError('offline') : _public[uid],
    ),
  );

  @override
  Stream<PrivateProfile?> watchPrivateProfile(String uid) =>
      _replay(() => _private[uid], _changes.stream.map((_) => _private[uid]));

  @override
  Future<PolicyVersions> currentPolicyVersions() async =>
      PolicyVersions.fallback;

  @override
  Future<bool> createProfile(NewProfile profile) async {
    calls.add('createProfile');
    _maybeFail();
    final String uid = currentUid!;
    if (_public.containsKey(uid)) {
      throw const AppFailure(AppFailureCode.profileExists);
    }
    // Same checks as the backend (invalid-argument maps to "unknown").
    if (!profile.ageConfirmed18 ||
        ProfileValidators.displayName(profile.displayName) != null ||
        ProfileValidators.bio(profile.bio) != null) {
      throw const AppFailure(AppFailureCode.unknown, 'invalid-argument');
    }
    lastCreated = profile;
    _public[uid] = PublicProfile(
      uid: uid,
      displayName: profile.displayName.trim(),
      city: profile.city,
      bio: profile.bio,
      verificationLevel: level,
    );
    _private[uid] = PrivateProfile(
      preferredLanguage: profile.preferredLanguage,
      ageConfirmed18: true,
    );
    _notify();
    return profile.inviteCode == null || profile.inviteCode == inviteCode;
  }

  @override
  Future<void> updatePublicProfile({
    required String uid,
    required String displayName,
    required QatarArea city,
    String? bio,
  }) async {
    calls.add('updatePublicProfile');
    _maybeFail();
    final PublicProfile p = _public[uid]!;
    _public[uid] = PublicProfile(
      uid: uid,
      displayName: displayName.trim(),
      city: city,
      bio: (bio ?? '').trim().isEmpty ? null : bio!.trim(),
      photoPath: p.photoPath,
      verificationLevel: p.verificationLevel,
    );
    _notify();
  }

  @override
  Future<void> updatePreferredLanguage({
    required String uid,
    required String languageCode,
  }) async {
    calls.add('updatePreferredLanguage:$languageCode');
  }

  @override
  Future<void> uploadPhoto({
    required String uid,
    required Uint8List jpeg,
  }) async {
    calls.add('uploadPhoto');
  }

  @override
  Future<void> removePhoto(String uid) async {
    calls.add('removePhoto');
  }

  @override
  Future<String?> photoUrl(String photoPath) async => null;

  @override
  Future<int> refreshVerification() async {
    calls.add('refreshVerification');
    _maybeFail();
    return level;
  }

  @override
  Future<void> deleteMyAccount() async {
    calls.add('deleteMyAccount');
    _maybeFail();
    final String uid = currentUid!;
    _public.remove(uid);
    _private.remove(uid);
    _notify();
  }
}

/// In-memory [SavedLocationRepository] with the same 10-slot limit.
class FakeSavedLocationRepository implements SavedLocationRepository {
  final Map<String, SavedLocation> _items = <String, SavedLocation>{};

  static String? _note(String? d) =>
      (d ?? '').trim().isEmpty ? null : d!.trim();
  final StreamController<void> _changes = StreamController<void>.broadcast();

  List<SavedLocation> _of(String uid) => _items.entries
      .where((e) => e.key.startsWith('${uid}_'))
      .map((e) => e.value)
      .toList();

  @override
  Stream<List<SavedLocation>> watch(String uid) =>
      _replay(() => _of(uid), _changes.stream.map((_) => _of(uid)));

  @override
  Future<void> add({
    required String uid,
    required String label,
    required QatarArea area,
    String? details,
  }) async {
    final String? slot = SavedLocation.freeSlotId(uid, _items.keys);
    if (slot == null) throw const SavedLocationLimitReached();
    _items[slot] = SavedLocation(
      id: slot,
      label: label.trim(),
      area: area,
      details: _note(details),
    );
    _changes.add(null);
  }

  @override
  Future<void> update({
    required String id,
    required String label,
    required QatarArea area,
    String? details,
  }) async {
    _items[id] = SavedLocation(
      id: id,
      label: label.trim(),
      area: area,
      details: _note(details),
    );
    _changes.add(null);
  }

  @override
  Future<void> delete(String id) async {
    _items.remove(id);
    _changes.add(null);
  }
}

/// In-memory [FavoritesRepository] for widget tests. Test code.
class FakeFavoritesRepository implements FavoritesRepository {
  FakeFavoritesRepository({Favorites initial = Favorites.none})
    : _value = initial;

  Favorites _value;
  final StreamController<Favorites> _changes =
      StreamController<Favorites>.broadcast();
  final List<String> calls = <String>[];

  /// The next call throws this, once.
  FavoriteException? failNext;

  @override
  Stream<Favorites> watch(String uid) => _replay(() => _value, _changes.stream);

  @override
  Future<void> setFavorite(
    FavoriteType type,
    String targetId,
    bool saved,
  ) async {
    calls.add('${type.name}:$targetId:$saved');
    final FavoriteException? f = failNext;
    if (f != null) {
      failNext = null;
      throw f;
    }
    Set<String> edit(Set<String> s) => saved
        ? <String>{...s, targetId}
        : (Set<String>.of(s)..remove(targetId));
    _value = switch (type) {
      FavoriteType.traveler => Favorites(
        travelerIds: edit(_value.travelerIds),
        placeIds: _value.placeIds,
      ),
      FavoriteType.destination => Favorites(
        travelerIds: _value.travelerIds,
        placeIds: edit(_value.placeIds),
      ),
    };
    _changes.add(_value);
  }
}

/// Records trip reports. Test code.
class FakeReportRepository implements ReportRepository {
  final List<String> reports = <String>[];
  ReportException? failNext;

  @override
  Future<void> reportTrip(
    String tripId,
    ReportReason reason,
    String? note,
  ) async {
    final ReportException? f = failNext;
    if (f != null) {
      failNext = null;
      throw f;
    }
    reports.add('$tripId:${reason.id}:${note ?? ''}');
  }

  @override
  Future<void> reportPerson(String uid, ReportReason reason, String? note) =>
      reportTrip('user/$uid', reason, note);

  @override
  Future<void> reportReview(
    String reviewId,
    ReportReason reason,
    String? note,
  ) => reportTrip(reviewId, reason, note);
}
