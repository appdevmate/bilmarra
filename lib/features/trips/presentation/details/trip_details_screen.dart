import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/config/clock_provider.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../shared/utils/formatters.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../../shared/widgets/trust_widgets.dart';
import '../../../../shared/widgets/user_text.dart';
import '../../../favorites/domain/favorites.dart';
import '../../../favorites/presentation/favorite_button.dart';
import '../../../profile/application/profile_providers.dart';
import '../../../requests/presentation/requests_screen.dart';
import '../../application/trips_providers.dart';
import '../../domain/map_point.dart';
import '../../domain/trip.dart';
import '../../domain/trip_enums.dart';
import '../trip_labels.dart';
import '../widgets/trip_card.dart';
import '../widgets/trip_widgets.dart';
import 'owner_trip_actions.dart';
import 'report_trip_sheet.dart';

/// Trip details (SPEC 9, screen 10). Public: guests can open it. Shows
/// only the approximate start area and the public place; never a live or
/// exact location, phone or email (SPEC 19, golden rules).
class TripDetailsScreen extends ConsumerWidget {
  const TripDetailsScreen({required this.tripId, super.key});

  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<Trip?> trip = ref.watch(tripDetailsProvider(tripId));
    return switch (trip) {
      AsyncData(value: final Trip t) => _Details(trip: t),
      AsyncData() => Scaffold(
        appBar: AppBar(title: Text(l10n.tripDetailsTitle)),
        body: EmptyView(
          icon: Icons.search_off,
          title: l10n.tripNotFound,
          message: l10n.tripNotFoundHint,
          action: OutlinedButton(
            onPressed: () => context.go(AppRoutes.trips),
            child: Text(l10n.tripsTitle),
          ),
        ),
      ),
      AsyncError() => Scaffold(
        appBar: AppBar(title: Text(l10n.tripDetailsTitle)),
        body: ErrorView(
          onRetry: () => ref.invalidate(tripDetailsProvider(tripId)),
        ),
      ),
      _ => Scaffold(
        appBar: AppBar(title: Text(l10n.tripDetailsTitle)),
        body: const LoadingView(),
      ),
    };
  }
}

class _Details extends ConsumerWidget {
  const _Details({required this.trip});

