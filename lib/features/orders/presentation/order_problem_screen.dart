import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/state_views.dart';
import '../../requests/domain/item_request.dart' show RequestRole;
import '../../requests/domain/request_form.dart' show RequestValidator;
import '../application/orders_providers.dart';
import '../domain/order.dart';
import 'order_labels.dart';
import 'order_widgets.dart';

/// Report a problem, or see the open one (owner decision D4): the order is
/// on hold until the person who reported it takes it back, the customer
/// says "I got it", or an admin decides (Phase 9).
class OrderProblemScreen extends StatefulWidget {
  const OrderProblemScreen({required this.orderId, super.key});

  final String orderId;

  @override
  State<OrderProblemScreen> createState() => _OrderProblemScreenState();
}

/// What the user typed. The page keeps it: when the other person reports
/// first, the form moves to "add your side" and the words stay (BLM-T-0081).
class _ProblemDraft {
  final TextEditingController note = TextEditingController();
  DisputeReason? reason;
}

class _OrderProblemScreenState extends State<OrderProblemScreen> {
  final _ProblemDraft _draft = _ProblemDraft();

  @override
  void dispose() {
    _draft.note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => OrderStepScreen(
    orderId: widget.orderId,
    title: AppLocalizations.of(context).orderProblemTitle,
    isOpen: (Order o, OrderOptions can) =>
        o.dispute != null || can.canReportProblem,
    doneMessage: (Order before, Order after, RequestRole role) {
      final AppLocalizations l10n = AppLocalizations.of(context);
      if (before.dispute == null) {
        // Reported by the other person or the system: stay and show it.
        return after.dispute?.openedBy == role ? l10n.orderProblemSent : null;
      }
      return after.dispute == null && !after.status.isFinal
          ? l10n.orderProblemWithdrawn
          : null;
    },
    builder: (Order o, RequestRole role, OrderOptions can) => o.dispute == null
        ? ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              _ProblemForm(order: o, role: role, draft: _draft),
            ],
          )
        : _OpenProblem(order: o, role: role, can: can, draft: _draft),
  );
}

/// Reason and note: to report a problem, or (when one is open) to add this
/// person's side.
class _ProblemForm extends ConsumerStatefulWidget {
  const _ProblemForm({
    required this.order,
    required this.role,
    required this.draft,
  });

  final Order order;
  final RequestRole role;
  final _ProblemDraft draft;

  @override
  ConsumerState<_ProblemForm> createState() => _ProblemFormState();
}

class _ProblemFormState extends ConsumerState<_ProblemForm> {
  bool _busy = false;
  String? _error;

  TextEditingController get _note => widget.draft.note;
  DisputeReason? get _reason => widget.draft.reason;

