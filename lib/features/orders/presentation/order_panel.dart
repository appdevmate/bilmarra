import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/routing/app_routes.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/user_text.dart';
import '../../requests/domain/item_request.dart' show RequestRole;
import '../../reviews/presentation/review_widgets.dart';
import '../application/orders_providers.dart';
import '../domain/order.dart';
import 'order_labels.dart';
import 'order_widgets.dart';

/// The order on the request page (Phase 7): where it is, who acts next, the
/// time limit, the meeting point and the progress list. The buttons are in
/// OrderActionsBar.
class OrderPanel extends ConsumerWidget {
  const OrderPanel({
    required this.orderId,
    required this.role,
    this.closeText,
    super.key,
  });

  final String orderId;
  final RequestRole role;

  /// Why a cancelled or expired order ended, already in the user's
  /// language.
  final String? closeText;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return switch (ref.watch(orderProvider(orderId))) {
      AsyncData(value: final Order o) => _Panel(
        order: o,
        role: role,
        closeText: closeText,
      ),
      AsyncData() => InlineError(l10n.orderNotAvailable),
      AsyncError() => _LoadError(
        onRetry: () => ref.invalidate(orderProvider(orderId)),
      ),
      _ => const Padding(padding: EdgeInsets.all(24), child: LoadingView()),
    };
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        InlineError(l10n.errorGeneric),
        TextButton(onPressed: onRetry, child: Text(l10n.retry)),
      ],
    );
  }
}

class _Panel extends ConsumerWidget {
  const _Panel({required this.order, required this.role, this.closeText});

