import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../domain/trip_enums.dart';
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
