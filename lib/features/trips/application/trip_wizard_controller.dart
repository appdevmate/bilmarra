import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/clock_provider.dart';
import '../../profile/application/profile_providers.dart';
import '../domain/place.dart';
import '../domain/trip.dart';
import '../domain/trip_action_failure.dart';
import '../domain/trip_draft.dart';
import '../domain/trip_enums.dart';
import '../domain/trip_validator.dart';
import '../data/trip_draft_store.dart';
import 'trip_actions.dart';
import 'trips_providers.dart';

class TripWizardState {
  const TripWizardState({
    this.draft = const TripDraft(),
    this.step = TripWizardStep.destination,
    this.showErrors = false,
    this.isPublishing = false,
    this.editingTripId,
  });

  final TripDraft draft;
  final TripWizardStep step;

  /// Errors show only after the user tries to go on.
  final bool showErrors;
  final bool isPublishing;

  /// Set when the wizard edits an existing trip (Phase 4) instead of
  /// creating one.
  final String? editingTripId;

  bool get isEditing => editingTripId != null;
  int get stepNumber => step.index + 1;
  static int get totalSteps => TripWizardStep.values.length;
  bool get isFirst => step.index == 0;
  bool get isLast => step == TripWizardStep.review;

  TripWizardState copyWith({
    TripDraft? draft,
    TripWizardStep? step,
    bool? showErrors,
    bool? isPublishing,
    String? editingTripId,
  }) => TripWizardState(
    draft: draft ?? this.draft,
    step: step ?? this.step,
    showErrors: showErrors ?? this.showErrors,
    isPublishing: isPublishing ?? this.isPublishing,
    editingTripId: editingTripId ?? this.editingTripId,
  );
}

/// The draft of an existing trip, for editing. Pure: unit tested.
TripDraft draftFromTrip(Trip trip) => TripDraft(
  destination: trip.destination,
  category: trip.category,
  departureAt: trip.departureAt,
  expectedReturnAt: trip.expectedReturnAt,
  startArea: trip.startArea,
  deliveryMethods: Set<DeliveryMethod>.of(trip.deliveryMethods),
  maxRequests: trip.capacity.maxRequests,
  smallItemsOnly: trip.capacity.smallItemsOnly,
  noFragile: trip.capacity.noFragile,
  maxWeightKgText: trip.capacity.maxWeightKg?.toString() ?? '',
  minServiceFeeText: trip.minServiceFeeQar.toString(),
  notes: trip.notes ?? '',
);

/// Which wizard step a backend field belongs to (an invalid-argument
/// error opens that step).
TripWizardStep? stepForField(String? field) => switch (field) {
  'placeId' => TripWizardStep.destination,
  'category' => TripWizardStep.category,
  'departureAt' => TripWizardStep.departure,
  'expectedReturnAt' => TripWizardStep.expectedReturn,
  'startAreaId' => TripWizardStep.startArea,
  'deliveryMethods' => TripWizardStep.delivery,
  'capacity' || 'maxRequests' || 'maxWeightKg' => TripWizardStep.capacity,
  'minServiceFeeQar' => TripWizardStep.fee,
  'notes' => TripWizardStep.notes,
  _ => null,
};

/// Drives the "I'm Going" wizard. One instance per open wizard screen.
///
/// A new trip's draft is kept on this device while the user works on it
/// (owner decision D4): saved at each step, cleared after publishing or
/// when the user discards it. Editing never saves a draft.
class TripWizardController extends Notifier<TripWizardState> {
  static const TripValidator _validator = TripValidator();

  @override
  TripWizardState build() => const TripWizardState();

  DateTime get _now => ref.read(clockProvider)();
  String? get _uid => ref.read(currentUidProvider);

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

  /// Opens an existing trip for editing, on the review step (every value
  /// filled in; tap a row to change it).
  void startEdit(Trip trip) {
    state = TripWizardState(
      draft: draftFromTrip(trip),
      step: TripWizardStep.review,
      editingTripId: trip.id,
    );
  }

  /// Continues a draft saved on this device.
  void restoreDraft(TripDraft draft) {
    state = TripWizardState(draft: draft);
  }

  /// The draft saved on this device for the signed-in user, if any.
  /// Places and areas must be loaded first.
  TripDraft? savedDraft({
    required List<Place> places,
    required List<Area> areas,
  }) {
    final String? uid = _uid;
    if (uid == null) return null;
    return ref
        .read(tripDraftStoreProvider)
        .load(uid, places: places, areas: areas);
  }

  /// Saves a started new trip on this device (D4). No-op when editing.
  Future<void> saveDraft() async {
    final String? uid = _uid;
    if (uid == null || state.isEditing) return;
    await ref.read(tripDraftStoreProvider).save(uid, state.draft);
  }

  Future<void> discardDraft() async {
    final String? uid = _uid;
    if (uid == null) return;
    await ref.read(tripDraftStoreProvider).clear(uid);
  }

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
    unawaited(saveDraft().catchError((Object _) {}));
    return true;
  }

  void back() {
    if (state.isFirst) return;
    state = state.copyWith(
      step: TripWizardStep.values[state.step.index - 1],
      showErrors: false,
    );
  }

  /// Jumps to a step (from a review row).
  void goToStep(TripWizardStep step) {
    state = state.copyWith(step: step, showErrors: false);
  }

  /// Publishes a new trip, or saves the edited one, through the backend.
  /// Returns the trip id, or null if local checks fail (it jumps to the bad
  /// step). Throws [TripActionFailure]; an invalid field opens its step.
  Future<String?> publish() async {
    if (state.isPublishing) return null;
    final TripWizardStep? bad = _validator.firstInvalidStep(
      state.draft,
      now: _now,
    );
    if (bad != null) {
      state = state.copyWith(step: bad, showErrors: true);
      return null;
    }
    state = state.copyWith(isPublishing: true);
    // Read everything needed before the call: this provider is auto-dispose
    // and can be gone when the call returns (for example after sign-out).
    final repo = ref.read(myTripsRepositoryProvider);
    final TripActions actions = ref.read(tripActionsProvider);
    final TripDraftStore store = ref.read(tripDraftStoreProvider);
    final String? uid = _uid;
    final String? editing = state.editingTripId;
    try {
      final String id;
      if (editing != null) {
        await repo.update(editing, state.draft);
        id = editing;
      } else {
        id = await repo.publish(state.draft);
      }
      // The trip is saved. Clean-up must never turn this into an error, or
      // the user would publish the same trip again.
      if (editing == null && uid != null) {
        try {
          await store.clear(uid);
        } on Object {
          // An old draft left on the phone is harmless.
        }
      }
      actions.refresh(id);
      return id;
    } on TripActionFailure catch (f) {
      final TripWizardStep? step = switch (f.code) {
        TripActionFailureCode.contactInfo => TripWizardStep.notes,
        TripActionFailureCode.placeNotFound => TripWizardStep.destination,
        TripActionFailureCode.invalidInput => stepForField(f.detail),
        _ => null,
      };
      if (step != null && ref.mounted) {
        state = state.copyWith(step: step, showErrors: true);
      }
      rethrow;
    } finally {
      if (ref.mounted) state = state.copyWith(isPublishing: false);
    }
  }
}

final tripWizardControllerProvider =
    NotifierProvider.autoDispose<TripWizardController, TripWizardState>(
      TripWizardController.new,
    );
