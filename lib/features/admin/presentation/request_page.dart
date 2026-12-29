import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/user_text.dart';
import '../domain/admin_command.dart';
import '../domain/admin_data.dart';
import '../domain/admin_query.dart';
import '../l10n/generated/admin_localizations.dart';
import 'admin_routes.dart';
import 'admin_widgets.dart';
import 'command_dialog.dart';
import 'list_rows.dart';
import 'order_parts.dart';

/// A request and its order. They share one id.
class RequestPage extends StatelessWidget {
  const RequestPage(this.id, {super.key});

  final String id;

  @override
  Widget build(BuildContext context) {
    final AdminLocalizations l = context.l;
    return AdminDetail(
      kind: AdminPageKind.request,
      id: id,
      title: l.requestTitle,
      builder: (BuildContext context, AdminData d) {
        final String step = requestStep(d);
        final num? fee = d.number('agreedFeeQar');
        final AdminData? meeting = d.child('meetingPoint');
        final String? problem = d.text('disputeId');
        return <Widget>[
          AdminSection(
            title: d.localized('placeName', context.language) ?? l.requestTitle,
            children: <Widget>[
              AdminStatus(step),
              const SizedBox(height: 8),
              InfoRow(l.createdLabel, context.when(d.time('createdAt'))),
              if (d.time('closedAt') != null)
                InfoRow(l.closedLabel, context.when(d.time('closedAt'))),
              if (d.text('closeReason') case final String r)
                InfoRow(l.reason, l.reasonName(r)),
              if (d.time('deadlineAt') != null)
                InfoRow(l.deadlineLabel, context.when(d.time('deadlineAt'))),
              InfoRow(
                l.agreedFee,
                fee == null ? null : Formatters.qar(context, fee.toInt()),
              ),
              PersonTile(label: l.customer, person: d.child('customer')),
              PersonTile(label: l.traveler, person: d.child('traveler')),
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: <Widget>[
                  ActionButton(
                    icon: Icons.open_in_new,
                    label: l.openTrip,
                    onPressed: () => context.go(
                      AdminRoutes.page(
                        AdminPageKind.trip,
                        d.text('tripId') ?? '',
                      ),
                    ),
                  ),
                  if (problem != null)
                    ActionButton(
                      icon: Icons.report_problem_outlined,
                      label: l.openProblem,
                      onPressed: () => context.go(
                        AdminRoutes.page(AdminPageKind.problem, problem),
                      ),
                    ),
                ],
              ),
            ],
          ),
          ItemSection(requestId: id, item: d.child('item')),
          if (d.list('offers').isNotEmpty)
            AdminSection(
              title: l.offersTitle,
              children: <Widget>[
                for (final AdminData o in d.list('offers'))
                  InfoRow(
                    '${l.roleName(o.text('byRole') ?? '')} · '
                    '${context.when(o.time('at'))}',
                    <String>[
                      Formatters.qar(context, o.count('feeQar')),
                      l.statusName(o.text('status') ?? ''),
                      if (o.text('note') case final String n)
                        UserText.isolate(n),
                    ].join(' · '),
                  ),
              ],
            ),
          if (meeting != null)
            AdminSection(
              title: l.meetingTitle,
              help: l.mapNote,
              children: <Widget>[
                InfoRow(
                  l.meetingTitle,
                  meeting.localized('placeName', context.language) ??
                      meeting.text('address'),
                  byUser: true,
                ),
                InfoRow(l.note, meeting.text('note'), byUser: true),
                InfoRow(l.dates, context.when(meeting.time('meetAt'))),
              ],
            ),
          HistorySection(d.list('events')),
          if (AdminRules.cancellable.contains(step))
            AdminSection(
              title: l.cancelRequest,
              help: l.cancelRequestHelp,
              children: <Widget>[
                ActionButton(
                  icon: Icons.block,
                  label: l.cancelRequest,
                  danger: true,
                  onPressed: () => askAndRun(
                    context,
                    title: l.cancelRequest,
                    help: l.cancelRequestHelp,
                    reasons: AdminRules.removalReasons,
                    danger: true,
                    command: (String? reason, String? note) =>
                        AdminCommand.cancelRequest(
                          id,
                          reason: reason,
                          note: note,
                        ),
                  ),
                ),
              ],
            ),
        ];
      },
    );
  }
}