  final Order order;
  final RequestRole role;
  final String? closeText;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Order o = order;
    final OrderOptions options = watchOrderOptions(ref, o, role);
    final AsyncValue<List<OrderEvent>> events = ref.watch(
      orderEventsProvider(o.id),
    );
    final bool receipt =
        role == RequestRole.traveler && o.status.isAfterPurchase;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _StatusCard(
          order: o,
          role: role,
          options: options,
          closeText: closeText,
        ),
        if (receipt)
          Padding(
            padding: const EdgeInsetsDirectional.only(top: 12),
            child: OutlinedButton.icon(
              icon: const Icon(Icons.receipt_long_outlined),
              label: Text(l10n.orderReceiptAction),
              onPressed: () => context.push(AppRoutes.requestChat(o.id)),
            ),
          ),
        if (o.status == OrderStatus.completed)
          Padding(
            padding: const EdgeInsetsDirectional.only(top: 12),
            child: OrderReviewCard(order: o, role: role),
          ),
        if (options.canSetMeeting)
          Padding(
            padding: const EdgeInsetsDirectional.only(top: 12),
            child: _MeetingCard(order: o, role: role, options: options),
          ),
        Padding(
          padding: const EdgeInsetsDirectional.only(top: 20, bottom: 6),
          child: Semantics(
            header: true,
            child: Text(
              l10n.orderProgressTitle,
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ),
        switch (events) {
          AsyncData(value: final List<OrderEvent> list) => Column(
            children: <Widget>[
              for (final OrderStep s in buildOrderSteps(o.status, list))
                _StepRow(step: s),
            ],
          ),
          AsyncError() => _LoadError(
            onRetry: () => ref.invalidate(orderEventsProvider(o.id)),
          ),
          _ => const Padding(
            padding: EdgeInsets.all(12),
            child: LinearProgressIndicator(),
          ),
        },
      ],
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.order,
    required this.role,
    required this.options,
    this.closeText,
  });

  final Order order;
  final RequestRole role;
  final OrderOptions options;
  final String? closeText;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final OrderStatus s = order.status;
    final (Color back, Color front) = switch (s) {
      OrderStatus.disputed => (colors.errorContainer, colors.onErrorContainer),
      OrderStatus.cancelled ||
      OrderStatus.expired => (colors.surfaceContainerHighest, colors.onSurface),
      _ => (colors.primaryContainer, colors.onPrimaryContainer),
    };
    final String next = s.next(l10n, role);
    final String? deadline = orderDeadlineText(
      context,
      order,
      role,
      late: options.late,
    );
    final bool turn = isOrderTurn(s, role) && !options.late && !options.early;
    TextStyle? body([FontWeight? w]) =>
        theme.textTheme.bodyMedium?.copyWith(color: front, fontWeight: w);
    return Semantics(
      liveRegion: true,
      child: Card(
        margin: EdgeInsets.zero,
        color: back,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(s.icon, color: front),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: <Widget>[
                    Text(
                      s.label(l10n),
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: front,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (turn) const YourTurnTag(),
                    if (next.isNotEmpty) Text(next, style: body()),
                    if (closeText != null && s != OrderStatus.completed)
                      Text(closeText!, style: body()),
                    if (deadline != null)
                      Text(deadline, style: body(FontWeight.w600)),
                    // A finished order needs no fee or safety reminder.
                    if (!s.isFinal) ...<Widget>[
                      Text(
                        l10n.requestAgreedTitle(
                          Formatters.qar(context, order.agreedFeeQar),
                        ),
                        style: body(FontWeight.w600),
                      ),
                      if (s.isBeforePurchase)
                        Text(l10n.requestSafetyNote, style: body()),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MeetingCard extends ConsumerStatefulWidget {
  const _MeetingCard({
    required this.order,
    required this.role,
    required this.options,
  });

  final Order order;
  final RequestRole role;
  final OrderOptions options;

  @override
  ConsumerState<_MeetingCard> createState() => _MeetingCardState();
}

class _MeetingCardState extends ConsumerState<_MeetingCard> {
  bool _busy = false;

  Future<void> _agree() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      await ref.read(orderActionsProvider).agreeMeetingPoint(widget.order);
    } on Object catch (e) {
      if (mounted) showOrderMessage(context, orderErrorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final Locale locale = Localizations.localeOf(context);
    final MeetingPoint? m = widget.order.meetingPoint;
    final String? place = m?.placeName?.resolve(locale);
    final String? area = m?.areaName?.resolve(locale);
    void open() => context.push(AppRoutes.orderMeeting(widget.order.id));
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(Icons.place_outlined, color: theme.colorScheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      l10n.orderMeetingTitle,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (m == null)
              Text(l10n.orderMeetingNone)
            else ...<Widget>[
              if (m.address != null)
                UserText(m.address!, style: theme.textTheme.bodyLarge)
              else
                Text(
                  <String?>[place, area].nonNulls.join(' · '),
                  style: theme.textTheme.bodyLarge,
                ),
              if (m.meetAt != null)
                Text(Formatters.dayTime(context, m.meetAt!)),
              if (m.note != null)
                Text(l10n.orderMeetingNoteLine(UserText.isolate(m.note!))),
              if (m.agreed)
                Semantics(liveRegion: true, child: const _AgreedLabel())
              else
                Text(
                  m.byRole == widget.role
                      ? l10n.orderMeetingWaiting
                      : l10n.orderMeetingAsk,
                  style: theme.textTheme.bodySmall,
                ),
            ],
            // Not at the customer's own address.
            if (m?.address == null)
              Text(l10n.orderMeetingSafety, style: theme.textTheme.bodySmall),
            if (widget.options.canAgreeMeeting)
              BusyButton(
                label: l10n.orderMeetingAgree,
                busy: _busy,
                onPressed: _agree,
              ),
            OutlinedButton(
              onPressed: _busy ? null : open,
              child: Text(
                m == null ? l10n.orderMeetingSuggest : l10n.orderMeetingChange,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.step});

  final OrderStep step;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final bool upcoming = step.state == OrderStepState.upcoming;
    final bool current = step.state == OrderStepState.current;
    return MergeSemantics(
      child: Semantics(
        value: l10n.orderStepState(step.state.name),
        child: Padding(
          padding: const EdgeInsetsDirectional.only(bottom: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(
                upcoming
                    ? Icons.radio_button_unchecked
                    : current
                    ? step.status.icon
                    : step.status == OrderStatus.cancelled ||
                          step.status == OrderStatus.expired
                    ? step.status.icon
                    : Icons.check_circle,
                size: 20,
                color: upcoming ? colors.outline : step.status.color(colors),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      step.status.label(l10n),
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: upcoming ? colors.onSurfaceVariant : null,
                        fontWeight: current ? FontWeight.w700 : null,
                      ),
                    ),
                    if (step.at != null)
                      Text(
                        Formatters.dayTime(context, step.at!),
                        style: theme.textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "You both agreed.": a filled label with a check mark, so it stands out
/// from the details above it.
class _AgreedLabel extends StatelessWidget {
  const _AgreedLabel();

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color color = theme.colorScheme.onPrimaryContainer;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: <Widget>[
              Icon(Icons.check_circle, color: color),
              Flexible(
                child: Text(
                  AppLocalizations.of(context).orderMeetingAgreed,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
