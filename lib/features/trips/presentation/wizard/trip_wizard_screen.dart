import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/routing/app_routes.dart';
import '../../application/trip_wizard_controller.dart';
import '../../domain/trip.dart';
import '../../domain/trip_validator.dart';
import 'wizard_steps.dart';

/// "I'm Going" trip wizard: 10 steps (SPEC section 8).
/// Phase 1 publishes to the in-memory MOCK repository.
class TripWizardScreen extends ConsumerWidget {
  const TripWizardScreen({super.key});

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
      try {
        final Trip? trip = await controller.publish();
        if (trip == null || !context.mounted) return;
        messenger.showSnackBar(SnackBar(content: Text(l10n.publishSuccess)));
        // Newest first, so the user sees their trip at the top.
        context.go(AppRoutes.tripsWith(<String, String>{'sort': 'newest'}));
      } on Object {
        messenger.showSnackBar(SnackBar(content: Text(l10n.publishError)));
      }
    }

    return PopScope(
      canPop: state.isFirst && state.draft.destination == null,
      onPopInvokedWithResult: (bool didPop, Object? _) {
        if (didPop || state.isPublishing) return;
        if (state.isFirst) {
          _close(context, state); // asks before discarding the draft
        } else {
          controller.back();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: l10n.wizardClose,
            icon: const Icon(Icons.close),
            onPressed: () => _close(context, state),
          ),
          title: Text(l10n.wizardTitle),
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
                                state.isLast
                                    ? l10n.wizardPublish
                                    : l10n.wizardNext,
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

  /// Asks before throwing away a started draft.
  Future<void> _close(BuildContext context, TripWizardState state) async {
    if (state.isPublishing) return;
    final bool started = state.draft.destination != null || !state.isFirst;
    if (!started) {
      context.pop();
      return;
    }
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool? discard = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text(l10n.discardTitle),
        content: Text(l10n.discardBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.keepEditing),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.discardConfirm),
          ),
        ],
      ),
    );
    if ((discard ?? false) && context.mounted) context.pop();
  }
}
