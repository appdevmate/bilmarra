import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../../../core/errors/app_failure.dart';
import '../domain/policy.dart';
import '../domain/qatar_area.dart';
import '../domain/user_profile.dart';
import 'callable_errors.dart';

/// Profiles (users + user_private), the profile photo and account
/// deletion. Firebase version: [FirebaseProfileRepository].
abstract interface class ProfileRepository {
  Stream<PublicProfile?> watchPublicProfile(String uid);

  Stream<PrivateProfile?> watchPrivateProfile(String uid);

  Future<PolicyVersions> currentPolicyVersions();

  /// Calls the createProfile function. Returns false when an invite code was
  /// sent and the backend did not know it; the profile is made anyway.
  Future<bool> createProfile(NewProfile profile);

  Future<void> updatePublicProfile({
    required String uid,
    required String displayName,
    required QatarArea city,
    String? bio,
  });

  Future<void> updatePreferredLanguage({
    required String uid,
    required String languageCode,
  });

  /// Uploads an already processed JPEG (see PhotoProcessor) and links it.
  Future<void> uploadPhoto({required String uid, required Uint8List jpeg});

  Future<void> removePhoto(String uid);

  /// Download URL for a profile photo path, or null.
  Future<String?> photoUrl(String photoPath);

  /// Calls refreshVerification. Returns the new level.
  Future<int> refreshVerification();

  /// Calls deleteMyAccount. Needs a sign-in in the last 5 minutes.
  Future<void> deleteMyAccount();
}

class FirebaseProfileRepository implements ProfileRepository {
  FirebaseProfileRepository({
    required FirebaseFirestore firestore,
    required FirebaseFunctions functions,
    required FirebaseStorage storage,
  }) : _db = firestore,
       _fn = functions,
       _files = storage;

  final FirebaseFirestore _db;
  final FirebaseFunctions _fn;
  final FirebaseStorage _files;

  static
  /// Upload slot for a new profile photo (Phase 6).
  String
  avatarUploadSlot(String uid) => 'avatar_uploads/$uid/pending.jpg';

  String avatarPath(String uid) => 'users/$uid/avatar.jpg';

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseFunctionsException catch (e) {
      _logFailure(e);
      throw mapFunctionsError(e);
    } on FirebaseException catch (e) {
      _logFailure(e);
      throw AppFailure(
        e.code == 'unavailable'
            ? AppFailureCode.network
            : AppFailureCode.unknown,
        '${e.plugin}/${e.code}',
      );
    } on AppFailure {
      rethrow;
    } on Exception catch (e) {
      _logFailure(e);
      throw AppFailure(AppFailureCode.unknown, e.runtimeType.toString());
    }
  }

  @override
  Stream<PublicProfile?> watchPublicProfile(String uid) => _db
      .collection('users')
      .doc(uid)
      .snapshots()
      .map((DocumentSnapshot<Map<String, dynamic>> s) {
        final Map<String, dynamic>? data = s.data();
        return data == null ? null : PublicProfile.fromJson(uid, data);
      })
      .transform(
        StreamTransformer<PublicProfile?, PublicProfile?>.fromHandlers(
          handleError:
              (Object e, StackTrace st, EventSink<PublicProfile?> sink) {
                // Phase 9: someone else's missing or suspended profile is
                // refused by the rules. Both read as "not available".
                if (e is FirebaseException && e.code == 'permission-denied') {
                  sink.add(null);
                } else {
                  sink.addError(e, st);
                }
              },
        ),
      );

  @override
  Stream<PrivateProfile?> watchPrivateProfile(String uid) => _db
      .collection('user_private')
      .doc(uid)
      .snapshots()
      .map((DocumentSnapshot<Map<String, dynamic>> s) {
        final Map<String, dynamic>? data = s.data();
        return data == null ? null : PrivateProfile.fromJson(data);
      });

  @override
  Future<PolicyVersions> currentPolicyVersions() => _guard(() async {
    final DocumentSnapshot<Map<String, dynamic>> snap = await _db
        .collection('app_settings')
        .doc('public')
        .get();
    return PolicyVersions.fromJson(snap.data()?['policyVersions']);
  });

  @override
  Future<bool> createProfile(NewProfile profile) => _guard(() async {
    final HttpsCallableResult<Object?> result = await _fn
        .httpsCallable('createProfile')
        .call<Object?>(profile.toCallableData());
    final Object? data = result.data;
    return !(data is Map && data['inviteAccepted'] == false);
  });

  @override
  Future<void> updatePublicProfile({
    required String uid,
    required String displayName,
    required QatarArea city,
    String? bio,
  }) => _guard(() async {
    final String trimmedBio = (bio ?? '').trim();
    await _db.collection('users').doc(uid).update(<String, Object?>{
      'displayName': displayName.trim().replaceAll(RegExp(r'\s+'), ' '),
      'city': city.id,
      'bio': trimmedBio.isEmpty ? null : trimmedBio,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  });

  @override
  Future<void> updatePreferredLanguage({
    required String uid,
    required String languageCode,
  }) => _guard(() async {
    await _db.collection('user_private').doc(uid).update(<String, Object?>{
      'preferredLanguage': languageCode,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  });

  @override
  Future<void> uploadPhoto({required String uid, required Uint8List jpeg}) =>
      _guard(() async {
        // Phase 6 (D4): the photo goes to the user's upload slot; the
        // setProfilePhoto function re-encodes it (no metadata) and sets it.
        await _files
            .ref(avatarUploadSlot(uid))
            .putData(jpeg, SettableMetadata(contentType: 'image/jpeg'));
        await _fn
            .httpsCallable('setProfilePhoto')
            .call<Object?>(<String, Object?>{});
      });

  @override
  Future<void> removePhoto(String uid) => _guard(() async {
    await _db.collection('users').doc(uid).update(<String, Object?>{
      'photoPath': null,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    try {
      await _files.ref(avatarPath(uid)).delete();
    } on FirebaseException catch (e) {
      if (e.code != 'object-not-found') rethrow;
    }
  });

  @override
  Future<String?> photoUrl(String photoPath) => _guard(() async {
    try {
      return await _files.ref(photoPath).getDownloadURL();
    } on FirebaseException catch (e) {
      if (e.code == 'object-not-found') return null;
      rethrow;
    }
  });

  @override
  Future<int> refreshVerification() => _guard(() async {
    final HttpsCallableResult<Object?> result = await _fn
        .httpsCallable('refreshVerification')
        .call<Object?>();
    return verificationLevelFrom(result.data);
  });

  @override
  Future<void> deleteMyAccount() => _guard(() async {
    await _fn.httpsCallable('deleteMyAccount').call<Object?>();
  });
}

/// Reads `verificationLevel` from a callable result. On Android and iOS the
/// result map arrives as `Map<Object?, Object?>`, so it must not be cast to
/// `Map<String, dynamic>` (that cast throws at run time).
int verificationLevelFrom(Object? data) {
  if (data is Map) {
    final Object? level = data['verificationLevel'];
    if (level is num) return level.toInt();
  }
  return 0;
}

/// Debug builds print the real error, so a failed call can be diagnosed from
/// the `flutter run` window. Release builds print nothing.
void _logFailure(Object error) {
  if (kDebugMode) debugPrint('Bilmarra backend error: $error');
}
