/// The person's own identity check, Level 2 (SPEC 6). Test version only: no
/// provider is chosen yet (owner decision), so nothing is really checked.
enum IdentityStatus { pending, approved, rejected, revoked }

class IdentityCheck {
  const IdentityCheck({required this.status, this.reason});

  final IdentityStatus status;

  /// unclear, no_match or other, for a refused check.
  final String? reason;

  static IdentityCheck? fromJson(Map<String, dynamic>? data) {
    final IdentityStatus? status = IdentityStatus.values
        .asNameMap()[data?['status']];
    return status == null
        ? null
        : IdentityCheck(status: status, reason: data!['reason'] as String?);
  }
}
