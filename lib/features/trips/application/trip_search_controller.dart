import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/clock_provider.dart';
import '../data/trip_repository.dart';
import '../domain/place.dart';
import '../domain/place_search.dart';
import '../domain/trip.dart';
import '../domain/trip_query.dart';
import 'trips_providers.dart';

/// What the results screen shows.
@immutable
class TripSearchState {
  const TripSearchState({
    this.trips = const <Trip>[],
    this.loading = true,
    this.loadingMore = false,
    this.hasMore = false,
    this.error,
    this.loadMoreFailed = false,
    this.windowCapped = false,
    this.noPlaceMatch = false,
    this.placesCapped = false,
    this.refreshing = false,
    this.refreshFailed = false,
  });

  /// Filtered and sorted.
  final List<Trip> trips;

  /// First page loading.
  final bool loading;
  final bool loadingMore;
  final bool hasMore;

  /// First page failed (full-screen error with retry).
  final Object? error;

  /// A later page failed (inline retry under the list).
  final bool loadMoreFailed;

  /// A device-side sort reached its window (up to [TripSearchController.sortWindow]
  /// trips) and more trips exist. The screen says so.
  final bool windowCapped;

  /// The search text matched no place.
  final bool noPlaceMatch;

  /// The search text matched more than [TripRepository.maxPlaceIds]
  /// places; only the first ones are searched. The screen says so.
  final bool placesCapped;

  /// Pull-to-refresh is running: the current [trips] stay on screen.
  final bool refreshing;

  /// The last pull-to-refresh failed: the older [trips] are still shown,
  /// with a note and a retry.
  final bool refreshFailed;

  TripSearchState copyWith({
    List<Trip>? trips,
    bool? loading,
    bool? loadingMore,
    bool? hasMore,
    Object? Function()? error,
    bool? loadMoreFailed,
    bool? windowCapped,
    bool? noPlaceMatch,
    bool? placesCapped,
    bool? refreshing,
    bool? refreshFailed,
  }) => TripSearchState(
    trips: trips ?? this.trips,
    loading: loading ?? this.loading,
    loadingMore: loadingMore ?? this.loadingMore,
    hasMore: hasMore ?? this.hasMore,
    error: error != null ? error() : this.error,
    loadMoreFailed: loadMoreFailed ?? this.loadMoreFailed,
    windowCapped: windowCapped ?? this.windowCapped,
    noPlaceMatch: noPlaceMatch ?? this.noPlaceMatch,
    placesCapped: placesCapped ?? this.placesCapped,
    refreshing: refreshing ?? this.refreshing,
    refreshFailed: refreshFailed ?? this.refreshFailed,
  );
}

/// Paged search for one [TripQuery] (ADR 0006).
///
/// - "Ending soonest" pages from the server (cursor). Device-side filters
///   can empty a page, so it fetches again, at most [maxFetchesPerAction]
///   times per user action.
/// - Other sorts load a window of up to [sortWindow] trips, then sort it on
///   the device. No paging after that; the screen says the list is capped.
class TripSearchController extends Notifier<TripSearchState> {
  TripSearchController(this.query);

  final TripQuery query;

  static const int maxFetchesPerAction = 3;
  static const int sortWindow = 100;

  /// Most matching places searched (see [TripSearchState.placesCapped]).
  static const int maxPlaces = TripRepository.maxPlaceIds;

  final List<Trip> _raw = <Trip>[];
  final Set<String> _seen = <String>{};
  TripCursor? _cursor;
  bool _exhausted = false;
  TripServerFilter? _filter;
  Set<String>? _placeIds;
  bool _placesCapped = false;
  int _generation = 0;

  bool get _serverSorted => query.sort == TripSort.endingSoonest;

  @override
  TripSearchState build() {
    final int generation = ++_generation;
    // Exact or rounded trips (Phase 10): after a sign-in or a confirmed
    // phone the list loads again, without mixing the two.
    ref.watch(tripsCollectionProvider);
    // The chosen home area changes the "nearest" order and distances.
    ref.listen<String>(homeAreaProvider, (_, String areaId) {
      if (state.loading ||
          state.refreshing ||
          state.loadingMore ||
          state.error != null) {
        return;
      }
      // After a failed refresh the kept list is all there is: re-sort it.
      state = state.refreshFailed
          ? state.copyWith(trips: query.sorted(state.trips, fromAreaId: areaId))
          : _view().copyWith(loadMoreFailed: state.loadMoreFailed);
    });
    scheduleMicrotask(() => _loadFirst(generation));
    return const TripSearchState();
  }

  bool _stale(int generation) => !ref.mounted || generation != _generation;