  final Trip trip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final Locale locale = Localizations.localeOf(context);
    final bool signedIn = ref.watch(currentUidProvider) != null;
    final bool own =
        trip.traveler.isCurrentUser ||
        trip.traveler.id == ref.watch(currentUidProvider);
    final bool exact = ref.watch(showsExactTimesProvider(trip));
    final DateTime now = ref.watch(clockProvider)();
    final String homeArea = ref.watch(homeAreaProvider);
    final int? km = AreaCentres.roundedKm(homeArea, trip.destination.point);
    final String here = AppRoutes.tripDetails(trip.id);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tripDetailsTitle),
        actions: <Widget>[
          FavoriteButton(
            type: FavoriteType.destination,
            targetId: trip.destination.id,
            returnPath: here,
            compact: true,
          ),
          if (!own)
            PopupMenuButton<String>(
              tooltip: l10n.moreOptions,
              onSelected: (_) => _report(context, ref, here),
              itemBuilder: (_) => <PopupMenuEntry<String>>[
                PopupMenuItem<String>(
                  value: 'report',
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.flag_outlined),
                    title: Text(l10n.reportTrip),
                  ),
                ),
              ],
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          if (trip.isSample) ...<Widget>[
            const SampleDataBanner(),
            const SizedBox(height: 12),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  trip.category.icon,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Semantics(
                      header: true,
                      child: Text(
                        trip.destination.name.resolve(locale),
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      l10n.joinDot(
                        trip.category.label(l10n),
                        trip.destination.area.resolve(locale),
                      ),
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 8),
                    // Your own closed trip says why (cancelled, done,
                    // ended). Others never see closed trips.
                    if (own && !trip.status.isOpen)
                      TripStatusChip(status: trip.status)
                    else
                      AvailabilityChip(trip: trip),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _Section(
            title: l10n.detailsWhen,
            children: <Widget>[
              _Line(
                icon: Icons.schedule,
                text: l10n.tripDeparts(
                  TripTimes.departure(context, trip, exact: exact),
                ),
              ),
              _Line(
                icon: Icons.keyboard_return,
                text: l10n.tripReturns(
                  TripTimes.returns(context, trip, exact: exact),
                ),
              ),
              if (!exact)
                _Note(
                  text: !signedIn
                      ? l10n.detailsTimesRoundedNote
                      : ref.watch(phoneOpensExactTimesProvider)
                      ? l10n.detailsTimesPhoneNote
                      : l10n.detailsTimesOnlyRounded,
                ),
            ],
          ),
          _Section(
            title: l10n.detailsWhere,
            children: <Widget>[
              _Line(
                icon: Icons.trip_origin,
                text: l10n.tripFromArea(trip.startArea.name.resolve(locale)),
              ),
              if (km != null)
                _Line(
                  icon: Icons.social_distance_outlined,
                  text: l10n.tripDistanceFromArea(
                    '$km',
                    l10n.areaName(homeArea),
                  ),
                ),
              _Note(text: l10n.detailsLocationPrivacy),
            ],
          ),
          _Section(
            title: l10n.detailsTraveler,
            children: <Widget>[
              Card(
                margin: EdgeInsets.zero,
                child: ListTile(
                  leading: TravelerAvatar(traveler: trip.traveler),
                  title: own
                      ? Text(l10n.travelerYou)
                      : UserText(trip.traveler.displayName),
                  subtitle: RatingLine(traveler: trip.traveler),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      if (trip.traveler.isTrusted) ...const <Widget>[
                        TrustedBadge(),
                        SizedBox(width: 4),
                      ],
                      VerificationBadge(level: trip.traveler.verificationLevel),
                      if (!own) const Icon(Icons.chevron_right),
                    ],
                  ),
                  onTap: own
                      ? null
                      : () =>
                            context.push(AppRoutes.traveler(trip.traveler.id)),
                ),
              ),
              if (!own) ...<Widget>[
                const SizedBox(height: 8),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FavoriteButton(
                    type: FavoriteType.traveler,
                    targetId: trip.traveler.id,
                    returnPath: here,
                  ),
                ),
              ],
            ],
          ),
          _Section(
            title: l10n.detailsCapacity,
            children: <Widget>[
              _Line(
                icon: Icons.inventory_2_outlined,
                text: l10n.tripSpotsLeft(
                  trip.availableRequests,
                  trip.capacity.maxRequests,
                ),
              ),
              _Line(
                icon: Icons.check_circle_outline,
                text: l10n.tripAccepted(trip.acceptedRequests),
              ),
              if (trip.capacity.smallItemsOnly)
                _Line(
                  icon: Icons.shopping_bag_outlined,
                  text: l10n.capacitySmallOnly,
                ),
              if (trip.capacity.noFragile)
                _Line(
                  icon: Icons.wine_bar_outlined,
                  text: l10n.capacityNoFragile,
                ),
              if (trip.capacity.maxWeightKg != null)
                _Line(
                  icon: Icons.scale_outlined,
                  text: l10n.capacityKgSummary(trip.capacity.maxWeightKg!),
                ),
            ],
          ),
          _Section(
            title: l10n.detailsDelivery,
            children: <Widget>[
              for (final DeliveryMethod m in trip.deliveryMethods)
                _Line(icon: m.icon, text: m.label(l10n)),
            ],
          ),
          _Section(
            title: l10n.detailsFee,
            children: <Widget>[
              _Line(
                icon: Icons.payments_outlined,
                text: l10n.tripFeeFrom(
                  Formatters.qar(context, trip.minServiceFeeQar),
                ),
              ),
              _Note(text: l10n.detailsFeeNote),
            ],
          ),
          if (trip.notes != null && trip.notes!.trim().isNotEmpty)
            _Section(
              title: l10n.detailsNotes,
              children: <Widget>[UserText(trip.notes!)],
            ),
          const SizedBox(height: 88),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 12),
          child: own
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    TripRequestsButton(tripId: trip.id),
                    const SizedBox(height: 8),
                    OwnerTripActions(trip: trip, now: now),
                  ],
                )
              : _AskButton(trip: trip, own: own, now: now, returnPath: here),
        ),
      ),
    );
  }

  Future<void> _report(BuildContext context, WidgetRef ref, String here) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    if (ref.read(sessionStatusProvider) != SessionStatus.ready) {
      context.go(AppRoutes.signInFrom(here));
      return;
    }
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final bool? sent = await showReportTripSheet(context, trip.id);
    if (sent == true) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.reportSent)));
    }
  }
}

/// "Ask Them to Bring It" (SPEC 10): opens the request form. Guests sign
/// in first and come back here.
class _AskButton extends ConsumerWidget {
  const _AskButton({
    required this.trip,
    required this.own,
    required this.now,
    required this.returnPath,
  });

  final Trip trip;
  final bool own;
  final DateTime now;
  final String returnPath;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final TripAvailability a = trip.availability(now);
    if (own) {
      return FilledButton(onPressed: null, child: Text(l10n.detailsYourTrip));
    }
    if (a != TripAvailability.accepting) {
      return FilledButton(
        onPressed: null,
        child: Text(
          a == TripAvailability.full
              ? l10n.detailsTripFull
              : l10n.detailsTripClosed,
        ),
      );
    }
    return FilledButton.icon(
      icon: const Icon(Icons.shopping_bag_outlined),
      label: Text(l10n.askToBring),
      onPressed: () {
        if (ref.read(sessionStatusProvider) != SessionStatus.ready) {
          context.go(AppRoutes.signInFrom(returnPath));
          return;
        }
        context.push(AppRoutes.tripRequest(trip.id));
      },
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 6),
          ...children,
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: 2, bottom: 4),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
    );
  }
}
