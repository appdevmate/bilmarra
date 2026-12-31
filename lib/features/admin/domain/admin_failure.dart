/// What went wrong, in groups that the admin can act on.
enum AdminFailureCode {
  own,
  decided,
  changed,
  purchased,
  notAllowed,
  adminTarget,
  rate,
  gone,

  /// No block for this phone or email (Phase 10, D3).
  noBlock,

  /// The suspended account still exists: lift the suspension instead.
  accountExists,
  network,
  sessionEnded,
  noAccess,
  wrongPassword,
  tooManyTries,
  unknown,
}

class AdminFailure implements Exception {
  const AdminFailure(this.code);

  final AdminFailureCode code;

  @override
  String toString() => 'AdminFailure(${code.name})';
}

/// Maps a callable error. The message is a fixed key from the functions. In a
/// browser the Firebase SDK adds the HTTP status: "own-content [403]".
AdminFailure mapAdminError(String code, String? message) {
  final String key = (message ?? '').replaceFirst(RegExp(r'\s*\[\d+\]$'), '');
  return AdminFailure(switch (key) {
    'own-content' => AdminFailureCode.own,
    'already-decided' => AdminFailureCode.decided,
    'order-changed' || 'no-problem-open' => AdminFailureCode.changed,
    'has-purchased-orders' => AdminFailureCode.purchased,
    'move-not-allowed' ||
    'not-open' ||
    'trip-ended' ||
    'support-closed' ||
    'level1-first' ||
    'identity-unavailable' => AdminFailureCode.notAllowed,
    'block-not-found' => AdminFailureCode.noBlock,
    'account-exists' => AdminFailureCode.accountExists,
    'target-is-admin' => AdminFailureCode.adminTarget,
    'admin-only' || 'email-not-verified' => AdminFailureCode.noAccess,
    _ => switch (code) {
      'unauthenticated' => AdminFailureCode.sessionEnded,
      'resource-exhausted' => AdminFailureCode.rate,
      'not-found' when key.endsWith('-not-found') => AdminFailureCode.gone,
      'unavailable' || 'deadline-exceeded' => AdminFailureCode.network,
      // The browser could not reach the server. An error of the server itself
      // comes as "INTERNAL".
      'internal' when key == 'internal' => AdminFailureCode.network,
      _ => AdminFailureCode.unknown,
    },
  });
}
