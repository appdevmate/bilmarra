import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/status_chip.dart';
import '../application/admin_providers.dart';
import '../domain/admin_data.dart';
import '../domain/admin_query.dart';
import '../l10n/generated/admin_localizations.dart';
import 'admin_routes.dart';
import 'admin_widgets.dart';
import 'new_users_chart.dart';

/// What waits, and the numbers of SPEC 24.
class OverviewPage extends ConsumerStatefulWidget {
  const OverviewPage({super.key});

  @override
  ConsumerState<OverviewPage> createState() => _OverviewPageState();
}

class _OverviewPageState extends ConsumerState<OverviewPage> {
  int _days = 30;

  @override
  Widget build(BuildContext context) {
    final AdminLocalizations l = context.l;
    return AdminPage<AdminData>(
      title: l.navOverview,
      value: ref.watch(adminOverviewProvider(_days)),
      onRefresh: () => ref.invalidate(adminOverviewProvider(_days)),
      header: <Widget>[
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: SegmentedButton<int>(
            segments: <ButtonSegment<int>>[
              for (final int d in <int>[7, 30, 90])
                ButtonSegment<int>(value: d, label: Text(l.days(d))),
            ],
            selected: <int>{_days},
            onSelectionChanged: (Set<int> s) => setState(() => _days = s.first),
          ),
        ),
      ],
      builder: (BuildContext context, AdminData data) => <Widget>[
        AdminSection(
          title: l.waitingTitle,
          children: <Widget>[_Waiting(data.child('waiting'))],
        ),
        AdminSection(
          title: l.numbersTitle,
          help: l.sampleLeftOut,
          children: <Widget>[_Numbers(data: data, days: _days)],
        ),
        NewUsersCard(points: data.list('newUsers'), weekly: _days == 90),
      ],
    );
  }
}

class _Waiting extends StatelessWidget {
  const _Waiting(this.waiting);

  final AdminData? waiting;

  @override
  Widget build(BuildContext context) {
    final AdminLocalizations l = context.l;
    return Column(
      children: <Widget>[
        for (final AdminListKind kind in <AdminListKind>[
          AdminListKind.problems,
          AdminListKind.reports,
          AdminListKind.signals,
          AdminListKind.support,
          AdminListKind.identity,
        ])
          Builder(
            builder: (BuildContext context) {
              final AdminData? queue = waiting?.child(kind.name);
              final int count = queue?.count('count') ?? 0;
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(kind.icon),
                title: Text(kind.label(l)),
                subtitle: Text(
                  count == 0
                      ? l.waitingNone
                      : l.waitingOldest(context.when(queue?.time('oldestAt'))),
                ),
                trailing: StatusChip(
                  tone: count == 0 ? StatusTone.closed : StatusTone.waiting,
                  icon: count == 0 ? Icons.check : Icons.hourglass_empty,
                  label: '$count',
                ),
                onTap: () => context.go(AdminRoutes.list(kind)),
              );
            },
          ),
      ],
    );
  }
}

class _Numbers extends StatelessWidget {
  const _Numbers({required this.data, required this.days});

  final AdminData data;
  final int days;

  @override
  Widget build(BuildContext context) {
    final AdminLocalizations l = context.l;
    final String range = l.numberInRange(days);
    return Wrap(
      spacing: 32,
      runSpacing: 20,
      children: <Widget>[
        for (final (String field, String label, String period)
            in <(String, String, String)>[
              ('totalUsers', l.numberUsers, l.numberNow),
              ('activeTravelers', l.numberTravelers, l.numberTravelersHelp),
              ('openTrips', l.numberOpenTrips, l.numberNow),
              ('newTrips', l.numberNewTrips, range),
              ('completedOrders', l.numberOrders, range),
              ('joinedByInvite', l.numberInvited, range),
            ])
          MergeSemantics(
            child: SizedBox(
              width: 220,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(label),
                  Text(
                    numberText(context, data.count(field)),
                    style: Theme.of(context).textTheme.headlineMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    period,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
