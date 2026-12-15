import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_config.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/routing/app_routes.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/trips_providers.dart';
import '../domain/trip.dart';
import '../domain/trip_enums.dart';
import 'trip_labels.dart';
import 'widgets/trip_card.dart';

/// Trips tab: all trips, optionally filtered by search text or category.
/// Phase 3 adds map view, more filters, sorting and pagination.
class TripsScreen extends ConsumerWidget {
  const TripsScreen({this.query = '', this.category, super.key});

  final String query;
  final TripCategory? category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final TripFilter filter = TripFilter(query: query, category: category);
    final AsyncValue<List<Trip>> trips = ref.watch(tripsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.tripsTitle)),
      body: switch (trips) {
        AsyncData(:final List<Trip> value) => _TripList(
          trips: filter.apply(value),
          filter: filter,
          onRefresh: () => ref.refresh(tripsProvider.future),
        ),
        AsyncError() => ErrorView(onRetry: () => ref.invalidate(tripsProvider)),
        _ => const LoadingView(),
      },
    );
  }
}

class _TripList extends StatelessWidget {
  const _TripList({
    required this.trips,
    required this.filter,
    required this.onRefresh,
  });

  final List<Trip> trips;
  final TripFilter filter;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final List<Widget> header = <Widget>[
      if (AppConfig.useSampleData) const SampleDataBanner(),
      if (!filter.isEmpty)
        Padding(
          padding: const EdgeInsetsDirectional.only(top: 8),
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: <Widget>[
              if (filter.category != null)
                Chip(
                  avatar: Icon(filter.category!.icon, size: 18),
                  label: Text(filter.category!.label(l10n)),
                ),
              if (filter.query.trim().isNotEmpty)
                Text(l10n.tripsResultsFor(filter.query.trim())),
              TextButton.icon(
                onPressed: () => context.go(AppRoutes.trips),
                icon: const Icon(Icons.close),
                label: Text(l10n.clearFilter),
              ),
            ],
          ),
        ),
    ];
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          ...header,
          const SizedBox(height: 12),
          if (trips.isEmpty)
            EmptyView(
              icon: Icons.luggage_outlined,
              title: l10n.emptyTrips,
              message: l10n.emptyTripsHint,
            )
          else
            for (final Trip trip in trips)
              Padding(
                padding: const EdgeInsetsDirectional.only(bottom: 12),
                child: TripCard(
                  trip: trip,
                  onTap: () => ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      SnackBar(content: Text(l10n.tripDetailsLater)),
                    ),
                ),
              ),
        ],
      ),
    );
  }
}
