import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../profile/application/profile_providers.dart';
import '../data/requests_repository.dart';
import '../domain/item_request.dart';
import 'requests_providers.dart';

/// What a Sent or Received list shows.
class MyRequestsState {
  const MyRequestsState({
    required this.live,
    this.items = const <ItemRequest>[],
    this.canLoadMore = false,
    this.loadingMore = false,
    this.loadMoreFailed = false,
  });

  /// The live first page: loading, error or data.
  final AsyncValue<List<ItemRequest>> live;

  /// The live page and the older pages, merged: each request once, the live
  /// copy wins, newest first.
  final List<ItemRequest> items;
  final bool canLoadMore;
  final bool loadingMore;
  final bool loadMoreFailed;
}

/// Merges the live first page with older pages by request id. The live copy
/// wins (it is newer), and the list is sorted again, newest first. Pure:
/// unit tested.
List<ItemRequest> mergeRequestPages(
  List<ItemRequest> live,
  List<ItemRequest> older,
) {
  final Map<String, ItemRequest> byId = <String, ItemRequest>{
    for (final ItemRequest r in older) r.id: r,
    for (final ItemRequest r in live) r.id: r,
  };
  return byId.values.toList()..sort((ItemRequest a, ItemRequest b) {
    final int t = b.updatedAt.compareTo(a.updatedAt);
    return t != 0 ? t : b.id.compareTo(a.id);
  });
}

/// The Sent or Received list: the newest 20 live (Firestore rules allow 20
/// per query), older pages on "Load more". When the live page changes while
/// older pages are shown, the older pages are fetched again after the new
/// live page, so a request that moved never shows twice and one pushed off
/// the live page never goes missing.
class MyRequestsController extends Notifier<MyRequestsState> {
  MyRequestsController(this.box);

  final RequestBox box;

  List<ItemRequest> _older = <ItemRequest>[];
  List<ItemRequest>? _lastLive;
  bool _hasMore = true;
  bool _loadingMore = false;
  bool _failed = false;

  /// Bumped on every reload, so an older answer never overwrites a newer.
  int _generation = 0;

  String? _uid;

  @override
  MyRequestsState build() {
    // Another user (or signed out): never keep the earlier user's pages.
    final String? uid = ref.watch(currentUidProvider);
    if (uid != _uid) {
      _uid = uid;
      _older = <ItemRequest>[];
      _lastLive = null;
      _hasMore = true;
      _failed = false;
      _loadingMore = false;
      _generation++;
    }
    final AsyncValue<List<ItemRequest>> live = ref.watch(
      requestBoxProvider(box),
    );
    final List<ItemRequest>? list = live.value;
    if (list != null && !identical(list, _lastLive)) {
      final bool changed = _lastLive != null;
      _lastLive = list;
      if (changed && _older.isNotEmpty) {
        // Not inside build: the reload sets state when it is done.
        Future<void>.microtask(_reloadOlder);
      }
    }
    return _compose(live);
  }

  MyRequestsState _compose(AsyncValue<List<ItemRequest>> live) {
    final List<ItemRequest> first = live.value ?? const <ItemRequest>[];
    return MyRequestsState(
      live: live,
      items: mergeRequestPages(first, _older),
      canLoadMore: first.length == RequestsRepository.pageSize && _hasMore,
      loadingMore: _loadingMore,
      loadMoreFailed: _failed,
    );
  }

  void _publish() => state = _compose(state.live);

  /// Loads the next older page after the last shown request.
  Future<void> loadMore() async {
    final String? uid = ref.read(currentUidProvider);
    final List<ItemRequest> shown = state.items;
    if (uid == null || shown.isEmpty || _loadingMore) return;
    final int gen = ++_generation;
    _loadingMore = true;
    _failed = false;
    _publish();
    try {
      final RequestPage page = await ref
          .read(requestsRepositoryProvider)
          .fetchOlder(uid, box, shown.last);
      if (gen != _generation || !ref.mounted) return;
      _older = <ItemRequest>[..._older, ...page.items];
      _hasMore = page.hasMore;
    } on Object {
      if (gen == _generation && ref.mounted) _failed = true;
    } finally {
      if (gen == _generation && ref.mounted) {
        _loadingMore = false;
        _publish();
      }
    }
  }

  /// Retry after a load error: the live page again, error flags cleared.
  void retry() {
    _failed = false;
    ref.invalidate(requestBoxProvider(box));
  }

  /// Fetches as many older requests as were shown, after the new live page.
  Future<void> _reloadOlder() async {
    final String? uid = ref.read(currentUidProvider);
    final List<ItemRequest>? live = _lastLive;
    if (!ref.mounted || uid == null || live == null || live.isEmpty) return;
    final int want = _older.length;
    final int gen = ++_generation;
    final RequestsRepository repo = ref.read(requestsRepositoryProvider);
    try {
      final List<ItemRequest> fresh = <ItemRequest>[];
      ItemRequest cursor = live.last;
      bool more = live.length == RequestsRepository.pageSize;
      while (more && fresh.length < want) {
        final RequestPage page = await repo.fetchOlder(uid, box, cursor);
        if (gen != _generation || !ref.mounted) return;
        fresh.addAll(page.items);
        more = page.hasMore && page.items.isNotEmpty;
        if (page.items.isNotEmpty) cursor = page.items.last;
      }
      _older = fresh;
      _hasMore = more;
      _failed = false;
    } on Object {
      // Keep what is shown; the merge still removes duplicates.
      if (gen != _generation || !ref.mounted) return;
    }
    _loadingMore = false;
    _publish();
  }
}

final myRequestsProvider = NotifierProvider.autoDispose
    .family<MyRequestsController, MyRequestsState, RequestBox>(
      MyRequestsController.new,
    );
