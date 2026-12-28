import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/config/clock_provider.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../authentication/application/auth_providers.dart';
import '../../../authentication/domain/auth_user.dart';
import '../../../notifications/presentation/app_notifications.dart';
import '../../application/trip_wizard_controller.dart';
import '../../application/trips_providers.dart';
import '../../domain/place.dart';
import '../../domain/trip.dart';
import '../../domain/trip_action_failure.dart';
import '../../domain/trip_draft.dart';
import '../../domain/trip_validator.dart';
import '../details/owner_trip_actions.dart';
import '../trip_labels.dart';
import 'wizard_steps.dart';

/// "I'm Going" trip wizard: 10 steps (SPEC section 8). Publishes through
/// the `publishTrip` callable (Phase 4). With [editTripId] it edits one of
/// the user's own published trips through `updateTrip`.
class TripWizardScreen extends ConsumerWidget {
  const TripWizardScreen({this.editTripId, super.key});

  final String? editTripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String? id = editTripId;
    if (id != null) return _EditGate(tripId: id);
    final bool hasPhone = ref.watch(
      authStateProvider.select(
        (AsyncValue<AuthUser?> a) => a.value?.hasPhone ?? false,
      ),
    );
    // Phase 2 decision D3: a phone number before the first trip. The
    // backend checks it too (publishTrip refuses without one).
    if (!hasPhone) return const _PhoneNeeded();
    return const _NewTripGate();
  }
}

/// Loads the places and areas, then offers a draft saved on this phone.
class _NewTripGate extends ConsumerStatefulWidget {
  const _NewTripGate();

  @override
  ConsumerState<_NewTripGate> createState() => _NewTripGateState();
}

class _NewTripGateState extends ConsumerState<_NewTripGate> {
  bool _askedAboutDraft = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _offerDraft());
  }

  Future<void> _offerDraft() async {
    if (_askedAboutDraft || !mounted) return;
    _askedAboutDraft = true;
    final TripWizardController controller = ref.read(
      tripWizardControllerProvider.notifier,
    );
    final List<Place> places;
    final List<Area> areas;
    try {
      places = await ref.read(placesProvider.future);
      areas = await ref.read(areasProvider.future);
    } on Object {
      return; // the steps show their own error states
    }
    if (!mounted) return;
    final TripDraft? saved = controller.savedDraft(
      places: places,
      areas: areas,
    );
    if (saved == null) return;
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool? resume = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) => AlertDialog(
        title: Text(l10n.draftResumeTitle),
        content: Text(l10n.draftResumeBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.draftResumeStartOver),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.draftResumeContinue),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (resume ?? false) {
      controller.restoreDraft(saved);
    } else {
      await controller.discardDraft();
    }
  }

  @override
  Widget build(BuildContext context) => const _Wizard();
}

/// Loads the user's own trip by id (works from a deep link), checks it can
/// still be edited, then opens the wizard on the review step. Anyone else's
/// trip, or a missing one, goes back to the trip details: no loop.
class _EditGate extends ConsumerStatefulWidget {
  const _EditGate({required this.tripId});

  final String tripId;

  @override
  ConsumerState<_EditGate> createState() => _EditGateState();
}

class _EditGateState extends ConsumerState<_EditGate> {
  bool _started = false;
  bool _ready = false;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<Trip?> trip = ref.watch(myTripProvider(widget.tripId));
    // Keeps the (auto-dispose) wizard state alive between startEdit and the
    // first frame of the wizard.
    ref.watch(
      tripWizardControllerProvider.select(
        (TripWizardState s) => s.editingTripId,
      ),
    );
    Widget message(String text) => Scaffold(
      appBar: AppBar(title: Text(l10n.wizardEditTitle)),
      body: EmptyView(
        icon: Icons.edit_off_outlined,
        title: text,
        action: OutlinedButton(
          onPressed: () => context.go(AppRoutes.tripDetails(widget.tripId)),
          child: Text(l10n.backToTrip),
        ),
      ),
    );
    return switch (trip) {
      // Same rule as the Edit button: published, not started, no accepted
      // requests. A deep link to any other trip shows a message.
      AsyncData(value: final Trip t)
          when OwnerTripOptions(t, ref.read(clockProvider)()).canEdit =>
        Builder(
          builder: (BuildContext context) {
            if (!_started) {
              _started = true;
              // After this frame: a provider cannot change during build.
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted) return;
                ref.read(tripWizardControllerProvider.notifier).startEdit(t);
                setState(() => _ready = true);
              });
            }
            if (!_ready) {
              return Scaffold(
                appBar: AppBar(title: Text(l10n.wizardEditTitle)),
                body: const LoadingView(),
              );
            }
            return const _Wizard();
          },
        ),
      AsyncData(value: final Trip _) => message(l10n.editNotPossible),
      AsyncData() => message(l10n.tripNotFound),
      AsyncError() => Scaffold(
        appBar: AppBar(title: Text(l10n.wizardEditTitle)),
        body: ErrorView(
          onRetry: () => ref.invalidate(myTripProvider(widget.tripId)),
        ),
      ),
      _ => Scaffold(
        appBar: AppBar(title: Text(l10n.wizardEditTitle)),
        body: const LoadingView(),
      ),
    };
  }
}

