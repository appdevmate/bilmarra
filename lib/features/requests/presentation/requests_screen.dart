import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/clock_provider.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/routing/app_routes.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/state_views.dart';
import '../../orders/application/orders_providers.dart' show momentProvider;
import '../../orders/domain/order.dart';
import '../../orders/presentation/order_labels.dart';
import '../../trips/presentation/trip_labels.dart';
import '../application/my_requests_controller.dart';
import '../../chat/application/chat_providers.dart';
import '../application/requests_providers.dart';
import '../data/requests_repository.dart';
import '../domain/item_request.dart';
import 'request_labels.dart';

/// The Orders tab (طلباتي): requests the user sent ("I asked")
/// and requests on the user's trips ("For my trips"). An agreed request
/// shows its order status, and "Your turn" when this person acts next.
class RequestsScreen extends StatelessWidget {
  const RequestsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.requestsTitle),
          bottom: TabBar(
            tabs: <Widget>[
              Tab(text: l10n.requestsSent),
              Tab(text: l10n.requestsReceived),
            ],
          ),
        ),
        body: const TabBarView(
          children: <Widget>[
            _RequestList(box: RequestBox.sent),
            _RequestList(box: RequestBox.received),
          ],
        ),
      ),
    );
  }
}

/// The newest 20 live, then older pages on "Load more"
/// ([MyRequestsController] merges them).
class _RequestList extends ConsumerWidget {
  const _RequestList({required this.box});

  final RequestBox box;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final MyRequestsState state = ref.watch(myRequestsProvider(box));
    final bool sent = box == RequestBox.sent;
    return switch (state.live) {
      AsyncData() when state.items.isEmpty => EmptyView(
        icon: sent ? Icons.shopping_bag_outlined : Icons.inbox_outlined,
        title: sent ? l10n.requestsSentEmpty : l10n.requestsReceivedEmpty,
        message: sent
            ? l10n.requestsSentEmptyHint
            : l10n.requestsReceivedEmptyHint,
        action: sent
            ? FilledButton(
                onPressed: () => context.go(AppRoutes.trips),
                child: Text(l10n.requestsFindTrip),
              )
            : null,
      ),
      AsyncData() => _buildList(context, ref, state),
      AsyncError() => ErrorView(
        onRetry: () => ref.read(myRequestsProvider(box).notifier).retry(),
      ),
      _ => const LoadingView(),
    };
  }

  Widget _buildList(BuildContext context, WidgetRef ref, MyRequestsState s) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final List<ItemRequest> items = s.items;
    final bool showMore = s.canLoadMore;
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: items.length + (showMore ? 1 : 0),
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (BuildContext context, int i) {
        if (i == items.length) {
          return Column(
            children: <Widget>[
              if (s.loadMoreFailed) InlineError(l10n.requestsLoadMoreFailed),
              const SizedBox(height: 8),
              s.loadingMore
                  ? const Center(child: CircularProgressIndicator())
                  : OutlinedButton(
                      onPressed: () =>
                          ref.read(myRequestsProvider(box).notifier).loadMore(),
                      child: Text(l10n.loadMore),
                    ),
            ],
          );
        }
        return RequestCard(
          request: items[i],
          role: box == RequestBox.sent
              ? RequestRole.customer
              : RequestRole.traveler,
        );
      },
    );
  }
}

/// One request in a list: item, place, other person, fee, status, and the
/// number of unread chat messages (Phase 6).
class RequestCard extends ConsumerWidget {
  const RequestCard({required this.request, required this.role, super.key});

  final ItemRequest request;
  final RequestRole role;

