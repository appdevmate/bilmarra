import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/routing/app_routes.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/state_views.dart';
import '../../profile/application/profile_providers.dart';
import '../../trips/presentation/trip_labels.dart';
import '../application/requests_providers.dart';
import '../data/requests_repository.dart';
import '../domain/item_request.dart';
import 'request_labels.dart';

/// The Orders tab (طلباتي) in Phase 5: requests the user sent ("I asked")
/// and requests on the user's trips ("For my trips"). Phase 7 adds order
/// progress to agreed requests here.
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

/// The newest 20 live, then older pages on "Load more" (cursor paging).
class _RequestList extends ConsumerStatefulWidget {
  const _RequestList({required this.box});

  final RequestBox box;

  @override
  ConsumerState<_RequestList> createState() => _RequestListState();
}

class _RequestListState extends ConsumerState<_RequestList> {
  final List<ItemRequest> _older = <ItemRequest>[];
  bool _hasMore = true;
  bool _loading = false;
  bool _failed = false;

  Future<void> _loadMore(List<ItemRequest> shown) async {
    final String? uid = ref.read(currentUidProvider);
    if (uid == null || shown.isEmpty) return;
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final RequestPage page = await ref
          .read(requestsRepositoryProvider)
          .fetchOlder(uid, widget.box, shown.last);
      if (!mounted) return;
      setState(() {
        final Set<String> seen = <String>{
          for (final ItemRequest r in shown) r.id,
        };
        _older.addAll(
          page.items.where((ItemRequest r) => !seen.contains(r.id)),
        );
        _hasMore = page.hasMore;
      });
    } on Object {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<List<ItemRequest>> first = ref.watch(
      requestBoxProvider(widget.box),
    );
    final bool sent = widget.box == RequestBox.sent;
    return switch (first) {
      AsyncData(value: final List<ItemRequest> list) when list.isEmpty =>
        EmptyView(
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
      AsyncData(value: final List<ItemRequest> list) => _buildList(
        context,
        <ItemRequest>[...list, ..._older],
        canPage: list.length == RequestsRepository.pageSize,
      ),
      AsyncError() => ErrorView(
        onRetry: () => ref.invalidate(requestBoxProvider(widget.box)),
      ),
      _ => const LoadingView(),
    };
  }

  Widget _buildList(
    BuildContext context,
    List<ItemRequest> items, {
    required bool canPage,
  }) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool showMore = canPage && _hasMore;
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: items.length + (showMore ? 1 : 0),
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (BuildContext context, int i) {
        if (i == items.length) {
          return Column(
            children: <Widget>[
              if (_failed) InlineError(l10n.requestsLoadMoreFailed),
              const SizedBox(height: 8),
              _loading
                  ? const Center(child: CircularProgressIndicator())
                  : OutlinedButton(
                      onPressed: () => _loadMore(items),
                      child: Text(l10n.loadMore),
                    ),
            ],
          );
        }
        return RequestCard(
          request: items[i],
          role: widget.box == RequestBox.sent
              ? RequestRole.customer
              : RequestRole.traveler,
        );
      },
    );
  }
}

/// One request in a list: item, place, other person, fee, status.
class RequestCard extends StatelessWidget {
  const RequestCard({required this.request, required this.role, super.key});

  final ItemRequest request;
  final RequestRole role;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final Locale locale = Localizations.localeOf(context);
    final ItemRequest r = request;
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
                      l10n.joinDot(
                        r.trip.placeName?.resolve(locale) ?? '—',
                        role == RequestRole.customer
                            ? l10n.requestTravelerLine(otherName)
                            : l10n.requestCustomerLine(otherName),
                      ),
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        RequestStatusChip(status: r.status),
                        Text(
                          l10n.requestCardFee(fee),
                          style: theme.textTheme.bodySmall,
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
    final int count =
        ref.watch(tripRequestsProvider(tripId)).value?.length ?? 0;
    return OutlinedButton.icon(
      icon: const Icon(Icons.inbox_outlined),
      label: Text(l10n.requestTripRequests(count)),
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
