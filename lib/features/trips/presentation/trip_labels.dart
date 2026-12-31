import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../domain/trip_enums.dart';
import '../domain/trip_action_failure.dart';
import '../domain/trip_validator.dart';

/// Maps trip enums to localized labels and icons.
extension TripCategoryLabel on TripCategory {
  String label(AppLocalizations l10n) => switch (this) {
    TripCategory.malls => l10n.categoryMalls,
    TripCategory.coffee => l10n.categoryCoffee,
    TripCategory.restaurants => l10n.categoryRestaurants,
    TripCategory.supermarkets => l10n.categorySupermarkets,
    TripCategory.electronics => l10n.categoryElectronics,
    TripCategory.pharmacies => l10n.categoryPharmacies,
    TripCategory.cinema => l10n.categoryCinema,
    TripCategory.travel => l10n.categoryTravel,
    TripCategory.other => l10n.categoryOther,
  };

  IconData get icon => switch (this) {
    TripCategory.malls => Icons.local_mall_outlined,
    TripCategory.coffee => Icons.local_cafe_outlined,
    TripCategory.restaurants => Icons.restaurant_outlined,
    TripCategory.supermarkets => Icons.shopping_cart_outlined,
    TripCategory.electronics => Icons.devices_other_outlined,
    TripCategory.pharmacies => Icons.local_pharmacy_outlined,
    TripCategory.cinema => Icons.movie_outlined,
    TripCategory.travel => Icons.flight_takeoff_outlined,
    TripCategory.other => Icons.place_outlined,
  };
}

extension DeliveryMethodLabel on DeliveryMethod {
  String label(AppLocalizations l10n) => switch (this) {
    DeliveryMethod.meetPublic => l10n.deliveryMeetPublic,
    DeliveryMethod.deliverToCustomer => l10n.deliveryToCustomer,
    DeliveryMethod.arrangePickup => l10n.deliveryPickup,
  };

  IconData get icon => switch (this) {
    DeliveryMethod.meetPublic => Icons.storefront_outlined,
    DeliveryMethod.deliverToCustomer => Icons.delivery_dining_outlined,
    DeliveryMethod.arrangePickup => Icons.handshake_outlined,
  };
}

extension TripValidationErrorMessage on TripValidationError {
  String message(AppLocalizations l10n) => switch (this) {
    TripValidationError.destinationRequired => l10n.errorDestinationRequired,
    TripValidationError.categoryRequired => l10n.errorCategoryRequired,
    TripValidationError.departureRequired => l10n.errorDepartureRequired,
    TripValidationError.departureInPast => l10n.errorDepartureInPast,
    TripValidationError.departureTooFar => l10n.errorDepartureTooFar(
      TripLimits.maxDaysAhead,
    ),
    TripValidationError.tripTooLong => l10n.errorTripTooLong(
      TripLimits.maxTripDays,
    ),
    TripValidationError.returnRequired => l10n.errorReturnRequired,
    TripValidationError.returnBeforeDeparture =>
      l10n.errorReturnBeforeDeparture,
    TripValidationError.startAreaRequired => l10n.errorStartAreaRequired,
    TripValidationError.deliveryRequired => l10n.errorDeliveryRequired,
    TripValidationError.maxRequestsOutOfRange => l10n.errorMaxRequestsRange(
      TripLimits.minRequests,
      TripLimits.maxRequests,
    ),
    TripValidationError.maxWeightInvalid => l10n.errorMaxKgInvalid(
      TripLimits.minWeightKg,
      TripLimits.maxWeightKg,
    ),
    TripValidationError.feeRequired => l10n.errorFeeRequired,
    TripValidationError.feeInvalid => l10n.errorFeeInvalid(
      TripLimits.minFeeQar,
      TripLimits.maxFeeQar,
    ),
    TripValidationError.notesTooLong => l10n.errorNotesTooLong(
      TripLimits.maxNotesLength,
    ),
  };
}

/// Categories shown in the UI. Travel stays visible for domestic trips
/// between cities; international trips are off by feature flag.
abstract final class TripCategoryValues {
  static const List<TripCategory> visible = TripCategory.values;
}

extension TripStatusLabel on TripStatus {
  String label(AppLocalizations l10n) => switch (this) {
    TripStatus.draft => l10n.tripStatusDraft,
    TripStatus.published => l10n.tripStatusPublished,
    TripStatus.active => l10n.tripStatusActive,
    TripStatus.completed => l10n.tripStatusCompleted,
    TripStatus.cancelled => l10n.tripStatusCancelled,
    TripStatus.expired => l10n.tripStatusExpired,
  };

  IconData get icon => switch (this) {
    TripStatus.draft => Icons.edit_note,
    TripStatus.published => Icons.campaign_outlined,
    TripStatus.active => Icons.directions_walk,
    TripStatus.completed => Icons.check_circle_outline,
    TripStatus.cancelled => Icons.cancel_outlined,
    TripStatus.expired => Icons.history,
  };

  /// Still open: can be requested, edited or cancelled.
  bool get isOpen => this == TripStatus.published || this == TripStatus.active;
}

extension TripActionFailureMessage on TripActionFailure {
  String message(AppLocalizations l10n) => switch (code) {
    TripActionFailureCode.phoneRequired => l10n.tripActionPhoneRequired,
    TripActionFailureCode.openTripsLimit => l10n.tripActionOpenLimit(
      TripLimits.maxOpenTrips,
    ),
    TripActionFailureCode.rateLimited => l10n.tripActionRateLimited,
    TripActionFailureCode.notEditable => l10n.tripActionNotEditable,
    TripActionFailureCode.hasCommitments => l10n.tripActionHasCommitments,
    TripActionFailureCode.hasPurchasedOrders =>
      l10n.tripActionHasPurchasedOrders,
    TripActionFailureCode.notAllowedNow => l10n.tripActionNotAllowedNow,
    TripActionFailureCode.contactInfo => l10n.tripActionContactInfo,
    TripActionFailureCode.itemNotAllowed => l10n.itemNotAllowed,
    TripActionFailureCode.placeNotFound => l10n.tripActionPlaceNotFound,
    TripActionFailureCode.invalidInput => l10n.tripActionInvalid,
    TripActionFailureCode.internationalDisabled => l10n.tripActionInternational,
    TripActionFailureCode.notFound => l10n.tripActionNotFound,
    TripActionFailureCode.suspended => l10n.tripActionSuspended,
    TripActionFailureCode.blocked => l10n.accountBlocked,
    TripActionFailureCode.signInRequired => l10n.tripActionSignIn,
    TripActionFailureCode.network => l10n.tripActionNetwork,
    TripActionFailureCode.unknown => l10n.tripActionUnknown,
  };
}
