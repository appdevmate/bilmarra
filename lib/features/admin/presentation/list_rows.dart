import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../profile/domain/qatar_area.dart';
import '../../profile/presentation/widgets/profile_widgets.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../shared/widgets/user_text.dart';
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

/// Why a person is on the "To check" page, one sentence each. After "Looked
/// at" only newer things count, so the sentences need that date.
List<String> signalLines(
  BuildContext context,
  AdminLocalizations l,
  AdminData data,
) => <String>[
  if (data.time('lookedAt') case final DateTime at
      when data.list('signals').isNotEmpty &&
          (data.text('signalStatus') ?? data.text('status')) == 'open')
    l.signalsSince(context.when(at)),
  for (final AdminData s in data.list('signals'))
    l.signalText(s.text('kind') ?? '', s.count('count'), s.count('of')),
];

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

  /// Inside a sentence, so with its own direction ("Mariam H.").
  String _name(AdminLocalizations l, String uid) =>
      UserText.isolate(names[uid] as String? ?? l.deletedPerson);

  @override
  Widget build(BuildContext context) {
    final AdminLocalizations l = context.l;
    String name(String field) {
      final String? uid = row.text(field);
      if (uid == null) return '-';
      return _name(l, uid);
    }

    String pair() =>
        '${l.customer}: ${name('customerId')} · '
        '${l.traveler}: ${name('travelerId')}';
    final DateTime? at = row.time('at');
    final String id = row.text('id') ?? '';
    final _LogTarget target = _LogTarget(row.text('target'));
    final (
      String title,
      List<String> lines,
      String? status,
      String? location,
    ) = switch (kind) {
      AdminListKind.signals || AdminListKind.reports || AdminListKind.log
          when row.flag('own') =>
        (l.ownRow, const <String>[], null, null),
      AdminListKind.signals => (
        names[row.text('uid')] as String? ?? l.deletedPerson,
        signalLines(context, l, row),
        row.text('status'),
        AdminRoutes.page(AdminPageKind.user, id),
      ),
      AdminListKind.reports => (
        '${l.targetName(row.text('targetType') ?? '')} · '
            '${l.reasonName(row.text('reason') ?? '')}',
        <String>[
          '${l.reported}: ${name('reportedUid')}',
          if (row.text('source') == 'system') l.bySystem,
          if (row.flag('late')) l.reportLate,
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
        names[row.text('uid')] as String? ?? l.deletedPerson,
        <String>[if (row.text('reason') case final String r) l.reasonName(r)],
        row.text('status'),
        AdminRoutes.page(AdminPageKind.identity, id),
      ),
      AdminListKind.log => (
        l.actionName(row.text('action') ?? ''),
        <String>[
          for (final String uid in row.strings('targetUids')) _name(l, uid),
          if (target.name(l) case final String t) l.logTarget(t),
          if (row.text('before') != null || row.text('after') != null)
            l.logBefore(
              _words(l, row.text('before')),
              _words(l, row.text('after')),
            ),
          if (row.text('reason') case final String r)
            '${l.reason}: ${l.reasonName(r)}',
          if (row.text('note') case final String n)
            '${l.note}: ${UserText.isolate(n)}',
          ?target.id,
        ],
        null,
        target.address,
      ),
    };
    return ListTile(
      title: UserText(title),
      subtitle: Text(
        <String>[...lines, if (at != null) context.when(at)].join('\n'),
      ),
      leading: row.flag('own') ? const Icon(Icons.lock_outline) : null,
      isThreeLine: lines.isNotEmpty,
      trailing: status == null
          ? null
          : AdminStatus(
              status,
              label: kind == AdminListKind.trips
                  ? l.tripStatusName(status)
                  : null,
            ),
      onTap: location == null ? null : () => context.go(location),
    );
  }

  /// The words of a log entry ("pending, level 1") in the language of the
  /// page. Numbers stay.
  static String _words(AdminLocalizations l, String? value) =>
      value?.replaceAllMapped(RegExp('[a-z_]+'), (Match m) {
        final String word = m[0]!;
        for (final String Function(String) name in <String Function(String)>[
          l.logWord,
          l.statusName,
        ]) {
          if (name(word) != name('other')) return name(word);
        }
        return word;
      }) ??
      '-';
}

/// What a log entry is about: "trips/abc".
extension type const _LogTarget(String? path) {
  String get _collection => path?.split('/').first ?? '';

  String? get id => (path ?? '').contains('/') ? path!.split('/').last : null;

  AdminPageKind? get _page => switch (_collection) {
    'reports' => AdminPageKind.report,
    'disputes' => AdminPageKind.problem,
    'trip_requests' || 'orders' => AdminPageKind.request,
    'support_requests' => AdminPageKind.support,
    'traveler_verifications' => AdminPageKind.identity,
    'users' when id != null => AdminPageKind.user,
    'trips' => AdminPageKind.trip,
    'moderation' || 'app_settings' => AdminPageKind.settings,
    _ => null,
  };

  String? name(AdminLocalizations l) => switch (_page) {
    AdminPageKind.report => l.reportTitle,
    AdminPageKind.problem => l.problemTitle,
    AdminPageKind.request => l.requestTitle,
    AdminPageKind.support => l.supportTitle,
    AdminPageKind.identity => l.identityTitle,
    AdminPageKind.user => l.userTitle,
    AdminPageKind.trip => l.tripTitle,
    AdminPageKind.settings => l.navSettings,
    null => _collection == 'reviews' ? l.targetName('review') : null,
  };

  String? get address => switch (_page) {
    null => null,
    AdminPageKind.settings => AdminRoutes.settings,
    final AdminPageKind p => AdminRoutes.page(p, id ?? ''),
  };
}
