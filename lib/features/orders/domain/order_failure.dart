/// Why an order action failed. Screens turn each code into Arabic or
/// English text. Never shows backend detail.
enum OrderFailureCode {
  /// The order moved on meanwhile: look again (the page is live).
  changed,

  /// This step is not possible now.
  notAllowed,

  /// The time for this step is over.
  late,

  /// The trip was cancelled.
  tripClosed,

  /// More than one hour before the trip starts.
  tripNotStarted,

  /// No meeting point can be set now.
  meetingClosed,

  /// Only the customer types an address, and only after the item is bought.
  addressNotAllowed,

  /// The traveler is not at the meeting point yet.
  notReady,

  /// No more codes for this order.
  codeLocked,

  /// The customer's own text holds the live delivery code.
  codeInText,

  /// The other person already added their side.
  otherAnswered,

  /// This side was already added.
  alreadyAnswered,

  /// This person reported the most problems allowed on this order.
  disputesLimit,
  cannotWithdraw,
  contactInfo,
  invalidInput,
  rateLimited,
  notFound,
  suspended,
  signInRequired,
  network,
  unknown,
}

class OrderFailure implements Exception {
  const OrderFailure(this.code);

  final OrderFailureCode code;

  @override
  String toString() => 'OrderFailure($code)';
}

/// Maps a callable error to [OrderFailure]. Pure: unit tested.
OrderFailure mapOrderCallableError(String code, String? message) {
  final OrderFailureCode failure = switch ((code, message)) {
    ('aborted', _) => OrderFailureCode.changed,
    ('failed-precondition', 'order-late') => OrderFailureCode.late,
    ('failed-precondition', 'trip-closed') => OrderFailureCode.tripClosed,
    ('failed-precondition', 'trip-not-started') =>
      OrderFailureCode.tripNotStarted,
    ('failed-precondition', 'meeting-closed') => OrderFailureCode.meetingClosed,
    ('failed-precondition', 'address-not-allowed') ||
    (
      'failed-precondition',
      'address-too-early',
    ) => OrderFailureCode.addressNotAllowed,
    ('failed-precondition', 'not-ready') => OrderFailureCode.notReady,
    ('failed-precondition', 'other-answered') => OrderFailureCode.otherAnswered,
    ('failed-precondition', 'cannot-withdraw') =>
      OrderFailureCode.cannotWithdraw,
    ('failed-precondition', 'profile-required') ||
    ('unauthenticated', _) => OrderFailureCode.signInRequired,
    ('failed-precondition', _) => OrderFailureCode.notAllowed,
    ('already-exists', _) => OrderFailureCode.alreadyAnswered,
    ('resource-exhausted', 'code-locked') => OrderFailureCode.codeLocked,
    ('resource-exhausted', 'disputes-limit') => OrderFailureCode.disputesLimit,
    ('resource-exhausted', _) => OrderFailureCode.rateLimited,
    ('invalid-argument', 'contact-info') => OrderFailureCode.contactInfo,
    ('invalid-argument', 'code-in-text') => OrderFailureCode.codeInText,
    ('invalid-argument', _) => OrderFailureCode.invalidInput,
    ('not-found', _) => OrderFailureCode.notFound,
    ('permission-denied', 'account-suspended') => OrderFailureCode.suspended,
    ('permission-denied', _) => OrderFailureCode.notAllowed,
    ('unavailable', _) || ('deadline-exceeded', _) => OrderFailureCode.network,
    _ => OrderFailureCode.unknown,
  };
  return OrderFailure(failure);
}
