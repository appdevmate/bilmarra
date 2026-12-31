import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/config/clock_provider.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../shared/utils/formatters.dart';
import '../../../profile/application/profile_providers.dart';
import '../../domain/traveler_summary.dart';
import '../../domain/trip.dart';
import '../../domain/trip_enums.dart';
import '../trip_labels.dart';
import '../../../../shared/widgets/screen_image.dart';

/// "Accepting requests" / "Full" / "Closed" (SPEC 22-F).
class AvailabilityChip extends ConsumerWidget {
  const AvailabilityChip({required this.trip, super.key});

  final Trip trip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final TripAvailability a = trip.availability(ref.watch(clockProvider)());
    final (String label, IconData icon, Color bg, Color fg) = switch (a) {
      TripAvailability.accepting => (
        l10n.availabilityAccepting,
        Icons.check_circle_outline,
        scheme.primaryContainer,
        scheme.onPrimaryContainer,
      ),
      TripAvailability.full => (
        l10n.availabilityFull,
        Icons.block,
        scheme.secondaryContainer,
        scheme.onSecondaryContainer,
      ),
      TripAvailability.closed => (
        l10n.availabilityClosed,
        Icons.lock_clock_outlined,
        scheme.surfaceContainerHighest,
        scheme.onSurfaceVariant,
      ),
    };
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 10,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: fg),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// The status of one of your own trips (My trips, details). Published and
/// active trips show [AvailabilityChip] elsewhere; this names the status.
class TripStatusChip extends StatelessWidget {
  const TripStatusChip({required this.status, this.dense = false, super.key});

  final TripStatus status;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final (Color bg, Color fg) = switch (status) {
      TripStatus.published => (
        scheme.primaryContainer,
        scheme.onPrimaryContainer,
      ),
      TripStatus.active => (
        scheme.tertiaryContainer,
        scheme.onTertiaryContainer,
      ),
      TripStatus.completed => (
        scheme.secondaryContainer,
        scheme.onSecondaryContainer,
      ),
      _ => (scheme.surfaceContainerHighest, scheme.onSurfaceVariant),
    };
    return Container(
      padding: EdgeInsetsDirectional.symmetric(
        horizontal: dense ? 8 : 10,
        vertical: dense ? 2 : 4,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(status.icon, size: 14, color: fg),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              status.label(l10n),
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: fg),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// A traveler's photo for signed-in users, initials for guests (profile
/// photos are not public: storage.rules).
class TravelerAvatar extends ConsumerWidget {
  const TravelerAvatar({required this.traveler, this.radius = 20, super.key});

  final TravelerSummary traveler;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final bool signedIn = ref.watch(currentUidProvider) != null;
    final String? path = traveler.photoPath;
    final String? url = signedIn && path != null
        ? ref.watch(photoUrlProvider(path)).value
        : null;
    // The name is always shown next to the avatar: the initial is noise
    // for screen readers.
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: radius,
        backgroundColor: theme.colorScheme.primaryContainer,
        foregroundImage: url == null
            ? null
            : screenImage(context, url, width: radius * 2),
        child: Text(
          traveler.isCurrentUser
              ? l10n.travelerYou.characters.first
              : traveler.initials,
          style: TextStyle(
            color: theme.colorScheme.onPrimaryContainer,
            fontSize: radius * 0.75,
          ),
        ),
      ),
    );
  }
}

/// Trip times. Signed-in users see the exact time; guests see it rounded
/// to the hour with "about" (owner decision D4: screen-only privacy).
abstract final class TripTimes {
  static String departure(
    BuildContext context,
    Trip trip, {
    required bool exact,
  }) => _format(context, trip.departureAt, exact: exact, withDay: true);

  static String returns(
    BuildContext context,
    Trip trip, {
    required bool exact,
  }) => _format(
    context,
    trip.expectedReturnAt,
    exact: exact,
    withDay: !trip.departsOn(trip.expectedReturnAt),
  );

  static String _format(
    BuildContext context,
    DateTime t, {
    required bool exact,
    required bool withDay,
  }) {
    final DateTime shown = exact ? t : roundToHour(t);
    final String text = withDay
        ? Formatters.dayTime(context, shown)
        : Formatters.time(context, shown);
    return exact ? text : AppLocalizations.of(context).timeAbout(text);
  }
}
