import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../shared/widgets/state_views.dart';

/// Placeholder. Requests, negotiation and orders are built in Phases 5-7.
class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.ordersTitle)),
      body: EmptyView(
        icon: Icons.receipt_long_outlined,
        title: l10n.ordersEmpty,
        message: l10n.ordersComingLater,
      ),
    );
  }
}
