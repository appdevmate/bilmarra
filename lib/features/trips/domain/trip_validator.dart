import 'trip_draft.dart';

/// The 10 wizard steps, in order (SPEC section 8).
enum TripWizardStep {
  destination,
  category,
  departure,
  expectedReturn,
  startArea,
  delivery,
  capacity,
  fee,
  notes,
  review,
}

/// A validation problem. The UI maps each one to an ARB message.
enum TripValidationError {
  destinationRequired,
  categoryRequired,
  departureRequired,
  departureInPast,
  returnRequired,
  returnBeforeDeparture,
  startAreaRequired,
  deliveryRequired,
  maxRequestsOutOfRange,
  maxWeightInvalid,
  feeRequired,
  feeInvalid,
  notesTooLong,
}

/// Input limits for the trip form.
///
/// Proposal (owner to confirm): these are sanity limits for form input,
/// not business rules. The backend re-checks them from Phase 4.
abstract final class TripLimits {
  static const int minRequests = 1;
  static const int maxRequests = 10;
  static const int minWeightKg = 1;
  static const int maxWeightKg = 50;
  static const int minFeeQar = 0;
  static const int maxFeeQar = 1000;
  static const int maxNotesLength = 300;
}

/// Pure validation for the trip wizard. No Flutter imports: unit tested.
class TripValidator {
  const TripValidator();

  /// Errors for one step. Empty list means the step is valid.
  List<TripValidationError> validateStep(
    TripWizardStep step,
    TripDraft draft, {
    required DateTime now,
  }) {
    switch (step) {
      case TripWizardStep.destination:
        return <TripValidationError>[
          if (draft.destination == null)
            TripValidationError.destinationRequired,
        ];
      case TripWizardStep.category:
        return <TripValidationError>[
          if (draft.category == null) TripValidationError.categoryRequired,
        ];
      case TripWizardStep.departure:
        final DateTime? dep = draft.departureAt;
        if (dep == null) {
          return <TripValidationError>[TripValidationError.departureRequired];
        }
        return <TripValidationError>[
          if (!dep.isAfter(now)) TripValidationError.departureInPast,
        ];
      case TripWizardStep.expectedReturn:
        final DateTime? ret = draft.expectedReturnAt;
        final DateTime? dep = draft.departureAt;
        if (ret == null) {
          return <TripValidationError>[TripValidationError.returnRequired];
        }
        return <TripValidationError>[
          if (dep != null && !ret.isAfter(dep))
            TripValidationError.returnBeforeDeparture,
        ];
      case TripWizardStep.startArea:
        return <TripValidationError>[
          if (draft.startArea == null) TripValidationError.startAreaRequired,
        ];
      case TripWizardStep.delivery:
        return <TripValidationError>[
          if (draft.deliveryMethods.isEmpty)
            TripValidationError.deliveryRequired,
        ];
      case TripWizardStep.capacity:
        final String kgText = draft.maxWeightKgText.trim();
        final int? kg = draft.maxWeightKg;
        return <TripValidationError>[
          if (draft.maxRequests < TripLimits.minRequests ||
              draft.maxRequests > TripLimits.maxRequests)
            TripValidationError.maxRequestsOutOfRange,
          if (kgText.isNotEmpty &&
              (kg == null ||
                  kg < TripLimits.minWeightKg ||
                  kg > TripLimits.maxWeightKg))
            TripValidationError.maxWeightInvalid,
        ];
      case TripWizardStep.fee:
        final String text = draft.minServiceFeeText.trim();
        if (text.isEmpty) {
          return <TripValidationError>[TripValidationError.feeRequired];
        }
        final int? fee = draft.minServiceFeeQar;
        return <TripValidationError>[
          if (fee == null ||
              fee < TripLimits.minFeeQar ||
              fee > TripLimits.maxFeeQar)
            TripValidationError.feeInvalid,
        ];
      case TripWizardStep.notes:
        return <TripValidationError>[
          if (draft.notes.trim().length > TripLimits.maxNotesLength)
            TripValidationError.notesTooLong,
        ];
      case TripWizardStep.review:
        return validateAll(draft, now: now);
    }
  }

  /// Errors for every step before review.
  List<TripValidationError> validateAll(
    TripDraft draft, {
    required DateTime now,
  }) {
    return <TripValidationError>[
      for (final TripWizardStep step in TripWizardStep.values)
        if (step != TripWizardStep.review)
          ...validateStep(step, draft, now: now),
    ];
  }

  /// The first step that still has an error, or `null` if all are valid.
  TripWizardStep? firstInvalidStep(TripDraft draft, {required DateTime now}) {
    for (final TripWizardStep step in TripWizardStep.values) {
      if (step == TripWizardStep.review) continue;
      if (validateStep(step, draft, now: now).isNotEmpty) return step;
    }
    return null;
  }
}
