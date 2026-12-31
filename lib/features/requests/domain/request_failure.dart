/// Why a request action failed. Screens turn each code into Arabic or
/// English text. Never shows backend detail.
enum RequestFailureCode {
  /// No phone number on the account yet (Phase 2 decision D3).
  phoneRequired,

  /// This is the user's own trip.
  ownTrip,

  /// The trip ended, was cancelled, or no longer takes requests.
  tripClosed,

  /// Every place on the trip is taken (SPEC 22-E).
  tripFull,

  /// The traveler already declined this customer's request on this trip.
  declinedBefore,

  /// The customer already has an open request on this trip.
  openRequestOnTrip,

  /// The customer has the most open requests allowed (owner decision D1).
  openRequestsLimit,

  /// The trip has the most waiting requests allowed.
  tripWaitingLimit,

  /// The most offers on one request were made (owner decision D1: 10).
  offersLimit,

  /// The offer expired (SPEC 11): it cannot be accepted any more.
  offerExpired,

  /// The other person changed the offer meanwhile: look again.
  offerChanged,

  /// You made this offer: the other person answers it.
  ownOffer,

  /// The request is no longer open.
  notOpen,

  /// The other person is not available (suspended or deleted).
  otherUnavailable,

  /// Text holds a phone number, email, link or social handle.
  contactInfo,

  /// The item is on the list of blocked words (Phase 9).
  itemNotAllowed,

  /// The product link is not allowed.
  badLink,

  /// The photo could not be used.
  photoInvalid,

  /// A form value the backend refused.
  invalidInput,
  rateLimited,
  notFound,
  suspended,

  /// The phone or email belonged to a suspended person (Phase 10, D3).
  blocked,
  signInRequired,
  network,
  unknown,
}

class RequestFailure implements Exception {
  const RequestFailure(this.code);

  final RequestFailureCode code;

  @override
  String toString() => 'RequestFailure($code)';
}

/// Maps a callable error to [RequestFailure]. Pure: unit tested.
RequestFailure mapRequestCallableError(String code, String? message) {
  final RequestFailureCode failure = switch ((code, message)) {
    ('failed-precondition', 'phone-required') =>
      RequestFailureCode.phoneRequired,
    ('failed-precondition', 'own-trip') => RequestFailureCode.ownTrip,
    ('failed-precondition', 'trip-closed') ||
    (
      'failed-precondition',
      'international-disabled',
    ) => RequestFailureCode.tripClosed,
    ('failed-precondition', 'trip-full') => RequestFailureCode.tripFull,
    ('failed-precondition', 'declined-before') =>
      RequestFailureCode.declinedBefore,
    ('failed-precondition', 'offer-expired') => RequestFailureCode.offerExpired,
    ('failed-precondition', 'own-offer') => RequestFailureCode.ownOffer,
    ('failed-precondition', 'not-open') ||
    ('failed-precondition', 'not-cancellable') => RequestFailureCode.notOpen,
    ('failed-precondition', 'other-unavailable') =>
      RequestFailureCode.otherUnavailable,
    ('failed-precondition', 'photo-missing') => RequestFailureCode.photoInvalid,
    ('failed-precondition', 'profile-required') ||
    ('unauthenticated', _) => RequestFailureCode.signInRequired,
    ('already-exists', _) => RequestFailureCode.openRequestOnTrip,
    ('resource-exhausted', 'open-requests-limit') =>
      RequestFailureCode.openRequestsLimit,
    ('resource-exhausted', 'trip-waiting-limit') =>
      RequestFailureCode.tripWaitingLimit,
    ('resource-exhausted', 'offers-limit') => RequestFailureCode.offersLimit,
    ('resource-exhausted', _) => RequestFailureCode.rateLimited,
    ('aborted', _) => RequestFailureCode.offerChanged,
    ('invalid-argument', 'contact-info') => RequestFailureCode.contactInfo,
    ('invalid-argument', 'item-not-allowed') =>
      RequestFailureCode.itemNotAllowed,
    ('invalid-argument', 'invalid-productUrl') => RequestFailureCode.badLink,
    ('invalid-argument', 'invalid-photo') => RequestFailureCode.photoInvalid,
    ('invalid-argument', _) => RequestFailureCode.invalidInput,
    ('not-found', _) => RequestFailureCode.notFound,
    ('permission-denied', 'account-suspended') => RequestFailureCode.suspended,
    ('permission-denied', 'account-blocked') => RequestFailureCode.blocked,
    ('permission-denied', _) => RequestFailureCode.notOpen,
    ('unavailable', _) ||
    ('deadline-exceeded', _) => RequestFailureCode.network,
    _ => RequestFailureCode.unknown,
  };
  return RequestFailure(failure);
}
