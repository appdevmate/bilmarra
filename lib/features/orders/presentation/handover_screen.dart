import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/clock_provider.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../shared/utils/digits.dart';
import '../../../shared/widgets/state_views.dart';
import '../../requests/domain/item_request.dart' show RequestRole;
import '../application/orders_providers.dart';
import '../domain/order.dart';
import '../domain/order_failure.dart';
import 'order_labels.dart';
import 'order_widgets.dart';

/// Delivery code (SPEC 15). The customer shows it after getting the item;
/// the traveler types it. The backend checks it.
class HandoverScreen extends StatelessWidget {
  const HandoverScreen({required this.orderId, super.key});

  final String orderId;

  @override
  Widget build(BuildContext context) => OrderStepScreen(
    orderId: orderId,
    title: AppLocalizations.of(context).orderCodeTitle,
    isOpen: (Order o, OrderOptions can) => can.canShowCode || can.canTypeCode,
    // The code was typed, or the customer tapped "I got it": both people
    // go back to the order.
    doneMessage: (_, Order after, _) => after.status.isHandedOver
        ? AppLocalizations.of(context).orderDelivered
        : null,
    builder: (Order o, RequestRole role, _) => role == RequestRole.customer
        ? _ShowCode(order: o)
        : _TypeCode(order: o),
  );
}

class _ShowCode extends ConsumerStatefulWidget {
  const _ShowCode({required this.order});

  final Order order;

  @override
  ConsumerState<_ShowCode> createState() => _ShowCodeState();
}

class _ShowCodeState extends ConsumerState<_ShowCode> {
  bool _loading = false;
  bool _confirming = false;
  Object? _error;
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && ref.read(deliveryCodeProvider(widget.order.id)) != null) {
        setState(() {});
      }
    });
    // A live code is shown again; otherwise ask for one.
    if (_left(ref.read(deliveryCodeProvider(widget.order.id))) ==
        Duration.zero) {
      unawaited(Future<void>.microtask(_newCode));
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  Duration _left(DeliveryCode? c) {
    if (c == null || c.orderVersion != widget.order.version) {
      return Duration.zero;
    }
    final Duration d = c.expiresAt.difference(ref.read(clockProvider)());
    return d.isNegative ? Duration.zero : d;
  }

  Future<void> _newCode() async {
    if (!mounted || _loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref
          .read(deliveryCodeProvider(widget.order.id).notifier)
          .request(widget.order.version);
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _gotIt() async {
    if (!await confirmGotIt(context) || !mounted) return;
    final AppLocalizations l10n = AppLocalizations.of(context);
    setState(() => _confirming = true);
    try {
      await ref.read(orderActionsProvider).confirmReceipt(widget.order);
      if (mounted) OrderStepScreen.finish(context, l10n.orderDelivered);
    } on Object catch (e) {
      if (mounted) showOrderMessage(context, orderErrorText(l10n, e));
    } finally {
      if (mounted) setState(() => _confirming = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final DeliveryCode? code = ref.watch(deliveryCodeProvider(widget.order.id));
    final Duration left = _left(code);
    final bool live = code != null && left > Duration.zero;
    final Object? error = _error;
    final bool locked =
        error is OrderFailure && error.code == OrderFailureCode.codeLocked;
    final String clock =
        '${left.inMinutes}:${(left.inSeconds % 60).toString().padLeft(2, '0')}';
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        Card(
          margin: EdgeInsets.zero,
          color: theme.colorScheme.tertiaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              l10n.orderCodeWarning,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onTertiaryContainer,
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        if (_loading)
          const SizedBox(height: 96, child: LoadingView())
        else if (live) ...<Widget>[
          Semantics(
            liveRegion: true,
            label: l10n.orderCodeSemantics(code.code.split('').join(' ')),
            excludeSemantics: true,
            // Always left to right, and shrunk (not cut) with large text.
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${code.code.substring(0, 3)} ${code.code.substring(3)}',
                  style: theme.textTheme.displayLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: 4,
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.orderCodeLeft(clock),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge,
          ),
        ] else if (error == null)
          Text(
            l10n.orderCodeExpired,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
        if (error != null && !_loading)
          InlineError(orderErrorText(l10n, error)),
        const SizedBox(height: 24),
        if (!locked) ...<Widget>[
          OutlinedButton.icon(
            icon: const Icon(Icons.refresh),
            label: Text(l10n.orderCodeNew),
            onPressed: _loading || _confirming ? null : _newCode,
          ),
          const SizedBox(height: 4),
          Text(
            l10n.orderCodeNewHint,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 24),
        ],
        Text(l10n.orderCodeCannot, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        BusyButton(
          label: l10n.orderGotItAction,
          busy: _confirming,
          onPressed: _loading ? null : _gotIt,
        ),
      ],
    );
  }
}

class _TypeCode extends ConsumerStatefulWidget {
  const _TypeCode({required this.order});

  final Order order;

  @override
  ConsumerState<_TypeCode> createState() => _TypeCodeState();
}

class _TypeCodeState extends ConsumerState<_TypeCode> {
  final TextEditingController _code = TextEditingController();
  final FocusNode _focus = FocusNode();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String code = normalizeDigits(_code.text.trim());
    if (code.length != OrderRules.codeLength) {
      setState(() => _error = l10n.orderCodeShort);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final ({CodeResult result, int triesLeft}) answer = await ref
          .read(orderActionsProvider)
          .submitCode(widget.order, code);
      if (!mounted) return;
      if (answer.result == CodeResult.delivered) {
        OrderStepScreen.finish(context, l10n.orderDelivered);
        return;
      }
      _code.clear();
      setState(
        () => _error = switch (answer.result) {
          CodeResult.wrong when answer.triesLeft > 0 => l10n.orderCodeWrong(
            answer.triesLeft,
          ),
          CodeResult.wrong => l10n.orderCodeNoneLeft,
          CodeResult.locked => l10n.orderCodeStopped,
          _ => l10n.orderCodeNotLive,
        },
      );
    } on Object catch (e) {
      if (mounted) setState(() => _error = orderErrorText(l10n, e));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        // The field was off while checking: ready for the next try.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _focus.requestFocus();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        Text(
          l10n.orderCodeTypeHint,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _code,
          focusNode: _focus,
          autofocus: true,
          enabled: !_busy,
          keyboardType: TextInputType.number,
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineMedium,
          inputFormatters: <TextInputFormatter>[
            FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩۰-۹]')),
            LengthLimitingTextInputFormatter(OrderRules.codeLength),
          ],
          decoration: InputDecoration(labelText: l10n.orderCodeField),
          onSubmitted: (_) => _check(),
        ),
        InlineError(_error),
        const SizedBox(height: 16),
        BusyButton(label: l10n.orderCodeCheck, busy: _busy, onPressed: _check),
      ],
    );
  }
}
