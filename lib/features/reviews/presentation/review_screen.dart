import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/clock_provider.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/routing/app_routes.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/state_views.dart';
import '../../orders/application/orders_providers.dart';
import '../../orders/domain/order.dart';
import '../../orders/presentation/order_widgets.dart';
import '../../profile/application/profile_providers.dart';
import '../../requests/application/requests_providers.dart';
import '../../requests/domain/item_request.dart';
import '../../requests/domain/request_form.dart' show RequestValidator;
import '../application/reviews_providers.dart';
import '../domain/review.dart';
import 'review_widgets.dart';
import 'reviews_section.dart' show reportReview;

/// Review the other person of a completed order, or read both reviews
/// (Phase 8, SPEC 17). Only the two people of the order can open it.
class ReviewScreen extends ConsumerWidget {
  const ReviewScreen({required this.orderId, super.key});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String? uid = ref.watch(currentUidProvider);
    final AsyncValue<Order?> order = ref.watch(orderProvider(orderId));
    RequestRole? roleIn(Order o) => uid == null
        ? null
        : uid == o.customerId
        ? RequestRole.customer
        : uid == o.travelerId
        ? RequestRole.traveler
        : null;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.reviewTitle)),
      body: SafeArea(
        child: switch (order) {
          AsyncData(value: final Order o) when roleIn(o) != null => _Body(
            order: o,
            role: roleIn(o)!,
          ),
          AsyncData() => EmptyView(
            icon: Icons.lock_outline,
            title: l10n.orderNotAvailable,
            message: l10n.requestNotAvailableHint,
            action: OutlinedButton(
              onPressed: () => context.go(AppRoutes.orders),
              child: Text(l10n.requestsTitle),
            ),
          ),
          AsyncError() => ErrorView(
            onRetry: () => ref.invalidate(orderProvider(orderId)),
          ),
          _ => const LoadingView(),
        },
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.order, required this.role});

  final Order order;
  final RequestRole role;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final OrderReviewKey key = (orderId: order.id, me: role);
    final DateTime? until = reviewDeadline(order);
    if (until == null) {
      return SingleChildScrollView(
        child: EmptyView(
          icon: Icons.star_outline_rounded,
          title: l10n.reviewNotYet,
          action: FilledButton(
            onPressed: () => backToOrder(context, order.id),
            child: Text(l10n.orderBack),
          ),
        ),
      );
    }
    ref.watch(momentProvider(until));
    final bool open = ref.watch(clockProvider)().isBefore(until);
    final bool gone = ref.watch(otherPersonGoneProvider(key));
    return switch (ref.watch(myReviewProvider(key))) {
      AsyncData(value: null) when open && gone => SingleChildScrollView(
        child: EmptyView(
          icon: Icons.person_off_outlined,
          title: l10n.reviewFailure(ReviewFailureCode.otherUnavailable.name),
          action: FilledButton(
            onPressed: () => backToOrder(context, order.id),
            child: Text(l10n.orderBack),
          ),
        ),
      ),
      AsyncData(:final Review? value) when value == null && open => _ReviewForm(
        order: order,
        role: role,
        until: until,
      ),
      AsyncData(:final Review? value) => _Written(
        order: order,
        role: role,
        mine: value,
        until: until,
      ),
      AsyncError() => ErrorView(
        onRetry: () => ref.invalidate(myReviewProvider(key)),
      ),
      _ => const LoadingView(),
    };
  }
}

/// After sending, or when the 7 days are over.
class _Written extends ConsumerWidget {
  const _Written({
    required this.order,
    required this.role,
    required this.mine,
    required this.until,
  });

