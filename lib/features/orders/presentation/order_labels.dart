import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../shared/utils/formatters.dart';
import '../../requests/domain/item_request.dart' show RequestRole;
import '../domain/order.dart';
import '../domain/order_failure.dart';

/// Maps order values to localized text, icons and colors.
extension OrderStatusLabel on OrderStatus {
  String label(AppLocalizations l10n) => l10n.orderStatusLabel(name);

  IconData get icon => switch (this) {
    OrderStatus.quoteAccepted => Icons.handshake_outlined,
    OrderStatus.travelerAccepted => Icons.directions_car_outlined,
    OrderStatus.shopping => Icons.shopping_cart_outlined,
    OrderStatus.itemPurchased => Icons.shopping_bag_outlined,
    OrderStatus.readyForHandover => Icons.place_outlined,
    OrderStatus.delivered => Icons.inventory_2_outlined,
    OrderStatus.customerConfirmed => Icons.thumb_up_outlined,
    OrderStatus.completed => Icons.check_circle_outline,
    OrderStatus.disputed => Icons.pause_circle_outline,
    OrderStatus.cancelled => Icons.cancel_outlined,
    OrderStatus.expired => Icons.timer_off_outlined,
  };

  Color color(ColorScheme colors) => switch (this) {
    OrderStatus.disputed => colors.error,
    OrderStatus.cancelled || OrderStatus.expired => colors.onSurfaceVariant,
    _ => colors.primary,
  };

  /// What happens next, seen from [role]. Empty for a cancelled order.
  String next(AppLocalizations l10n, RequestRole role) => l10n.orderNext(
    '${role.name}${name[0].toUpperCase()}${name.substring(1)}',
  );
}

extension OrderCancelReasonLabel on OrderCancelReason {
  String label(AppLocalizations l10n) => l10n.orderCancelReason(name);
}

extension DisputeReasonLabel on DisputeReason {
  String label(AppLocalizations l10n) => l10n.orderDisputeReason(name);

  /// The same reason, worded so both people can read it.
  String shown(AppLocalizations l10n) => l10n.orderDisputeReasonShown(name);
}

extension OrderFailureMessage on OrderFailure {
  String message(AppLocalizations l10n) => l10n.orderFailure(code.name);
}

/// Text for any error of an order action.
String orderErrorText(AppLocalizations l10n, Object error) =>
    error is OrderFailure ? error.message(l10n) : l10n.errorGeneric;

/// "Confirm before Mon 14 Dec, 6:30 PM", or null when nothing is timed.
String? orderDeadlineText(
  BuildContext context,
  Order o,
  RequestRole role, {
  required bool late,
}) {
  final DateTime? at = o.deadlineAt;
  if (at == null) return null;
  final AppLocalizations l10n = AppLocalizations.of(context);
  final String group = o.status.isAfterPurchase
      ? 'afterPurchase'
      : o.status.isHandedOver
      ? 'handedOver'
      : o.status == OrderStatus.quoteAccepted
      ? '${role.name}QuoteAccepted'
      : 'beforePurchase';
  return late
      ? l10n.orderLate(group)
      : l10n.orderDeadline(group, Formatters.dayTime(context, at));
}

/// Small colored status chip for lists.
class OrderStatusChip extends StatelessWidget {
  const OrderStatusChip({required this.status, super.key});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final Color color = status.color(Theme.of(context).colorScheme);
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 10,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(status.icon, size: 16, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              status.label(AppLocalizations.of(context)),
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: color, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Your turn": this person acts next.
class YourTurnTag extends StatelessWidget {
  const YourTurnTag({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Text(
          AppLocalizations.of(context).orderYourTurn,
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onTertiaryContainer,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
