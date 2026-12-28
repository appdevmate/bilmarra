import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_providers.dart';
import '../../profile/application/profile_providers.dart';
import '../../requests/application/requests_providers.dart';
import '../../requests/domain/item_request.dart';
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

/// The other person of the order deleted their account: no review can be sent.
final otherPersonGoneProvider = Provider.autoDispose
    .family<bool, OrderReviewKey>((ref, OrderReviewKey key) {
      final ItemRequest? r = ref.watch(requestProvider(key.orderId)).value;
      if (r == null) return false;
      return key.me == RequestRole.customer
          ? r.trip.traveler.deleted
          : r.customer.deleted;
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
    this.next,
    this.loadingMore = false,
    this.moreFailed = false,
  });

  final List<Review> items;

  /// Where the next page starts. Null: this was the last page.
  final Object? next;
  final bool loadingMore;
  final bool moreFailed;

  bool get hasMore => next != null;
}

/// Published reviews about one person, page by page.
class ReviewListController extends AsyncNotifier<ReviewListState> {
  ReviewListController(this.key);

  final ReviewListKey key;

  @override
  Future<ReviewListState> build() async {
    ref.watch(currentUidProvider);
    final ReviewPage page = await ref
        .watch(reviewsRepositoryProvider)
        .reviewsAbout(key.uid, key.role);
    return ReviewListState(items: page.items, next: page.next);
  }

  Future<void> loadMore() async {
    final ReviewListState? now = state.value;
    if (now == null || !now.hasMore || now.loadingMore) return;
    state = AsyncData<ReviewListState>(
      ReviewListState(items: now.items, next: now.next, loadingMore: true),
    );
    ReviewListState next;
    try {
      final ReviewPage page = await ref
          .read(reviewsRepositoryProvider)
          .reviewsAbout(key.uid, key.role, after: now.next);
      next = ReviewListState(
        items: <Review>[...now.items, ...page.items],
        next: page.next,
      );
    } on Object {
      next = ReviewListState(
        items: now.items,
        next: now.next,
        moreFailed: true,
      );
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
