import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../profile/domain/qatar_area.dart';
import '../../profile/presentation/widgets/profile_widgets.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../domain/admin_data.dart';
import '../domain/admin_query.dart';
import '../l10n/generated/admin_localizations.dart';
import 'admin_routes.dart';
import 'admin_widgets.dart';

/// The city of a profile in the language of the page.
String? cityName(BuildContext context, String? id) {
  final QatarArea? area = QatarArea.fromId(id);
  return area == null ? null : AppLocalizations.of(context).area(area);
}

/// The step that matters: the order's, or the request's before an order.
String requestStep(AdminData row) =>
    row.text('orderStatus') ?? row.text('status') ?? 'other';

/// One line of a list.
class AdminRow extends StatelessWidget {
  const AdminRow({
    required this.kind,
    required this.row,
    required this.names,
    super.key,
  });

  final AdminListKind kind;
  final AdminData row;
  final Map<String, Object?> names;

  @override
  Widget build(BuildContext context) {
    final AdminLocalizations l = context.l;
    String name(String field) {
      final String? uid = row.text(field);
      if (uid == null) return '-';
      return names[uid] as String? ?? l.deletedPerson;
    }

    String pair() =>
        '${l.customer}: ${name('customerId')} · '
        '${l.traveler}: ${name('travelerId')}';
    final DateTime? at = row.time('at');
    final String id = row.text('id') ?? '';
    final (
      String title,
      List<String> lines,
      String? status,
      String? location,
    ) = switch (kind) {
      AdminListKind.reports => (
        '${l.targetName(row.text('targetType') ?? '')} · '
            '${l.reasonName(row.text('reason') ?? '')}',
        <String>[
          '${l.reported}: ${name('reportedUid')}',
          if (row.text('source') == 'system') l.bySystem,
        ],
        row.text('status'),
        AdminRoutes.page(AdminPageKind.report, id),
      ),
      AdminListKind.problems => (
        l.reasonName(row.text('reason') ?? ''),
        <String>[pair()],
        row.text('resolution') ?? row.text('status'),
        AdminRoutes.page(AdminPageKind.problem, id),
      ),
      AdminListKind.users => (
        row.text('displayName') ?? l.unnamed,
        <String>[
          <String>[
            ?cityName(context, row.text('city')),
            l.level(row.count('verificationLevel')),
            if (row.flag('isTrustedTraveler')) l.trusted,
            if (row.flag('isSample')) l.sample,
          ].join(' · '),
        ],
        row.flag('suspended') ? 'suspended' : null,
        AdminRoutes.page(AdminPageKind.user, id),
      ),
      AdminListKind.trips => (
        row.localized('placeName', context.language) ?? l.tripTitle,
        <String>[
          '${name('travelerId')} · '
              '${l.tripDeparture}: ${context.when(row.time('departureAt'))}',
          if (row.flag('isSample')) l.sample,
        ],
        row.text('status'),
        AdminRoutes.page(AdminPageKind.trip, id),
      ),
      AdminListKind.requests => (
        row.text('itemName') ?? l.itemTitle,
        <String>[pair()],
        requestStep(row),
        AdminRoutes.page(AdminPageKind.request, id),
      ),
      AdminListKind.support => (
        l.topicName(row.text('topic') ?? ''),
        <String>[name('uid')],
        row.text('status'),
        AdminRoutes.page(AdminPageKind.support, id),
      ),
      AdminListKind.identity => (
        name('uid'),
        <String>[if (row.text('reason') case final String r) l.reasonName(r)],
        row.text('status'),
        AdminRoutes.page(AdminPageKind.identity, id),
      ),
      AdminListKind.log => (
        l.actionName(row.text('action') ?? ''),
        <String>[
          if (row.text('targetUid') != null) name('targetUid'),
          l.logTarget(row.text('target') ?? '-'),
          if (row.text('before') != null || row.text('after') != null)
            l.logBefore(
              _step(l, row.text('before')),
              _step(l, row.text('after')),
            ),
          if (row.text('reason') case final String r)
            '${l.reason}: ${l.reasonName(r)}',
          if (row.text('note') case final String n) '${l.note}: $n',
        ],
        null,
        null,
      ),
    };
    return ListTile(
      title: Text(title),
      subtitle: Text(
        <String>[...lines, if (at != null) context.when(at)].join('\n'),
      ),
      isThreeLine: lines.isNotEmpty,
      trailing: status == null ? null : AdminStatus(status),
      onTap: location == null ? null : () => context.go(location),
    );
  }

  /// A status word in the language of the page, or the raw value.
  static String _step(AdminLocalizations l, String? value) {
    if (value == null) return '-';
    final String name = l.statusName(value);
    return name == l.statusName('other') ? value : name;
  }
}