class _PhoneNeeded extends StatelessWidget {
  const _PhoneNeeded();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: l10n.wizardClose,
          icon: const Icon(Icons.close),
          onPressed: () => _leaveWizard(context),
        ),
        title: Text(l10n.wizardTitle),
      ),
      body: EmptyView(
        icon: Icons.phone_android_outlined,
        title: l10n.phoneNeededTitle,
        message: l10n.phoneNeededBody,
        action: FilledButton(
          onPressed: () => context.push(AppRoutes.addPhone),
          child: Text(l10n.phoneNeededAction),
        ),
      ),
    );
  }
}

class _Wizard extends ConsumerWidget {
  const _Wizard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final TripWizardState state = ref.watch(tripWizardControllerProvider);
    final TripWizardController controller = ref.read(
      tripWizardControllerProvider.notifier,
    );
    final List<TripValidationError> errors = state.showErrors
        ? controller.currentErrors
        : const <TripValidationError>[];

    Future<void> publish() async {
      final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
      final bool editing = state.isEditing;
      try {
        final String? id = await controller.publish();
        if (id == null || !context.mounted) return;
        messenger.showSnackBar(
          SnackBar(
            content: Text(editing ? l10n.tripUpdated : l10n.publishSuccess),
          ),
        );
        context.go(AppRoutes.tripDetails(id));
        if (!editing) ref.read(pushAskProvider.notifier).ask();
      } on TripActionFailure catch (f) {
        messenger.showSnackBar(SnackBar(content: Text(f.message(l10n))));
      } on Object {
        messenger.showSnackBar(SnackBar(content: Text(l10n.publishError)));
      }
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? _) {
        if (didPop || state.isPublishing) return;
        if (state.isFirst || state.isEditing) {
          _close(context, ref, state);
        } else {
          controller.back();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: l10n.wizardClose,
            icon: const Icon(Icons.close),
            onPressed: () => _close(context, ref, state),
          ),
          title: Text(
            state.isEditing ? l10n.wizardEditTitle : l10n.wizardTitle,
          ),
          bottom: PreferredSize(
            // Grows with the user's text size setting.
            preferredSize: Size.fromHeight(
              MediaQuery.textScalerOf(context).scale(20) + 16,
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    l10n.wizardStepOf(
                      state.stepNumber,
                      TripWizardState.totalSteps,
                    ),
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                  const SizedBox(height: 4),
                  LinearProgressIndicator(
                    value: state.stepNumber / TripWizardState.totalSteps,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ],
              ),
            ),
          ),
        ),
        body: SafeArea(
          child: Column(
            children: <Widget>[
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: KeyedSubtree(
                    key: ValueKey<TripWizardStep>(state.step),
                    child: WizardStepBody(step: state.step, errors: errors),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: <Widget>[
                    if (!state.isFirst) ...<Widget>[
                      Expanded(
                        child: OutlinedButton(
                          onPressed: state.isPublishing
                              ? null
                              : controller.back,
                          child: Text(l10n.wizardBack),
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      flex: 2,
                      child: FilledButton(
                        key: const Key('wizard-primary'),
                        onPressed: state.isPublishing
                            ? null
                            : state.isLast
                            ? publish
                            : controller.next,
                        child: state.isPublishing
                            ? const SizedBox.square(
                                dimension: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(
                                !state.isLast
                                    ? l10n.wizardNext
                                    : state.isEditing
                                    ? l10n.wizardSaveChanges
                                    : l10n.wizardPublish,
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Leaving the wizard. A started new trip can be kept on this phone for
  /// later (D4) or thrown away; unsaved edits ask first.
  Future<void> _close(
    BuildContext context,
    WidgetRef ref,
    TripWizardState state,
  ) async {
    if (state.isPublishing) return;
    final TripWizardController controller = ref.read(
      tripWizardControllerProvider.notifier,
    );
    final AppLocalizations l10n = AppLocalizations.of(context);
    void leave() {
      if (state.isEditing) {
        context.go(AppRoutes.tripDetails(state.editingTripId!));
      } else {
        _leaveWizard(context);
      }
    }

    final bool started = state.draft.destination != null || !state.isFirst;
    if (!started && !state.isEditing) {
      leave();
      return;
    }
    final String? choice = await showDialog<String>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text(
          state.isEditing ? l10n.editDiscardTitle : l10n.discardTitle,
        ),
        content: Text(
          state.isEditing ? l10n.editDiscardBody : l10n.discardBody,
        ),
        actions: <Widget>[
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.of(context).pop('discard'),
            child: Text(l10n.discardConfirm),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop('keep'),
            child: Text(l10n.keepEditing),
          ),
          if (!state.isEditing)
            FilledButton(
              onPressed: () => Navigator.of(context).pop('save'),
              child: Text(l10n.draftSaveForLater),
            ),
        ],
      ),
    );
    try {
      if (choice == 'save') await controller.saveDraft();
      if (choice == 'discard' && !state.isEditing) {
        await controller.discardDraft();
      }
    } on Object {
      // Phone storage failed: leave anyway, the draft only lives on the
      // phone and is not worth trapping the user in the wizard.
    }
    if ((choice == 'save' || choice == 'discard') && context.mounted) leave();
  }
}

/// Closes the wizard. Opened from a deep link there is nothing to pop, so it
/// goes to the Post tab instead.
void _leaveWizard(BuildContext context) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go(AppRoutes.postTrip);
  }
}
