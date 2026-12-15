import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/clock_provider.dart';
import '../domain/place.dart';
import '../domain/trip.dart';
import '../domain/trip_draft.dart';
import '../domain/trip_enums.dart';
import '../domain/trip_validator.dart';
import 'trip_search_controller.dart';
import 'trips_providers.dart';

class TripWizardState {
  const TripWizardState({
    this.draft = const TripDraft(),
    this.step = TripWizardStep.destination,
    this.showErrors = false,
    this.isPublishing = false,
  });

  final TripDraft draft;
  final TripWizardStep step;

  /// Errors show only after the user tries to go on.
  final bool showErrors;
  final bool isPublishing;

  int get stepNumber => step.index + 1;
  static int get totalSteps => TripWizardStep.values.length;
  bool get isFirst => step.index == 0;
  bool get isLast => step == TripWizardStep.review;

  TripWizardState copyWith({
    TripDraft? draft,
    TripWizardStep? step,
    bool? showErrors,
    bool? isPublishing,
  }) => TripWizardState(
    draft: draft ?? this.draft,
    step: step ?? this.step,
    showErrors: showErrors ?? this.showErrors,
    isPublishing: isPublishing ?? this.isPublishing,
  );
}

/// Drives the "I'm Going" wizard. One instance per open wizard screen.
class TripWizardController extends Notifier<TripWizardState> {
  static const TripValidator _validator = TripValidator();

  @override
  TripWizardState build() => const TripWizardState();

  DateTime get _now => ref.read(clockProvider)();

  List<TripValidationError> get currentErrors =>
      _validator.validateStep(state.step, state.draft, now: _now);

  void _update(TripDraft draft) => state = state.copyWith(draft: draft);

  void setDestination(Place place) => _update(
    state.draft.copyWith(destination: place, category: place.category),
  );
  void setCategory(TripCategory c) =>
      _update(state.draft.copyWith(category: c));
  void setDeparture(DateTime d) =>
      _update(state.draft.copyWith(departureAt: d));
  void setReturn(DateTime d) =>
      _update(state.draft.copyWith(expectedReturnAt: d));
  void setStartArea(Area a) => _update(state.draft.copyWith(startArea: a));

  void toggleDelivery(DeliveryMethod m) {
    final Set<DeliveryMethod> next = Set<DeliveryMethod>.of(
      state.draft.deliveryMethods,
    );
    if (!next.remove(m)) next.add(m);
    _update(state.draft.copyWith(deliveryMethods: next));
  }

  void setMaxRequests(int n) => _update(state.draft.copyWith(maxRequests: n));
  void setSmallItemsOnly(bool v) =>
      _update(state.draft.copyWith(smallItemsOnly: v));
  void setNoFragile(bool v) => _update(state.draft.copyWith(noFragile: v));
  void setMaxWeightText(String v) =>
      _update(state.draft.copyWith(maxWeightKgText: v));
  void setFeeText(String v) =>
      _update(state.draft.copyWith(minServiceFeeText: v));
  void setNotes(String v) => _update(state.draft.copyWith(notes: v));

  /// Goes to the next step if this one is valid. Returns true if it moved.
  bool next() {
    if (currentErrors.isNotEmpty) {
      state = state.copyWith(showErrors: true);
      return false;
    }
    if (state.isLast) return false;
    state = state.copyWith(
      step: TripWizardStep.values[state.step.index + 1],
      showErrors: false,
    );
    return true;
  }

  void back() {
    if (state.isFirst) return;
    state = state.copyWith(
      step: TripWizardStep.values[state.step.index - 1],
      showErrors: false,
    );
  }

  /// Publishes through the repository (MOCK in Phase 1).
  /// Returns the trip, or `null` if checks fail (it jumps to the bad step).
  Future<Trip?> publish() async {
    final TripWizardStep? bad = _validator.firstInvalidStep(
      state.draft,
      now: _now,
    );
    if (bad != null) {
      state = state.copyWith(step: bad, showErrors: true);
      return null;
    }
    state = state.copyWith(isPublishing: true);
    try {
      final Trip trip = await ref
          .read(tripRepositoryProvider)
          .publish(state.draft);
      ref.invalidate(homeTripsProvider);
      ref.invalidate(tripSearchProvider);
      return trip;
    } finally {
      if (ref.mounted) state = state.copyWith(isPublishing: false);
    }
  }
}

final tripWizardControllerProvider =
    NotifierProvider.autoDispose<TripWizardController, TripWizardState>(
      TripWizardController.new,
    );
