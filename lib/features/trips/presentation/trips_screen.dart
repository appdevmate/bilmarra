import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/routing/app_routes.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/trip_search_controller.dart';
import '../domain/trip.dart';
import '../domain/trip_query.dart';
import 'map/trip_map_view.dart';
import 'search/filter_sheet.dart';
import 'search/search_labels.dart';
import 'trip_labels.dart';
import 'widgets/trip_card.dart';

/// Trips tab and search results (SPEC 9, screens 9). List and map views,
/// filters, sort, pull-to-refresh and paging. The URL holds the query, so
/// back navigation and sign-in returns keep it.
class TripsScreen extends ConsumerWidget {
  const TripsScreen({
    this.query = TripQuery.empty,
    this.mapView = false,
    super.key,
  });

  final TripQuery query;
  final bool mapView;

  void _go(BuildContext context, TripQuery q, {bool? map}) =>
      context.go(AppRoutes.tripsWith(q.toParameters(), map: map ?? mapView));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final TripSearchState state = ref.watch(tripSearchProvider(query));
    final TripSearchController controller = ref.read(
      tripSearchProvider(query).notifier,
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(
          query.text.trim().isEmpty
              ? l10n.tripsTitle
              : l10n.tripsResultsFor(query.text.trim()),
          overflow: TextOverflow.ellipsis,
        ),
        actions: <Widget>[
          IconButton(
            tooltip: l10n.searchTitle,
            icon: const Icon(Icons.search),
            onPressed: () => context.push(
              Uri(
                path: AppRoutes.search,
                queryParameters: query.text.isEmpty
                    ? null
                    : <String, String>{'q': query.text},
              ).toString(),
            ),
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          _Toolbar(
            query: query,
            mapView: mapView,
            onQuery: (TripQuery q) => _go(context, q),
            onView: (bool map) => _go(context, query, map: map),
          ),
          Expanded(
            child: switch (state) {
              TripSearchState(loading: true) => const LoadingView(),
              TripSearchState(error: _?) => ErrorView(
                onRetry: controller.refresh,
              ),
              _ when mapView => TripMapView(
                trips: state.trips,
                showSampleBanner: state.trips.any((Trip t) => t.isSample),
                more: state.hasMore ? _LoadMore(state, controller) : null,
                onlyFirst: state.windowCapped,
              ),
              _ => _ResultsList(
                query: query,
                state: state,
                controller: controller,
                onClear: () => _go(context, query.withoutFilters()),
                onClearAll: () => _go(context, TripQuery.empty),
              ),
            },
          ),
        ],
      ),
    );
  }
}

