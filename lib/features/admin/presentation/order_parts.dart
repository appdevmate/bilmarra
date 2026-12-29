import 'package:material_ui/material_ui.dart';

import '../../../shared/utils/formatters.dart';
import '../domain/admin_data.dart';
import '../domain/admin_query.dart';
import '../l10n/generated/admin_localizations.dart';
import 'admin_widgets.dart';

/// The item of a request. The link is text only: it is never opened from
/// the dashboard.
class ItemSection extends StatelessWidget {
  const ItemSection({required this.requestId, required this.item, super.key});

  final String requestId;
  final AdminData? item;

  @override
  Widget build(BuildContext context) {
    final AdminLocalizations l = context.l;
    final AdminData i = item ?? AdminData.from(null);
    String? qar(String field) {
      final num? v = i.number(field);
      return v == null ? null : Formatters.qar(context, v.toInt());
    }

    return AdminSection(
      title: l.itemTitle,
      children: <Widget>[
        InfoRow(l.itemTitle, i.text('name'), byUser: true),
        InfoRow(l.itemDescription, i.text('description'), byUser: true),
        InfoRow(l.itemBrand, i.text('brand'), byUser: true),
        InfoRow(l.itemQuantity, i.number('quantity')?.toInt().toString()),
        InfoRow(l.itemPrice, qar('estimatedPriceQar')),
        InfoRow(l.itemBudget, qar('maxBudgetQar')),
        InfoRow(l.itemInstructions, i.text('instructions'), byUser: true),
        InfoRow(l.itemLink, i.text('url'), byUser: true),
        if (i.flag('hasPhoto'))
          Padding(
            padding: const EdgeInsetsDirectional.only(top: 8),
            child: AdminPhoto(kind: AdminPhotoKind.item, id: requestId),
          ),
      ],
    );
  }
}

/// Every step of an order, with who did it.
class HistorySection extends StatelessWidget {
  const HistorySection(this.events, {super.key});

  final List<AdminData> events;

  @override
  Widget build(BuildContext context) {
    final AdminLocalizations l = context.l;
    if (events.isEmpty) return const SizedBox.shrink();
    return AdminSection(
      title: l.historyTitle,
      children: <Widget>[
        for (final AdminData e in events)
          InfoRow(
            context.when(e.time('at')),
            l.historyLine(
              l.statusName(e.text('to') ?? ''),
              l.roleName(e.text('byRole') ?? ''),
            ),
          ),
      ],
    );
  }
}
