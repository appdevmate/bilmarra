/// Help requests (SPEC 22-K, Phase 9). Same values as functions/src/config.ts
/// (SUPPORT_TOPICS, SUPPORT_LIMITS); a test compares them.
enum SupportTopic { account, order, trip, safety, suspension, other }

enum SupportStatus { waiting, answered, closed }

abstract final class SupportRules {
  static const int textMin = 10;
  static const int textMax = 1000;
  static const int maxOpen = 3;
  static const int maxMessages = 20;

  /// Length after trimming, as the backend counts it.
  static bool validText(String text, {bool reply = false}) {
    final int length = text.trim().length;
    return length >= (reply ? 1 : textMin) && length <= textMax;
  }
}

class SupportRequest {
  const SupportRequest({
    required this.id,
    required this.topic,
    required this.status,
    required this.updatedAt,
    this.orderId,
    this.messageCount = 1,
  });

  final String id;
  final SupportTopic topic;
  final SupportStatus status;
  final DateTime updatedAt;
  final String? orderId;
  final int messageCount;

  bool get isFull => messageCount >= SupportRules.maxMessages;
}

class SupportMessage {
  const SupportMessage({
    required this.id,
    required this.fromTeam,
    required this.text,
    required this.createdAt,
  });

  final String id;

  /// The answer never says which admin wrote it.
  final bool fromTeam;
  final String text;
  final DateTime createdAt;
}

enum SupportFailureCode {
  openLimit,
  rateLimited,
  closed,
  full,
  invalidText,

  /// Without a profile a confirmed phone or email is needed (Phase 10).
  confirmFirst,
  notFound,
  network,
  unknown,
}

class SupportFailure implements Exception {
  const SupportFailure(this.code);

  final SupportFailureCode code;

  @override
  String toString() => 'SupportFailure($code)';
}

/// Maps a callable error to [SupportFailure]. Pure: unit tested.
SupportFailure mapSupportError(
  String code,
  String? message,
) => SupportFailure(switch ((code, message)) {
  ('failed-precondition', 'confirm-contact-first') =>
    SupportFailureCode.confirmFirst,
  ('resource-exhausted', 'support-open-limit') => SupportFailureCode.openLimit,
  ('resource-exhausted', 'support-messages-limit') => SupportFailureCode.full,
  ('resource-exhausted', _) => SupportFailureCode.rateLimited,
  ('failed-precondition', 'support-closed') => SupportFailureCode.closed,
  ('invalid-argument', 'invalid-text') => SupportFailureCode.invalidText,
  ('not-found', _) => SupportFailureCode.notFound,
  ('unavailable', _) || ('deadline-exceeded', _) => SupportFailureCode.network,
  _ => SupportFailureCode.unknown,
});
