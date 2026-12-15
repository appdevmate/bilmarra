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

  TripSearchState copyWith({
    List<Trip>? trips,
    bool? loading,
    bool? loadingMore,
    bool? hasMore,
    Object? Function()? error,
    bool? loadMoreFailed,
    bool? windowCapped,
    bool? noPlaceMatch,
  }) => TripSearchState(
    trips: trips ?? this.trips,
    loading: loading ?? this.loading,
    loadingMore: loadingMore ?? this.loadingMore,
    hasMore: hasMore ?? this.hasMore,
    error: error != null ? error() : this.error,
    loadMoreFailed: loadMoreFailed ?? this.loadMoreFailed,
    windowCapped: windowCapped ?? this.windowCapped,
    noPlaceMatch: noPlaceMatch ?? this.noPlaceMatch,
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

  final List<Trip> _raw = <Trip>[];
  final Set<String> _seen = <String>{};
  TripCursor? _cursor;
  bool _exhausted = false;
  TripServerFilter? _filter;
  Set<String>? _placeIds;
  int _generation = 0;

  bool get _serverSorted => query.sort == TripSort.endingSoonest;

  @override
  TripSearchState build() {
    final int generation = ++_generation;
    scheduleMicrotask(() => _loadFirst(generation));
    return const TripSearchState();
  }

  bool _stale(int generation) => !ref.mounted || generation != _generation;

  Future<void> refresh() async {
    final int generation = ++_generation;
    state = const TripSearchState();
    await _loadFirst(generation);
  }

  Future<void> _loadFirst(int generation) async {
    _raw.clear();
    _seen.clear();
    _cursor = null;
    _exhausted = false;
    try {
      _placeIds = null;
      if (query.text.trim().isNotEmpty) {
        final List<Place> places = await ref.read(placesProvider.future);
        final List<Place> matched = PlaceSearch.match(places, query.text);
        if (_stale(generation)) return;
        if (matched.isEmpty) {
          state = const TripSearchState(loading: false, noPlaceMatch: true);
          return;
        }
        _placeIds = <String>{
          for (final Place p in matched.take(TripRepository.maxPlaceIds)) p.id,
        };
      }
      _filter = TripServerFilter.from(query, _placeIds);
      await _fetchUntilFilled(generation, first: true);
      if (_stale(generation)) return;
      state = _view().copyWith(loading: false);
    } catch (e, st) {
      if (_stale(generation)) return;
      debugPrint('Bilmarra trips search error: $e\n$st');
      state = TripSearchState(loading: false, error: e);
    }
  }

  /// Loads the next page (infinite scroll or "Load more").
  Future<void> loadMore() async {
    if (state.loading || state.loadingMore || !state.hasMore) return;
    final int generation = _generation;
    state = state.copyWith(loadingMore: true, loadMoreFailed: false);
    try {
      await _fetchUntilFilled(generation, first: false);
      if (_stale(generation)) return;
      state = _view().copyWith(loading: false, loadingMore: false);
    } catch (e) {
      if (_stale(generation)) return;
      debugPrint('Bilmarra trips load-more error: $e');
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
    );
  }
}

final tripSearchProvider = NotifierProvider.autoDispose
    .family<TripSearchController, TripSearchState, TripQuery>(
      TripSearchController.new,
    );