  /// Loads again from the first page. Trips already shown stay on screen
  /// while it runs (pull-to-refresh); a first load or an error shows the
  /// full-screen loading view.
  Future<void> refresh() async {
    final int generation = ++_generation;
    // A places list that failed (for example offline) stays failed in its
    // provider: load it again so "Try again" can recover.
    if (ref.read(placesProvider).hasError) ref.invalidate(placesProvider);
    state = state.trips.isEmpty || state.error != null
        ? const TripSearchState()
        : state.copyWith(
            refreshing: true,
            loadMoreFailed: false,
            refreshFailed: false,
          );
    await _loadFirst(
      generation,
      keepOnError: state.trips,
      keptWindowCapped: state.windowCapped,
      keptPlacesCapped: state.placesCapped,
    );
  }

  /// [keepOnError]: trips to keep on screen if this load fails (refresh).
  Future<void> _loadFirst(
    int generation, {
    List<Trip> keepOnError = const <Trip>[],
    bool keptWindowCapped = false,
    bool keptPlacesCapped = false,
  }) async {
    _raw.clear();
    _seen.clear();
    _cursor = null;
    _exhausted = false;
    try {
      _placeIds = null;
      _placesCapped = false;
      if (query.text.trim().isNotEmpty) {
        final List<Place> places = await ref.read(placesProvider.future);
        final List<Place> matched = PlaceSearch.match(places, query.text);
        if (_stale(generation)) return;
        if (matched.isEmpty) {
          state = const TripSearchState(loading: false, noPlaceMatch: true);
          return;
        }
        _placesCapped = matched.length > TripRepository.maxPlaceIds;
        _placeIds = <String>{
          for (final Place p in matched.take(TripRepository.maxPlaceIds)) p.id,
        };
      }
      _filter = TripServerFilter.from(
        query,
        _placeIds,
        now: ref.read(clockProvider)(),
      );
      await _fetchUntilFilled(generation, first: true);
      if (_stale(generation)) return;
      state = _view().copyWith(loading: false);
    } catch (e) {
      if (_stale(generation)) return;
      if (kDebugMode) {
        debugPrint('Bilmarra trips search error: ${e.runtimeType}');
      }
      // The paging position was cleared, so "more" is off until the next
      // successful refresh.
      state = keepOnError.isEmpty
          ? TripSearchState(loading: false, error: e)
          : TripSearchState(
              trips: keepOnError,
              loading: false,
              hasMore: false,
              refreshFailed: true,
              windowCapped: keptWindowCapped,
              placesCapped: keptPlacesCapped,
            );
    }
  }

  /// Loads the next page. Infinite scroll passes [retry] false, so a failed
  /// page is not fetched again on every scroll; the "Try again" button
  /// passes true.
  Future<void> loadMore({bool retry = false}) async {
    if (state.loading ||
        state.refreshing ||
        state.loadingMore ||
        !state.hasMore) {
      return;
    }
    if (state.loadMoreFailed && !retry) return;
    final int generation = _generation;
    state = state.copyWith(loadingMore: true, loadMoreFailed: false);
    try {
      await _fetchUntilFilled(generation, first: false);
      if (_stale(generation)) return;
      state = _view().copyWith(loading: false, loadingMore: false);
    } catch (e) {
      if (_stale(generation)) return;
      if (kDebugMode) {
        debugPrint('Bilmarra trips load-more error: ${e.runtimeType}');
      }
      state = state.copyWith(loadingMore: false, loadMoreFailed: true);
    }
  }

  Future<void> _fetchUntilFilled(int generation, {required bool first}) async {
    final int before = _visible().length;
    final int maxFetches = _serverSorted
        ? maxFetchesPerAction
        : sortWindow ~/ TripRepository.pageSize;
    for (int i = 0; i < maxFetches && !_exhausted; i++) {
      final TripPage page = await ref
          .read(tripRepositoryProvider)
          .searchTrips(_filter!, after: _cursor);
      if (_stale(generation)) return;
      for (final Trip t in page.trips) {
        if (_seen.add(t.id)) _raw.add(t);
      }
      _cursor = page.next;
      _exhausted = page.next == null;
      if (_serverSorted) {
        // Stop once this action added a full page of visible trips.
        if (_visible().length - before >= TripRepository.pageSize) break;
        // Without device filters every server trip is visible.
        if (!query.hasClientFilters) break;
      } else if (_raw.length >= sortWindow) {
        break;
      }
    }
  }

  List<Trip> _visible() {
    final DateTime now = ref.read(clockProvider)();
    return _raw
        .where((Trip t) => query.matches(t, now, placeIds: _placeIds))
        .toList();
  }

  TripSearchState _view() {
    final List<Trip> sorted = query.sorted(
      _visible(),
      fromAreaId: ref.read(homeAreaProvider),
    );
    return TripSearchState(
      trips: sorted,
      loading: false,
      hasMore: _serverSorted && !_exhausted,
      windowCapped: !_serverSorted && !_exhausted,
      placesCapped: _placesCapped,
    );
  }
}

final tripSearchProvider = NotifierProvider.autoDispose
    .family<TripSearchController, TripSearchState, TripQuery>(
      TripSearchController.new,
    );