  Future<void> _send() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final DisputeReason? reason = _reason;
    final String? wrong = reason == null
        ? l10n.orderProblemReasonNeeded
        : RequestValidator.hasContactOrLink(_note.text)
        ? l10n.requestErrorContact
        : null;
    setState(() => _error = wrong);
    if (wrong != null) return;
    final OrderActions actions = ref.read(orderActionsProvider);
    final bool report = widget.order.dispute == null;
    setState(() => _busy = true);
    try {
      if (report) {
        await actions.openDispute(widget.order, reason!, _note.text);
      } else {
        await actions.addStatement(widget.order, reason!, _note.text);
      }
      if (!mounted) return;
      if (report) {
        OrderStepScreen.finish(context, l10n.orderProblemSent);
      } else {
        showOrderMessage(context, l10n.orderProblemSideAdded);
      }
    } on Object catch (e) {
      if (mounted) setState(() => _error = orderErrorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final bool report = widget.order.dispute == null;
    // The first three are about getting the item: only for the customer.
    final List<DisputeReason> reasons = widget.role == RequestRole.customer
        ? DisputeReason.values
        : DisputeReason.values.skip(3).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(report ? l10n.orderProblemBody : l10n.orderProblemAddSideBody),
        const SizedBox(height: 16),
        Semantics(
          header: true,
          child: Text(
            l10n.orderProblemWhat,
            style: theme.textTheme.titleMedium,
          ),
        ),
        RadioGroup<DisputeReason>(
          groupValue: _reason,
          onChanged: (DisputeReason? v) =>
              setState(() => widget.draft.reason = v),
          child: Column(
            children: <Widget>[
              for (final DisputeReason r in reasons)
                RadioListTile<DisputeReason>(
                  contentPadding: EdgeInsets.zero,
                  value: r,
                  title: Text(r.label(l10n)),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _note,
          maxLength: OrderRules.disputeNoteMax,
          minLines: 2,
          maxLines: 5,
          decoration: InputDecoration(labelText: l10n.orderProblemNote),
        ),
        InlineError(_error),
        const SizedBox(height: 16),
        BusyButton(
          label: report ? l10n.orderProblemReport : l10n.orderSend,
          busy: _busy,
          onPressed: _send,
        ),
      ],
    );
  }
}

class _OpenProblem extends ConsumerStatefulWidget {
  const _OpenProblem({
    required this.order,
    required this.role,
    required this.can,
    required this.draft,
  });

  final Order order;
  final RequestRole role;
  final OrderOptions can;
  final _ProblemDraft draft;

  @override
  ConsumerState<_OpenProblem> createState() => _OpenProblemState();
}

class _OpenProblemState extends ConsumerState<_OpenProblem> {
  bool _busy = false;

  /// The loader is on "I got it", because that one was tapped.
  bool _receipt = false;

  Future<void> _run(
    Future<void> Function() action, {
    bool receipt = false,
  }) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _receipt = receipt;
    });
    try {
      await action();
      if (mounted) OrderStepScreen.finish(context, l10n.orderProblemWithdrawn);
    } on Object catch (e) {
      if (mounted) showOrderMessage(context, orderErrorText(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _withdraw() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool ok = await confirmOrderStep(
      context,
      title: l10n.orderProblemWithdrawTitle,
      body: l10n.orderProblemWithdrawBody,
      yes: l10n.orderProblemWithdraw,
    );
    if (!ok || !mounted) return;
    await _run(
      () => ref.read(orderActionsProvider).withdrawDispute(widget.order),
    );
  }

  Future<void> _gotIt() async {
    if (!await confirmGotIt(context) || !mounted) return;
    await _run(
      () => ref.read(orderActionsProvider).confirmReceipt(widget.order),
      receipt: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final OrderDispute d = widget.order.dispute!;
    final RequestRole other = widget.role == RequestRole.customer
        ? RequestRole.traveler
        : RequestRole.customer;
    final String who = d.openedBy == widget.role
        ? l10n.orderProblemByYou
        : switch (d.openedBy) {
            RequestRole.customer => l10n.orderProblemByCustomer,
            RequestRole.traveler => l10n.orderProblemByTraveler,
            null => l10n.orderProblemBySystem,
          };
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        Text(who, style: theme.textTheme.titleMedium),
        if (d.reason != null) Text(d.reason!.shown(l10n)),
        if (d.openedAt != null)
          Text(
            Formatters.dayTime(context, d.openedAt!),
            style: theme.textTheme.bodySmall,
          ),
        const SizedBox(height: 12),
        Text(l10n.orderProblemWait),
        // Reporting is not "adding a side": only the other person does that.
        if (d.openedBy != widget.role && d.answeredBy(widget.role))
          Text(l10n.orderProblemSideAdded),
        if (d.openedBy != other && d.answeredBy(other))
          Text(l10n.orderProblemOtherAdded),
        if (widget.can.canWithdraw) ...<Widget>[
          const SizedBox(height: 16),
          BusyButton(
            label: l10n.orderProblemWithdraw,
            busy: _busy && !_receipt,
            onPressed: _busy ? null : _withdraw,
          ),
        ],
        if (widget.can.canConfirmReceipt) ...<Widget>[
          const SizedBox(height: 16),
          BusyButton(
            label: l10n.orderGotItAction,
            outlined: widget.can.canWithdraw,
            busy: _busy && _receipt,
            onPressed: _busy ? null : _gotIt,
          ),
        ],
        if (widget.can.canAddStatement) ...<Widget>[
          const SizedBox(height: 24),
          Semantics(
            header: true,
            child: Text(
              l10n.orderProblemAddSide,
              style: theme.textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: 4),
          _ProblemForm(
            order: widget.order,
            role: widget.role,
            draft: widget.draft,
          ),
        ],
      ],
    );
  }
}