  final Order order;
  final RequestRole role;
  final Review? mine;
  final DateTime until;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final Review? my = mine;
    final OrderReviewKey key = (orderId: order.id, me: role);
    final AsyncValue<Review?> other = ref.watch(otherReviewProvider(key));
    final bool waiting = my?.state == ReviewState.waiting;
    Widget title(String text) => Padding(
      padding: const EdgeInsetsDirectional.only(top: 20),
      child: Semantics(
        header: true,
        child: Text(text, style: theme.textTheme.titleMedium),
      ),
    );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        if (waiting)
          Card(
            margin: EdgeInsets.zero,
            color: theme.colorScheme.primaryContainer,
            child: ListTile(
              textColor: theme.colorScheme.onPrimaryContainer,
              iconColor: theme.colorScheme.onPrimaryContainer,
              leading: const Icon(Icons.schedule),
              title: Text(
                l10n.reviewSaved(
                  Formatters.date(context, my?.revealAt ?? until),
                ),
              ),
            ),
          ),
        if (my == null) Text(l10n.reviewTimeOver),
        if (my != null) ...<Widget>[
          title(l10n.reviewYours),
          if (my.state == ReviewState.hidden) Text(l10n.reviewHiddenByTeam),
          ReviewTile(review: my),
        ],
        if (!waiting) ...<Widget>[
          title(l10n.reviewTheirs),
          switch (other) {
            AsyncData(value: final Review r) => ReviewTile(
              review: r,
              onReport: () => reportReview(context, ref, r),
            ),
            AsyncData() => Padding(
              padding: const EdgeInsetsDirectional.only(top: 8),
              child: Text(l10n.reviewTheirsNone),
            ),
            AsyncError() => InlineError(l10n.errorGeneric),
            _ => const Padding(
              padding: EdgeInsets.all(12),
              child: LinearProgressIndicator(),
            ),
          },
        ],
        const SizedBox(height: 24),
        OutlinedButton(
          onPressed: () => backToOrder(context, order.id),
          child: Text(l10n.orderBack),
        ),
      ],
    );
  }
}

class _ReviewForm extends ConsumerStatefulWidget {
  const _ReviewForm({
    required this.order,
    required this.role,
    required this.until,
  });

  final Order order;
  final RequestRole role;
  final DateTime until;

  @override
  ConsumerState<_ReviewForm> createState() => _ReviewFormState();
}

class _ReviewFormState extends ConsumerState<_ReviewForm> {
  final TextEditingController _text = TextEditingController();
  final Map<ReviewScore, int> _scores = <ReviewScore, int>{};
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ReviewDraft draft = ReviewDraft(
      scores: Map<ReviewScore, int>.of(_scores),
      text: _text.text,
    );
    final String? wrong = !draft.isComplete
        ? l10n.reviewStarsNeeded
        : RequestValidator.hasContactOrLink(_text.text)
        ? l10n.reviewFailure(ReviewFailureCode.contactInfo.name)
        : null;
    setState(() => _error = wrong);
    if (wrong != null) return;
    setState(() => _busy = true);
    // The page changes by itself when the review is saved, and this form is
    // gone then.
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      final bool published = await ref.read(reviewActionsProvider).submit((
        orderId: widget.order.id,
        me: widget.role,
      ), draft);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              published ? l10n.reviewPublished : l10n.reviewSavedShort,
            ),
          ),
        );
    } on ReviewFailure catch (e) {
      if (mounted) setState(() => _error = l10n.reviewFailure(e.code.name));
    } on Object {
      if (mounted) setState(() => _error = l10n.errorGeneric);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ItemRequest? request = ref
        .watch(requestProvider(widget.order.id))
        .value;
    final String? name = widget.role == RequestRole.customer
        ? request?.trip.traveler.displayName
        : request?.customer.displayName;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(
            name == null ? l10n.reviewAskTitle : l10n.reviewAskPerson(name),
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        const SizedBox(height: 4),
        Text(l10n.reviewUntil(Formatters.dayTime(context, widget.until))),
        const SizedBox(height: 16),
        for (final ReviewScore s in ReviewScore.values)
          StarInput(
            name: l10n.reviewScoreName(s.name),
            value: _scores[s] ?? 0,
            onChanged: _busy
                ? null
                : (int v) => setState(() {
                    _scores[s] = v;
                    _error = null;
                  }),
          ),
        const SizedBox(height: 8),
        TextField(
          controller: _text,
          enabled: !_busy,
          maxLength: ReviewRules.textMax,
          minLines: 3,
          maxLines: 6,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: l10n.reviewText,
            helperText: l10n.reviewTextHint,
            helperMaxLines: 4,
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.reviewHiddenHint(Formatters.date(context, widget.until)),
          style: Theme.of(context).textTheme.bodySmall,
        ),
        InlineError(_error),
        const SizedBox(height: 16),
        BusyButton(label: l10n.reviewSend, busy: _busy, onPressed: _send),
      ],
    );
  }
}
