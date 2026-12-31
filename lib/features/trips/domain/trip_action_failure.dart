/// Why a trip action (publish, edit, cancel, mark as done) failed. Screens
/// turn each code into Arabic or English text. Never shows backend detail.
enum TripActionFailureCode {
  /// No phone number on the account yet (Phase 2 decision D3).
  phoneRequired,

  /// Already the most open trips allowed (owner decision D1: 5).
  openTripsLimit,

  /// Too many actions in a short time.
  rateLimited,

  /// The trip can no longer be edited (it started, ended or was cancelled).
  notEditable,

  /// Someone's request is accepted: the trip is protected (SPEC 8).
  hasCommitments,

  /// The trip has an order with a bought item (Phase 7): it cannot be
  /// cancelled.
  hasPurchasedOrders,

  /// The trip cannot be cancelled or marked as done now.
  notAllowedNow,

  /// Notes hold a phone number, email, link or social handle.
  contactInfo,

  /// Notes hold a blocked word (Phase 9).
  itemNotAllowed,

  /// The place is no longer in the list.
  placeNotFound,

  /// A form value the backend refused (for example a time now in the past).
  invalidInput,

  /// International trips are turned off (SPEC 20).
  internationalDisabled,

  notFound,
  suspended,

  /// The phone or email belonged to a suspended person (Phase 10, D3).
  blocked,
  signInRequired,
  network,
  unknown,
}

class TripActionFailure implements Exception {
  const TripActionFailure(this.code, [this.detail]);

  final TripActionFailureCode code;

  /// Backend field name for [TripActionFailureCode.invalidInput], when
  /// known (for example `departureAt`). The wizard jumps to that step.
  final String? detail;

  @override
  String toString() =>
      'TripActionFailure($code${detail == null ? '' : ', $detail'})';
}
