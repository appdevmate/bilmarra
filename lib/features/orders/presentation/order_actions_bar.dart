import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/routing/app_routes.dart';
import '../../requests/domain/item_request.dart' show RequestRole;
import '../../../shared/widgets/state_views.dart';
import '../application/orders_providers.dart';
import '../domain/order.dart';
import 'order_labels.dart';
import 'order_widgets.dart';

enum _MenuItem { gotIt, cancel, problem }

/// The control that started an action.
enum _From { main, second, menu }

/// The buttons of an order at the bottom of its page: one main button for
/// the person who acts next, and a menu for the rest. Every action shows a
/// loader until the backend answers.
class OrderActionsBar extends ConsumerStatefulWidget {
  const OrderActionsBar({required this.orderId, required this.role, super.key});

  final String orderId;
  final RequestRole role;

  @override
  ConsumerState<OrderActionsBar> createState() => _OrderActionsBarState();
}

class _OrderActionsBarState extends ConsumerState<OrderActionsBar> {
  bool _busy = false;

  /// Where the user tapped: the loader shows there.
  _From _from = _From.main;

  Future<void> _run(
    Future<void> Function() action, {
    String? done,
    _From from = _From.main,
  }) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _from = from;
    });
    try {
      await action();
      if (mounted && done != null) showOrderMessage(context, done);
    } on Object catch (e) {
      if (mounted) showOrderMessage(context, orderErrorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  OrderActions get _actions => ref.read(orderActionsProvider);

  Future<void> _buy(Order o, {_From from = _From.main}) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool ok = await confirmOrderStep(
      context,
      title: l10n.orderBuyTitle,
      body: l10n.orderBuyBody,
      yes: l10n.orderBuyAction,
    );
    if (!ok || !mounted) return;
    await _run(
      () => _actions.advance(o, OrderStatus.itemPurchased),
      from: from,
    );
  }

  Future<void> _gotIt(Order o, {_From from = _From.main}) async {
    if (!await confirmGotIt(context) || !mounted) return;
    await _run(() => _actions.confirmReceipt(o), from: from);
  }

  Future<void> _cancel(Order o, {_From from = _From.main}) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final OrderCancelReason? reason = await showDialog<OrderCancelReason>(
      context: context,
      builder: (_) => const _CancelDialog(),
    );
    if (reason == null || !mounted) return;
    await _run(
      () => _actions.cancel(o, reason),
      done: l10n.orderCancelled,
      from: from,
    );
  }

  void _openProblem(Order o) => context.push(AppRoutes.orderProblem(o.id));

  void _onMenu(Order o, _MenuItem item, _From from) => switch (item) {
    _MenuItem.gotIt => _gotIt(o, from: from),
    _MenuItem.cancel => _cancel(o, from: from),
    _MenuItem.problem => _openProblem(o),
  };

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Order? o = ref.watch(orderProvider(widget.orderId)).value;
    if (o == null) return const SizedBox.shrink();
    final OrderOptions can = watchOrderOptions(ref, o, widget.role);
    final bool hasProblem = o.dispute != null;

    final (String, VoidCallback?)? main = can.canAccept
        ? (
            l10n.orderAcceptAction,
            () => _run(() => _actions.advance(o, OrderStatus.travelerAccepted)),
          )
        // Shown but not active: the card says when shopping opens.
        : can.early && !can.late
        ? (l10n.orderShopAction, null)
        : can.canShop
        ? (
            l10n.orderShopAction,
            () => _run(() => _actions.advance(o, OrderStatus.shopping)),
          )
        : can.canBuy
        ? (l10n.orderBuyAction, () => _buy(o))
        : can.canArrive
        ? (
            l10n.orderArriveAction,
            () => _run(() => _actions.advance(o, OrderStatus.readyForHandover)),
          )
        : can.canTypeCode
        ? (
            l10n.orderTypeCodeAction,
            () => context.push(AppRoutes.orderHandover(o.id)),
          )
        : can.canShowCode
        ? (
            l10n.orderShowCodeAction,
            () => context.push(AppRoutes.orderHandover(o.id)),
          )
        : o.status == OrderStatus.delivered && can.canConfirmReceipt
        ? (l10n.orderGotItAction, () => _gotIt(o))
        : hasProblem
        ? (l10n.orderProblemSee, () => _openProblem(o))
        : null;

    final List<(_MenuItem, IconData, String)> menu =
        <(_MenuItem, IconData, String)>[
          if (can.canConfirmReceipt && o.status != OrderStatus.delivered)
            (_MenuItem.gotIt, Icons.thumb_up_outlined, l10n.orderGotItAction),
          if (can.canReportProblem)
            (
              _MenuItem.problem,
              Icons.report_problem_outlined,
              l10n.orderProblemReport,
            ),
          if (can.canCancel)
            (_MenuItem.cancel, Icons.cancel_outlined, l10n.orderCancelAction),
        ];
    if (main == null && menu.isEmpty) return const SizedBox.shrink();
    // One action only: a plain button is easier to find than a menu.
    final (_MenuItem, IconData, String)? only = main == null && menu.length == 1
        ? menu.single
        : null;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: only != null
                      ? BusyButton(
                          label: only.$3,
                          outlined: true,
                          busy: _busy,
                          onPressed: () => _onMenu(o, only.$1, _From.main),
                        )
                      : main == null
                      ? const SizedBox.shrink()
                      : BusyButton(
                          label: main.$1,
                          busy: _busy && _from == _From.main,
                          onPressed: _busy ? null : main.$2,
                        ),
                ),
                if (_busy && _from == _From.menu && only == null)
                  SizedBox.square(
                    dimension: 48,
                    child: Center(
                      child: SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          semanticsLabel: l10n.loading,
                        ),
                      ),
                    ),
                  )
                else if (menu.isNotEmpty && only == null)
                  PopupMenuButton<_MenuItem>(
                    tooltip: l10n.orderMore,
                    enabled: !_busy,
                    onSelected: (_MenuItem i) => _onMenu(o, i, _From.menu),
                    itemBuilder: (_) => <PopupMenuEntry<_MenuItem>>[
                      for (final (_MenuItem i, IconData icon, String text)
                          in menu)
                        PopupMenuItem<_MenuItem>(
                          value: i,
                          child: ListTile(
                            leading: Icon(icon),
                            title: Text(text),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
            // Shopping is optional: the item can be marked bought at once.
            if (can.canShop && can.canBuy)
              BusyButton(
                label: l10n.orderBuyAction,
                outlined: true,
                busy: _busy && _from == _From.second,
                onPressed: _busy ? null : () => _buy(o, from: _From.second),
              ),
          ],
        ),
      ),
    );
  }
}

class _CancelDialog extends StatefulWidget {
  const _CancelDialog();

  @override
  State<_CancelDialog> createState() => _CancelDialogState();
}

class _CancelDialogState extends State<_CancelDialog> {
  OrderCancelReason? _reason;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    return AlertDialog(
      title: Text(l10n.orderCancelTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(l10n.orderCancelBody),
            const SizedBox(height: 12),
            Text(
              l10n.orderCancelReasonTitle,
              style: Theme.of(context).textTheme.titleSmall,
            ),
            RadioGroup<OrderCancelReason>(
              groupValue: _reason,
              onChanged: (OrderCancelReason? v) => setState(() => _reason = v),
              child: Column(
                children: <Widget>[
                  for (final OrderCancelReason r in OrderCancelReason.values)
                    RadioListTile<OrderCancelReason>(
                      contentPadding: EdgeInsets.zero,
                      value: r,
                      title: Text(r.label(l10n)),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.requestKeep),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: colors.error,
            foregroundColor: colors.onError,
          ),
          onPressed: _reason == null
              ? null
              : () => Navigator.of(context).pop(_reason),
          child: Text(l10n.orderCancelAction),
        ),
      ],
    );
  }
}
