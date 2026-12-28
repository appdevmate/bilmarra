import '../../requests/domain/item_request.dart' show RequestRole;

/// Same limits as functions/src/config.ts (REVIEW_LIMITS).
abstract final class ReviewRules {
  static const int textMax = 500;
  static const int openDays = 7;
  static const int stars = 5;

  /// firestore.rules allow at most 20 per query.
  static const int pageSize = 20;
}

/// The four things a review scores (SPEC 17). [wire] is the backend name.
enum ReviewScore {
  communication,
  reliability,
  timeliness,
  overall;

  String get wire => name;
}

enum ReviewState { waiting, published, hidden }

/// A review of one person by the other person of a completed order. Only the
/// backend writes reviews.
class Review {
  const Review({
    required this.id,
    required this.orderId,
    required this.fromUid,
    required this.byRole,
    required this.scores,
    required this.state,
    this.fromName,
    this.fromPhotoPath,
    this.text,
    this.revealAt,
    this.publishedAt,
    this.isSample = false,
  });

  final String id;
  final String orderId;
  final String fromUid;

  /// Null when the writer deleted their account.
  final String? fromName;
  final String? fromPhotoPath;

  /// The side of the writer on the order.
  final RequestRole byRole;
  final Map<ReviewScore, int> scores;
  final String? text;
  final ReviewState state;

  /// When it is published even if the other person writes nothing.
  final DateTime? revealAt;
  final DateTime? publishedAt;
  final bool isSample;

  int get overall => scores[ReviewScore.overall] ?? 0;
}

/// What the form sends.
class ReviewDraft {
  const ReviewDraft({required this.scores, this.text});

  final Map<ReviewScore, int> scores;
  final String? text;

  bool get isComplete => ReviewScore.values.every(scores.containsKey);
}

/// Why a review was refused. Screens turn it into Arabic or English.
enum ReviewFailureCode {
  notCompleted,
  closed,
  alreadyReviewed,
  otherUnavailable,
  contactInfo,
  suspended,
  rateLimited,
  network,
  unknown,
}

class ReviewFailure implements Exception {
  const ReviewFailure(this.code);

  final ReviewFailureCode code;

  @override
  String toString() => 'ReviewFailure($code)';
}

/// Maps a callable error to [ReviewFailure]. Pure: unit tested.
ReviewFailure mapReviewCallableError(
  String code,
  String? message,
) => ReviewFailure(switch ((code, message)) {
  ('failed-precondition', 'not-completed') => ReviewFailureCode.notCompleted,
  ('failed-precondition', 'review-closed') => ReviewFailureCode.closed,
  ('failed-precondition', 'other-unavailable') =>
    ReviewFailureCode.otherUnavailable,
  ('already-exists', _) => ReviewFailureCode.alreadyReviewed,
  ('invalid-argument', 'contact-info') => ReviewFailureCode.contactInfo,
  ('permission-denied', 'account-suspended') => ReviewFailureCode.suspended,
  ('resource-exhausted', _) => ReviewFailureCode.rateLimited,
  ('unavailable', _) || ('deadline-exceeded', _) => ReviewFailureCode.network,
  _ => ReviewFailureCode.unknown,
});
