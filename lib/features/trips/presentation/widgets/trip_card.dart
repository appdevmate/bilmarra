import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../shared/widgets/trust_widgets.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../shared/utils/formatters.dart';
import '../../application/trips_providers.dart';
import '../../domain/map_point.dart';
import '../../domain/traveler_summary.dart';
import '../../domain/trip.dart';
import '../trip_labels.dart';
import 'trip_widgets.dart';
import '../../../../shared/widgets/user_text.dart';

/// Reusable trip card (SPEC section 7). Shows only public info: never live
/// location or contact details. Distance is approximate (area centre to
/// the public place). Guests see times rounded to the hour (decision D4).
class TripCard extends ConsumerWidget {
  const TripCard({required this.trip, this.onTap, this.width, super.key});

  /// Height of a horizontal row of cards at normal text size. Scale it with
  /// the user's text size (MediaQuery.textScalerOf).
  static const double rowHeight = 316;

  final Trip trip;
  final VoidCallback? onTap;

  /// Fixed width for horizontal lists. Null fills the parent.
  final double? width;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final Locale locale = Localizations.localeOf(context);
    final bool exactTimes = ref.watch(showsExactTimesProvider(trip));
    final int? km = AreaCentres.roundedKm(
      ref.watch(homeAreaProvider),
      trip.destination.point,
    );

    final Widget card = Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              _TravelerRow(traveler: trip.traveler),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Icon(
                    trip.category.icon,
                    size: 20,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      trip.destination.name.resolve(locale),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _InfoLine(
                icon: Icons.schedule,
                text: l10n.tripDeparts(
                  TripTimes.departure(context, trip, exact: exactTimes),
                ),
              ),
              _InfoLine(
                icon: Icons.keyboard_return,
                text: l10n.tripReturns(
                  TripTimes.returns(context, trip, exact: exactTimes),
                ),
              ),
              _InfoLine(
                icon: Icons.trip_origin,
                text: l10n.tripFromArea(trip.startArea.name.resolve(locale)),
              ),
              if (km != null)
                _InfoLine(
                  icon: Icons.social_distance_outlined,
                  text: l10n.tripDistanceKm('$km'),
                ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: <Widget>[
                  AvailabilityChip(trip: trip),
                  _Pill(
                    icon: Icons.inventory_2_outlined,
                    text: l10n.tripSpotsLeft(
                      trip.availableRequests,
                      trip.capacity.maxRequests,
                    ),
                  ),
                  _Pill(
                    icon: Icons.check_circle_outline,
                    text: l10n.tripAccepted(trip.acceptedRequests),
                  ),
                  _Pill(
                    icon: Icons.payments_outlined,
                    text: l10n.tripFeeFrom(
                      Formatters.qar(context, trip.minServiceFeeQar),
                    ),
                    highlight: true,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    // In a horizontal row the card keeps its own height, at the top.
    return width == null
        ? card
        : SizedBox(
            width: width,
            child: Align(alignment: AlignmentDirectional.topStart, child: card),
          );
  }
}

class _TravelerRow extends StatelessWidget {
  const _TravelerRow({required this.traveler});

  final TravelerSummary traveler;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    return Row(
      children: <Widget>[
        TravelerAvatar(traveler: traveler),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                traveler.isCurrentUser
                    ? l10n.travelerYou
                    : traveler.displayName,
                style: theme.textTheme.titleSmall,
                // "Mariam H." keeps its dot at the end in the Arabic app.
                textDirection: traveler.isCurrentUser
                    ? null
                    : UserText.directionOf(traveler.displayName),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              RatingLine(traveler: traveler),
            ],
          ),
        ),
        if (traveler.isTrusted) ...const <Widget>[
          TrustedBadge(),
          SizedBox(width: 4),
        ],
        VerificationBadge(level: traveler.verificationLevel),
      ],
    );
  }
}

/// Star + rating, or "New traveler" without a star.
class RatingLine extends StatelessWidget {
  const RatingLine({required this.traveler, super.key});

  final TravelerSummary traveler;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Row(
      children: <Widget>[
        if (traveler.ratingCount > 0) ...<Widget>[
          Icon(Icons.star_rounded, size: 16, color: starColor(context)),
          const SizedBox(width: 2),
        ],
        Flexible(
          child: Text(
            traveler.ratingCount == 0
                ? l10n.newTraveler
                : l10n.ratingLabel(
                    Formatters.decimal(context, traveler.rating),
                  ),
            style: Theme.of(context).textTheme.bodySmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

/// Verification badge (SPEC section 6). Level is set by the backend only.
class VerificationBadge extends StatelessWidget {
  const VerificationBadge({required this.level, super.key});

  final int level;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final bool verified = level > 0;
    final String label = verified
        ? l10n.verifiedLevel(level)
        : l10n.notVerified;
    return Tooltip(
      message: label,
      child: Semantics(
        label: label,
        excludeSemantics: true,
        child: Icon(
          verified ? Icons.verified : Icons.verified_outlined,
          color: verified ? scheme.primary : scheme.outline,
          size: 22,
        ),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: 2),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 16, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodySmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.text, this.highlight = false});

  final IconData icon;
  final String text;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final Color bg = highlight
        ? scheme.primary.withValues(alpha: 0.12)
        : scheme.surfaceContainerHighest;
    final Color fg = highlight ? scheme.primary : scheme.onSurfaceVariant;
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
              text,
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
