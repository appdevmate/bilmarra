import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/routing/app_routes.dart';
import '../../../shared/widgets/state_views.dart';
import '../../profile/application/profile_providers.dart';
import '../../requests/domain/item_request.dart' show RequestRole;
import '../application/orders_providers.dart';
import '../domain/order.dart';
import 'order_labels.dart';

/// Back to the order page: the page below, or the order's own address when
/// the screen was opened by a link.
void backToOrder(BuildContext context, String orderId) => context.canPop()
    ? context.pop()
    : context.go(AppRoutes.requestDetails(orderId));

void showOrderMessage(BuildContext context, String text) =>
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));

/// Frame of the order step screens: loads the order live, checks that the
/// user is one of the two people, and shows "this step is closed" with a
/// way back as soon as the status no longer fits ([isOpen]).
///
/// When a change finishes the step ([doneMessage]), the screen goes back to
/// the order with that message. It lives here, not in the form, because the
/// live order can change before the backend answers the tap, and then the
/// form is already gone.
class OrderStepScreen extends ConsumerStatefulWidget {
  const OrderStepScreen({
    required this.orderId,
    required this.title,
    required this.isOpen,
    required this.builder,
    this.doneMessage,
    super.key,
  });

  final String orderId;
  final String title;
  final bool Function(Order order, OrderOptions options) isOpen;
  final Widget Function(Order order, RequestRole role, OrderOptions options)
  builder;

  /// The message when [after] finishes this step, or null to stay.
  final String? Function(Order before, Order after, RequestRole role)?
  doneMessage;

  /// Back to the order with [message]. Safe to call twice.
  static void finish(BuildContext context, String message) => context
      .findAncestorStateOfType<_OrderStepScreenState>()!
      ._finish(message);

  @override
  ConsumerState<OrderStepScreen> createState() => _OrderStepScreenState();
}

class _OrderStepScreenState extends ConsumerState<OrderStepScreen> {
  /// Set once the screen is on its way out: it keeps showing this order, so
  /// nothing jumps while the page closes.
  Order? _leaving;
  Order? _shown;

  void _finish(String message) {
    if (_leaving != null || !mounted) return;
    _leaving = _shown;
    // The user already tapped Back and the page is closing: do not close the
    // page below it too.
    if (ModalRoute.of(context)?.isActive == false) {
      showOrderMessage(context, message);
      return;
    }
    // An open question or picker belongs to the finished step.
    Navigator.of(
      context,
      rootNavigator: true,
    ).popUntil((Route<Object?> r) => r is! PopupRoute<Object?>);
    showOrderMessage(context, message);
    backToOrder(context, widget.orderId);
  }

  RequestRole? _roleIn(Order o) {
    final String? uid = ref.read(currentUidProvider);
    return uid == o.customerId
        ? RequestRole.customer
        : uid == o.travelerId
        ? RequestRole.traveler
        : null;
  }

  void _onChange(AsyncValue<Order?>? before, AsyncValue<Order?> after) {
    final Order? a = before?.value;
    final Order? b = after.value;
    if (a == null || b == null) return;
    final RequestRole? role = _roleIn(b);
    if (role == null) return;
    final String? message = widget.doneMessage?.call(a, b, role);
    if (message != null) _finish(message);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    ref.watch(currentUidProvider);
    ref.listen(orderProvider(widget.orderId), _onChange);
    final AsyncValue<Order?> order = _leaving != null
        ? AsyncData<Order?>(_leaving)
        : ref.watch(orderProvider(widget.orderId));
    final Widget body = switch (order) {
      AsyncData(value: final Order o) when _roleIn(o) != null => _body(
        o,
        _roleIn(o)!,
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
        onRetry: () => ref.invalidate(orderProvider(widget.orderId)),
      ),
      _ => const LoadingView(),
    };
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: SafeArea(child: body),
    );
  }

  Widget _body(Order o, RequestRole role) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    _shown = o;
    final OrderOptions options = watchOrderOptions(ref, o, role);
    if (widget.isOpen(o, options)) return widget.builder(o, role, options);
    return SingleChildScrollView(
      child: EmptyView(
        icon: o.status.icon,
        title: l10n.orderClosedStep(o.status.label(l10n)),
        action: FilledButton(
          onPressed: () => backToOrder(context, o.id),
          child: Text(l10n.orderBack),
        ),
      ),
    );
  }
}

/// Yes/no question before a step that cannot be undone.
Future<bool> confirmOrderStep(
  BuildContext context, {
  required String title,
  required String body,
  required String yes,
}) async {
  final bool? ok = await showDialog<bool>(
    context: context,
    builder: (BuildContext context) => AlertDialog(
      title: Text(title),
      content: SingleChildScrollView(child: Text(body)),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(AppLocalizations.of(context).requestNotNow),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(yes),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// "I got it": asks first, because it closes the handover.
Future<bool> confirmGotIt(BuildContext context) {
  final AppLocalizations l10n = AppLocalizations.of(context);
  return confirmOrderStep(
    context,
    title: l10n.orderGotItTitle,
    body: l10n.orderGotItBody,
    yes: l10n.orderGotItAction,
  );
}