/// Filters button, sort menu, list/map switch and active filter chips.
class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.query,
    required this.mapView,
    required this.onQuery,
    required this.onView,
  });

  final TripQuery query;
  final bool mapView;
  final ValueChanged<TripQuery> onQuery;
  final ValueChanged<bool> onView;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final int count = query.activeFilterCount;
    final List<Widget> chips = <Widget>[
      if (query.category != null)
        InputChip(
          avatar: Icon(query.category!.icon, size: 18),
          label: Text(query.category!.label(l10n)),
          onDeleted: () => onQuery(query.copyWith(category: () => null)),
          deleteButtonTooltipMessage: l10n.filterRemove,
        ),
      if (query.areaId != null)
        InputChip(
          avatar: const Icon(Icons.trip_origin, size: 18),
          label: Text(l10n.tripFromArea(l10n.areaName(query.areaId!))),
          onDeleted: () => onQuery(query.copyWith(areaId: () => null)),
          deleteButtonTooltipMessage: l10n.filterRemove,
        ),
      if (query.day != DayFilter.any)
        InputChip(
          label: Text(query.day.label(l10n)),
          onDeleted: () => onQuery(query.copyWith(day: DayFilter.any)),
          deleteButtonTooltipMessage: l10n.filterRemove,
        ),
      if (query.timeOfDay != TimeOfDayFilter.any)
        InputChip(
          label: Text(query.timeOfDay.label(l10n)),
          onDeleted: () =>
              onQuery(query.copyWith(timeOfDay: TimeOfDayFilter.any)),
          deleteButtonTooltipMessage: l10n.filterRemove,
        ),
      if (query.minRating != null)
        InputChip(
          label: Text(l10n.filterRatingAtLeast(query.minRating!)),
          onDeleted: () => onQuery(query.copyWith(minRating: () => null)),
          deleteButtonTooltipMessage: l10n.filterRemove,
        ),
      if (query.verifiedOnly)
        InputChip(
          label: Text(l10n.filterVerifiedOnly),
          onDeleted: () => onQuery(query.copyWith(verifiedOnly: false)),
          deleteButtonTooltipMessage: l10n.filterRemove,
        ),
      if (query.acceptingOnly)
        InputChip(
          label: Text(l10n.filterAcceptingOnly),
          onDeleted: () => onQuery(query.copyWith(acceptingOnly: false)),
          deleteButtonTooltipMessage: l10n.filterRemove,
        ),
      if (query.feeMin != null || query.feeMax != null)
        InputChip(
          label: Text(
            l10n.filterFeeChip(
              Formatters.qar(context, query.feeMin ?? 0),
              Formatters.qar(context, query.feeMax ?? TripFilterSheet.maxFee),
            ),
          ),
          onDeleted: () =>
              onQuery(query.copyWith(feeMin: () => null, feeMax: () => null)),
          deleteButtonTooltipMessage: l10n.filterRemove,
        ),
    ];
    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(12, 4, 12, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                OutlinedButton.icon(
                  onPressed: () async {
                    final TripQuery? q = await showTripFilterSheet(
                      context,
                      query,
                    );
                    if (q != null) onQuery(q);
                  },
                  icon: const Icon(Icons.tune),
                  label: Text(
                    count == 0
                        ? l10n.filterTitle
                        : l10n.filterTitleCount(count),
                  ),
                ),
                PopupMenuButton<TripSort>(
                  tooltip: l10n.sortTitle,
                  initialValue: query.sort,
                  onSelected: (TripSort s) => onQuery(query.copyWith(sort: s)),
                  itemBuilder: (_) => <PopupMenuEntry<TripSort>>[
                    for (final TripSort s in TripSort.values)
                      CheckedPopupMenuItem<TripSort>(
                        value: s,
                        checked: s == query.sort,
                        child: Text(s.label(l10n)),
                      ),
                  ],
                  child: ConstrainedBox(
                    // 48 dp tap target.
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(Icons.sort, size: 20),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            l10n.sortBy(query.sort.label(l10n)),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SegmentedButton<bool>(
                  showSelectedIcon: false,
                  segments: <ButtonSegment<bool>>[
                    // Icons with tooltips: fits large text sizes too.
                    ButtonSegment<bool>(
                      value: false,
                      icon: const Icon(Icons.view_list),
                      tooltip: l10n.viewList,
                    ),
                    ButtonSegment<bool>(
                      value: true,
                      icon: const Icon(Icons.map_outlined),
                      tooltip: l10n.viewMap,
                    ),
                  ],
                  selected: <bool>{mapView},
                  onSelectionChanged: (Set<bool> v) => onView(v.first),
                ),
              ],
            ),
            if (chips.isNotEmpty || query.text.trim().isNotEmpty)
              Padding(
                padding: const EdgeInsetsDirectional.only(top: 4),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    if (query.text.trim().isNotEmpty)
                      InputChip(
                        avatar: const Icon(Icons.search, size: 18),
                        label: Text(query.text.trim()),
                        onDeleted: () => onQuery(query.copyWith(text: '')),
                        deleteButtonTooltipMessage: l10n.filterRemove,
                      ),
                    ...chips,
                    TextButton(
                      onPressed: () => onQuery(TripQuery(sort: query.sort)),
                      child: Text(l10n.clearAll),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ResultsList extends StatelessWidget {
  const _ResultsList({
    required this.query,
    required this.state,
    required this.controller,
    required this.onClear,
    required this.onClearAll,
  });

  final TripQuery query;
  final TripSearchState state;
  final TripSearchController controller;
  final VoidCallback onClear;
  final VoidCallback onClearAll;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final List<Trip> trips = state.trips;
    final List<Widget> header = <Widget>[
      if (trips.any((Trip t) => t.isSample)) const SampleDataBanner(),
      if (state.windowCapped)
        Padding(
          padding: const EdgeInsetsDirectional.only(top: 8),
          child: Text(
            l10n.sortWindowNote(TripSearchController.sortWindow),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      if (state.refreshFailed)
        InlineRetry(message: l10n.refreshFailed, onRetry: controller.refresh),
      if (state.placesCapped)
        Padding(
          padding: const EdgeInsetsDirectional.only(top: 8),
          child: Text(
            l10n.searchPlacesCappedNote(TripSearchController.maxPlaces),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      if (query.sort == TripSort.endingSoonest && trips.isNotEmpty)
        Padding(
          padding: const EdgeInsetsDirectional.only(top: 8),
          child: Text(
            l10n.sortEndingSoonestNote,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
    ];

    return RefreshIndicator(
      onRefresh: controller.refresh,
      child: NotificationListener<ScrollNotification>(
        onNotification: (ScrollNotification n) {
          if (n.metrics.extentAfter < 400) controller.loadMore();
          return false;
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: <Widget>[
            SliverPadding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 12),
              sliver: SliverList.list(children: header),
            ),
            if (trips.isEmpty)
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverToBoxAdapter(child: _empty(l10n)),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverList.builder(
                  itemCount: trips.length,
                  itemBuilder: (BuildContext context, int i) => Padding(
                    padding: const EdgeInsetsDirectional.only(bottom: 12),
                    child: TripCard(
                      trip: trips[i],
                      onTap: () =>
                          context.push(AppRoutes.tripDetails(trips[i].id)),
                    ),
                  ),
                ),
              ),
            SliverPadding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 16),
              sliver: SliverToBoxAdapter(child: _footer(l10n)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _empty(AppLocalizations l10n) => EmptyView(
    icon: state.noPlaceMatch
        ? Icons.wrong_location_outlined
        : Icons.luggage_outlined,
    title: state.noPlaceMatch
        ? l10n.searchNoPlaceTrips(query.text.trim())
        : query.isEmpty
        ? l10n.emptyTrips
        : state.hasMore || state.windowCapped
        ? l10n.searchNoneYet
        : l10n.searchNoResults,
    message: query.isEmpty
        ? l10n.emptyTripsHint
        : state.hasMore
        ? l10n.searchNoneYetHint
        : state.windowCapped
        ? l10n.searchNoneYetSortHint
        : l10n.searchNoResultsHint,
    action: state.hasMore
        ? _LoadMore(state, controller)
        : query.isEmpty
        ? null
        : OutlinedButton(
            onPressed: query.activeFilterCount > 0 ? onClear : onClearAll,
            child: Text(
              query.activeFilterCount > 0 ? l10n.clearFilters : l10n.clearAll,
            ),
          ),
  );

  Widget _footer(AppLocalizations l10n) {
    // An empty list has the button in its middle.
    if (state.refreshing || (state.trips.isEmpty && state.hasMore)) {
      return const SizedBox.shrink();
    }
    if (state.loadingMore) {
      return const Padding(padding: EdgeInsets.all(16), child: LoadingView());
    }
    if (state.loadMoreFailed) {
      return InlineRetry(
        message: l10n.loadMoreFailed,
        onRetry: () => controller.loadMore(retry: true),
      );
    }
    if (state.hasMore) {
      return Center(
        child: TextButton(
          onPressed: controller.loadMore,
          child: Text(l10n.loadMore),
        ),
      );
    }
    return const SizedBox.shrink();
  }
}

/// Nothing that fits on the first pages, but there are more: the main button
/// of the empty list and of the empty map.
class _LoadMore extends StatelessWidget {
  const _LoadMore(this.state, this.controller);

  final TripSearchState state;
  final TripSearchController controller;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    if (state.loadingMore) return const CircularProgressIndicator();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (state.loadMoreFailed) ...<Widget>[
          Semantics(
            liveRegion: true,
            child: Text(l10n.loadMoreFailed, textAlign: TextAlign.center),
          ),
          const SizedBox(height: 8),
        ],
        FilledButton(
          onPressed: () => controller.loadMore(retry: state.loadMoreFailed),
          child: Text(l10n.loadMore),
        ),
      ],
    );
  }
}

/// A short error with a retry button, inside a list.
class InlineRetry extends StatelessWidget {
  const InlineRetry({required this.message, required this.onRetry, super.key});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: <Widget>[
            Text(message, textAlign: TextAlign.center),
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: Text(l10n.retry),
            ),
          ],
        ),
      ),
    );
  }
}