  /// This person acts next: on the order, or on the open offer.
  bool _isMyTurn(WidgetRef ref) {
    final OrderStatus? order = request.orderStatus;
    final DateTime now = ref.watch(clockProvider)();
    if (order != null) {
      final DateTime? departure = request.trip.departureAt;
      if (order == OrderStatus.travelerAccepted && departure != null) {
        ref.watch(momentProvider(shoppingOpensAt(departure)));
      }
      return isOrderTurn(order, role) &&
          !isTooEarlyToShop(order, request.trip.departureAt, now);
    }
    return RequestOptions(request, role, now).canAccept;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final Locale locale = Localizations.localeOf(context);
    final ItemRequest r = request;
    // From the one chat_state listener, not a listener per row.
    final int unread = ref.watch(chatUnreadProvider).value?.of(r.id) ?? 0;
    final PersonSummary other = r.otherPerson(role);
    final String otherName = other.deleted || other.displayName == null
        ? l10n.requestDeletedUser
        : other.displayName!;
    final String fee = Formatters.qar(
      context,
      r.agreedFeeQar ?? r.currentFeeQar,
    );
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => context.push(AppRoutes.requestDetails(r.id)),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(
                r.trip.category?.icon ?? Icons.shopping_bag_outlined,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      r.item.name ?? l10n.requestTextRemoved,
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(
                      <String?>[
                        r.trip.placeName?.resolve(locale),
                        role == RequestRole.customer
                            ? l10n.requestTravelerLine(otherName)
                            : l10n.requestCustomerLine(otherName),
                      ].nonNulls.reduce(l10n.joinDot),
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        if (r.orderStatus case final OrderStatus s)
                          OrderStatusChip(status: s)
                        else
                          RequestStatusChip(status: r.status),
                        if (_isMyTurn(ref)) const YourTurnTag(),
                        if (r.isSample)
                          Chip(
                            visualDensity: VisualDensity.compact,
                            avatar: const Icon(
                              Icons.science_outlined,
                              size: 16,
                            ),
                            label: Text(l10n.sampleDataTag),
                          ),
                        Text(
                          l10n.requestCardFee(fee),
                          style: theme.textTheme.bodySmall,
                        ),
                        if (unread > 0)
                          // A small pill (a Badge is too short for words
                          // with large text).
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              child: Text(
                                l10n.chatUnreadCount(unread),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.onPrimary,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Requests (3)" on the traveler's own trip page: opens the trip's
/// requests in a sheet.
class TripRequestsButton extends ConsumerWidget {
  const TripRequestsButton({required this.tripId, super.key});

  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    // Counts requests still in play (open or agreed). The list query
    // returns at most 20, so 20 shows as "20+"; no count while loading.
    final List<ItemRequest>? all = ref
        .watch(tripRequestsProvider(tripId))
        .value;
    final int? live = all
        ?.where((ItemRequest r) => r.status.isOpen || r.hasRunningOrder)
        .length;
    final String label = all == null || live == null
        ? l10n.requestTripRequestsAll
        : live >= RequestsRepository.pageSize
        ? l10n.requestTripRequestsMany
        : l10n.requestTripRequests(live);
    return OutlinedButton.icon(
      icon: const Icon(Icons.inbox_outlined),
      label: Text(label),
      onPressed: () => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => _TripRequestsSheet(tripId: tripId),
      ),
    );
  }
}

class _TripRequestsSheet extends ConsumerWidget {
  const _TripRequestsSheet({required this.tripId});

  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<List<ItemRequest>> list = ref.watch(
      tripRequestsProvider(tripId),
    );
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 8),
              child: Semantics(
                header: true,
                child: Text(
                  l10n.requestTripRequestsTitle,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ),
            Flexible(
              child: switch (list) {
                AsyncData(value: final List<ItemRequest> items)
                    when items.isEmpty =>
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      l10n.requestTripRequestsEmpty,
                      textAlign: TextAlign.center,
                    ),
                  ),
                AsyncData(value: final List<ItemRequest> items) =>
                  ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.all(16),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, int i) => RequestCard(
                      request: items[i],
                      role: RequestRole.traveler,
                    ),
                  ),
                AsyncError() => ErrorView(
                  onRetry: () => ref.invalidate(tripRequestsProvider(tripId)),
                ),
                _ => const Padding(
                  padding: EdgeInsets.all(24),
                  child: LoadingView(),
                ),
              },
            ),
          ],
        ),
      ),
    );
  }
}
