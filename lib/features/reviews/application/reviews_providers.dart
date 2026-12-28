import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_providers.dart';
import '../../profile/application/profile_providers.dart';
import '../../requests/domain/item_request.dart' show RequestRole;
import '../data/reviews_repository.dart';
import '../domain/review.dart';

/// The one place that chooses the reviews data source.
final reviewsRepositoryProvider = Provider<ReviewsRepository>(
  (ref) => FirebaseReviewsRepository(
    ref.watch(firestoreProvider),
    ref.watch(functionsProvider),
  ),
);

typedef OrderReviewKey = ({String orderId, RequestRole me});

/// The review the user wrote about an order, live.
final myReviewProvider = StreamProvider.autoDispose
    .family<Review?, OrderReviewKey>((ref, OrderReviewKey key) {
      if (ref.watch(currentUidProvider) == null) {
        return Stream<Review?>.value(null);
      }
      return ref
          .watch(reviewsRepositoryProvider)
          .watchOrderReview(key.orderId, key.me);
    });

/// The other person's review of the user, once it is published. The rules
/// end the live read while it is waiting, so it is read again when the
/// user's own review changes (both are published together).
final otherReviewProvider = StreamProvider.autoDispose
    .family<Review?, OrderReviewKey>((ref, OrderReviewKey key) {
      if (ref.watch(currentUidProvider) == null) {
        return Stream<Review?>.value(null);
      }
      ref.watch(
        myReviewProvider(key).select((AsyncValue<Review?> r) => r.value?.state),
      );
      return ref
          .watch(reviewsRepositoryProvider)
          .watchOrderReview(
            key.orderId,
            key.me == RequestRole.customer
                ? RequestRole.traveler
                : RequestRole.customer,
          );
    });

/// Sends a review. Never disposed, so the pages refresh even when the form
/// has closed.
class ReviewActions {
  ReviewActions(this._ref);

  final Ref _ref;

  Future<bool> submit(OrderReviewKey key, ReviewDraft draft) async {
    try {
      return await _ref
          .read(reviewsRepositoryProvider)
          .submit(key.orderId, draft);
    } finally {
      // The live read ended when there was no review yet.
      _ref.invalidate(myReviewProvider(key));
    }
  }
}

final reviewActionsProvider = Provider<ReviewActions>(ReviewActions.new);

typedef ReviewListKey = ({String uid, RequestRole role});

class ReviewListState {
  const ReviewListState({
    required this.items,
    required this.hasMore,
    this.loadingMore = false,
    this.moreFailed = false,
  });

  final List<Review> items;
  final bool hasMore;
  final bool loadingMore;
  final bool moreFailed;
}

/// Published reviews about one person, page by page.
class ReviewListController extends AsyncNotifier<ReviewListState> {
  ReviewListController(this.key);

  final ReviewListKey key;

  @override
  Future<ReviewListState> build() async {
    ref.watch(currentUidProvider);
    final List<Review> page = await ref
        .watch(reviewsRepositoryProvider)
        .reviewsAbout(key.uid, key.role);
    return ReviewListState(
      items: page,
      hasMore: page.length >= ReviewRules.pageSize,
    );
  }

  Future<void> loadMore() async {
    final ReviewListState? now = state.value;
    if (now == null || !now.hasMore || now.loadingMore) return;
    state = AsyncData<ReviewListState>(
      ReviewListState(items: now.items, hasMore: true, loadingMore: true),
    );
    ReviewListState next;
    try {
      final List<Review> page = await ref
          .read(reviewsRepositoryProvider)
          .reviewsAbout(key.uid, key.role, after: now.items.last);
      next = ReviewListState(
        items: <Review>[...now.items, ...page],
        hasMore: page.length >= ReviewRules.pageSize,
      );
    } on Object {
      next = ReviewListState(items: now.items, hasMore: true, moreFailed: true);
    }
    // The list may have been refreshed, or the page closed, meanwhile.
    if (ref.mounted && (state.value?.loadingMore ?? false)) {
      state = AsyncData<ReviewListState>(next);
    }
  }
}

final reviewListProvider = AsyncNotifierProvider.autoDispose
    .family<ReviewListController, ReviewListState, ReviewListKey>(
      ReviewListController.new,
    );
