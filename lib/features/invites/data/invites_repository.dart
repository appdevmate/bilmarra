import 'package:cloud_functions/cloud_functions.dart';

/// The user's invite code. It gives nobody a reward (BLM-D-0018, D5).
class InviteInfo {
  const InviteInfo({required this.code, required this.joined});

  final String code;

  /// How many people joined with it. Never who.
  final int joined;
}

/// Invites are switched off (`app_settings/public.referralEnabled`).
class InvitesOffException implements Exception {
  const InvitesOffException();
}

abstract interface class InvitesRepository {
  Future<InviteInfo> myInvite();
}

class FirebaseInvitesRepository implements InvitesRepository {
  FirebaseInvitesRepository(this._fn);

  final FirebaseFunctions _fn;

  @override
  Future<InviteInfo> myInvite() async {
    try {
      final HttpsCallableResult<Object?> result = await _fn
          .httpsCallable('getInviteCode')
          .call<Object?>();
      final Object? data = result.data;
      final Object? code = data is Map ? data['code'] : null;
      final Object? joined = data is Map ? data['joined'] : null;
      if (code is! String) throw const FormatException('no invite code');
      return InviteInfo(code: code, joined: joined is num ? joined.toInt() : 0);
    } on FirebaseFunctionsException catch (e) {
      if (e.message == 'invites-off') throw const InvitesOffException();
      rethrow;
    }
  }
}

/// A typed code without spaces and dashes, in capitals; null when it cannot
/// be a code. Same rule as functions/src/invite_code.ts.
String? cleanInviteCode(String typed) {
  final String code = typed.replaceAll(RegExp(r'[\s-]'), '').toUpperCase();
  return RegExp(r'^[A-HJKMNP-Z2-9]{8}$').hasMatch(code) ? code : null;
}
