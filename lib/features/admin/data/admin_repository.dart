import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_functions/cloud_functions.dart';

import '../domain/admin_command.dart';
import '../domain/admin_data.dart';
import '../domain/admin_failure.dart';
import '../domain/admin_query.dart';

/// Everything the dashboard reads and changes. All of it goes through
/// callables: the browser never reads Firestore or Storage (ADR 0013).
/// Every method throws [AdminFailure].
abstract interface class AdminRepository {
  Future<AdminData> overview(int days);

  /// `rows`, `names` and `next` (the cursor of the next page).
  Future<AdminData> list(AdminQuery query, {String? cursor});

  Future<AdminData> page(AdminPageKey key);

  Future<Uint8List> photo(AdminPhotoKind kind, String id, {int? index});

  /// `email` and `phone`. Written in the log.
  Future<AdminData> contact(String uid);

  Future<void> run(AdminCommand command);
}

class FirebaseAdminRepository implements AdminRepository {
  FirebaseAdminRepository(this._fn, {required this.onSessionEnded});

  final FirebaseFunctions _fn;

  /// The server does not accept this sign-in any more.
  final void Function(AdminFailureCode code) onSessionEnded;

  @override
  Future<AdminData> overview(int days) =>
      _call('adminOverview', <String, Object?>{'days': days});

  @override
  Future<AdminData> list(AdminQuery query, {String? cursor}) =>
      _call('adminList', <String, Object?>{
        'kind': query.kind.name,
        'status': ?query.status,
        'userId': ?query.userId,
        'from': ?query.from,
        'to': ?query.to,
        'search': ?query.search,
        'cursor': ?cursor,
      });

  @override
  Future<AdminData> page(AdminPageKey key) =>
      _call('adminGet', <String, Object?>{'kind': key.kind.name, 'id': key.id});

  @override
  Future<Uint8List> photo(AdminPhotoKind kind, String id, {int? index}) async {
    final AdminData data = await _call('adminGetPhoto', <String, Object?>{
      'kind': kind.wire,
      'id': id,
      'index': ?index,
    });
    try {
      return base64Decode(data.text('base64') ?? '');
    } on FormatException {
      throw const AdminFailure(AdminFailureCode.unknown);
    }
  }

  @override
  Future<AdminData> contact(String uid) =>
      _call('adminRevealContact', <String, Object?>{'uid': uid});

  @override
  Future<void> run(AdminCommand command) =>
      _call(command.function, command.data);

  Future<AdminData> _call(String name, Map<String, Object?> data) async {
    try {
      final HttpsCallableResult<Object?> result = await _fn
          .httpsCallable(name)
          .call<Object?>(data);
      return AdminData.from(result.data);
    } on FirebaseFunctionsException catch (e) {
      final AdminFailure failure = mapAdminError(e.code, e.message);
      if (failure.code == AdminFailureCode.sessionEnded ||
          failure.code == AdminFailureCode.noAccess) {
        onSessionEnded(failure.code);
      }
      throw failure;
    }
  }
}
