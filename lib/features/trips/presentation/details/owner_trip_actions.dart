import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/routing/app_routes.dart';
import '../../application/trip_actions.dart';
import '../../domain/trip.dart';
import '../../domain/trip_action_failure.dart';
import '../../domain/trip_enums.dart';
import '../trip_labels.dart';

/// What the traveler may do with their own trip now. Mirrors the backend
/// state table (functions/src/trips.ts); the backend decides in the end.
class OwnerTripOptions {
  OwnerTripOptions(Trip trip, DateTime now)
    : canEdit =
          trip.status == TripStatus.published &&
          trip.acceptedRequests == 0 &&
          trip.departureAt.isAfter(now),
      canComplete =
          trip.status == TripStatus.active ||
          (trip.status == TripStatus.published &&
              !trip.departureAt.isAfter(now)),
      canCancel = trip.status.isOpen;

  final bool canEdit;
  final bool canComplete;
  final bool canCancel;

  bool get any => canEdit || canComplete || canCancel;
}

/// Edit, cancel and "mark as done" for the traveler's own trip (Phase 4).
/// Cancel and done ask first. Every change goes through a callable.
class OwnerTripActions extends ConsumerStatefulWidget {
  const OwnerTripActions({required this.trip, required this.now, super.key});

  final Trip trip;
  final DateTime now;

  @override
  ConsumerState<OwnerTripActions> createState() => _OwnerTripActionsState();
}

class _OwnerTripActionsState extends ConsumerState<OwnerTripActions> {
  bool _busy = false;

  Future<bool> _confirm({
    required String title,
    required String body,
    required String yes,
    required String no,
    bool destructive = false,
  }) async {
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        final ColorScheme colors = Theme.of(context).colorScheme;
        return AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(no),
            ),
            FilledButton(
              style: destructive
                  ? FilledButton.styleFrom(
                      backgroundColor: colors.error,
                      foregroundColor: colors.onError,
                    )
                  : null,
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(yes),
            ),
          ],
        );
      },
    );
    return ok ?? false;
  }

  Future<void> _run(
    Future<void> Function(TripActions actions) action,
    String done,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    // Read before the call: the screen may close while it runs.
    final TripActions actions = ref.read(tripActionsProvider);
    setState(() => _busy = true);
    try {
      await action(actions);
      messenger.showSnackBar(SnackBar(content: Text(done)));
    } on TripActionFailure catch (f) {
      messenger.showSnackBar(SnackBar(content: Text(f.message(l10n))));
    } on Object {
      messenger.showSnackBar(SnackBar(content: Text(l10n.tripActionUnknown)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _cancel() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    if (!await _confirm(
      title: l10n.tripCancelConfirmTitle,
      body: l10n.tripCancelConfirmBody,
      yes: l10n.tripCancel,
      no: l10n.tripCancelKeep,
      destructive: true,
    )) {
      return;
    }
    // The screen can close while the dialog is open (sign-out, deep link).
    if (!mounted) return;
    await _run((TripActions a) => a.cancel(widget.trip.id), l10n.tripCancelled);
  }

  Future<void> _complete() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    if (!await _confirm(
      title: l10n.tripMarkDoneConfirmTitle,
      body: l10n.tripMarkDoneConfirmBody,
      yes: l10n.tripMarkDone,
      no: l10n.notNow,
    )) {
      return;
    }
    if (!mounted) return;
    await _run(
      (TripActions a) => a.complete(widget.trip.id),
      l10n.tripMarkedDone,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final OwnerTripOptions options = OwnerTripOptions(widget.trip, widget.now);
    if (!options.any) {
      return FilledButton(
        onPressed: null,
        child: Text(widget.trip.status.label(l10n)),
      );
    }
    if (_busy) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Semantics(
            label: l10n.loading,
            liveRegion: true,
            child: const CircularProgressIndicator(),
          ),
        ),
      );
    }
    // Wrap, not Row: survives large text and long Arabic labels.
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: <Widget>[
        if (options.canEdit)
          FilledButton.icon(
            icon: const Icon(Icons.edit_outlined),
            label: Text(l10n.tripEdit),
            onPressed: () => context.go(AppRoutes.tripEdit(widget.trip.id)),
          ),
        if (options.canComplete)
          FilledButton.tonalIcon(
            icon: const Icon(Icons.check_circle_outline),
            label: Text(l10n.tripMarkDone),
            onPressed: _complete,
          ),
        if (options.canCancel)
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
              side: BorderSide(color: Theme.of(context).colorScheme.error),
            ),
            icon: const Icon(Icons.cancel_outlined),
            label: Text(l10n.tripCancel),
            onPressed: _cancel,
          ),
      ],
    );
  }
}
