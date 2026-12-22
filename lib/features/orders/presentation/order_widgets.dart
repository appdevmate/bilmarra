import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/clock_provider.dart';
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
class OrderStepScreen extends ConsumerWidget {
  const OrderStepScreen({
    required this.orderId,
    required this.title,
    required this.isOpen,
    required this.builder,
    super.key,
  });

  final String orderId;
  final String title;
  final bool Function(Order order, OrderOptions options) isOpen;
  final Widget Function(Order order, RequestRole role, OrderOptions options)
  builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String? uid = ref.watch(currentUidProvider);
    final AsyncValue<Order?> order = ref.watch(orderProvider(orderId));
    final Widget body = switch (order) {
      AsyncData(value: final Order o)
          when uid == o.customerId || uid == o.travelerId =>
        _body(context, ref, o, uid!),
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
    };
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(child: body),
    );
  }

  Widget _body(BuildContext context, WidgetRef ref, Order o, String uid) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final RequestRole role = uid == o.customerId
        ? RequestRole.customer
        : RequestRole.traveler;
    final OrderOptions options = OrderOptions(
      o,
      role,
      ref.watch(clockProvider)(),
    );
    if (isOpen(o, options)) return builder(o, role, options);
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
