import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/routing/app_routes.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/trips_providers.dart';
import '../domain/trip.dart';
import '../domain/trip_validator.dart';
import 'trip_labels.dart';
import 'widgets/trip_widgets.dart';

/// "Post trip" tab: the prominent "I'm Going" button (SPEC 8) and My trips
/// (Phase 4): open trips first, then past ones, with their status.
class PostTripScreen extends ConsumerWidget {
  const PostTripScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<List<Trip>> mine = ref.watch(myTripsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.postTripTitle)),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(myTripsProvider),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            const _ImGoingCard(),
            const SizedBox(height: 24),
            Semantics(
              header: true,
              child: Text(
                l10n.myTripsTitle,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: 8),
            switch (mine) {
              AsyncData(value: final List<Trip> trips) => _MyTripsList(
                trips: trips,
              ),
              AsyncError() => ErrorView(
                message: l10n.myTripsLoadFailed,
                onRetry: () => ref.invalidate(myTripsProvider),
              ),
              _ => const Padding(
                padding: EdgeInsets.all(24),
                child: LoadingView(),
              ),
            },
          ],
        ),
      ),
    );
  }
}

class _ImGoingCard extends StatelessWidget {
  const _ImGoingCard();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: <Widget>[
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.directions_walk,
                size: 44,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              l10n.postTripIntro,
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => context.push(AppRoutes.tripWizard),
                icon: const Icon(Icons.directions_walk),
                label: Text(l10n.imGoing),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MyTripsList extends StatelessWidget {
  const _MyTripsList({required this.trips});

  final List<Trip> trips;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    if (trips.isEmpty) {
      return EmptyView(icon: Icons.luggage_outlined, title: l10n.myTripsEmpty);
    }
    final List<Trip> open = trips.where((Trip t) => t.status.isOpen).toList()
      ..sort((Trip a, Trip b) => a.departureAt.compareTo(b.departureAt));
    // Newest first.
    final List<Trip> past = trips.where((Trip t) => !t.status.isOpen).toList()
      ..sort((Trip a, Trip b) => b.departureAt.compareTo(a.departureAt));
    final TextStyle? sectionStyle = Theme.of(context).textTheme.titleSmall;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          l10n.myTripsOpenCount(open.length, TripLimits.maxOpenTrips),
          style: Theme.of(context).textTheme.bodySmall,
        ),
        if (open.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12),
          Text(l10n.myTripsOpen, style: sectionStyle),
          for (final Trip t in open) _MyTripTile(trip: t),
        ],
        if (past.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12),
          Text(l10n.myTripsPast, style: sectionStyle),
          for (final Trip t in past) _MyTripTile(trip: t),
        ],
      ],
    );
  }
}

class _MyTripTile extends StatelessWidget {
  const _MyTripTile({required this.trip});

  final Trip trip;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Locale locale = Localizations.localeOf(context);
    return Card(
      margin: const EdgeInsets.only(top: 8),
      child: ListTile(
        leading: Icon(trip.category.icon),
        title: Text(trip.destination.name.resolve(locale)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              l10n.tripDeparts(TripTimes.departure(context, trip, exact: true)),
            ),
            const SizedBox(height: 4),
            TripStatusChip(status: trip.status, dense: true),
          ],
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.go(AppRoutes.tripDetails(trip.id)),
      ),
    );
  }
}
