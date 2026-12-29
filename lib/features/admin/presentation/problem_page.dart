import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/utils/formatters.dart';
import '../domain/admin_command.dart';
import '../domain/admin_data.dart';
import '../domain/admin_query.dart';
import '../l10n/generated/admin_localizations.dart';
import 'admin_routes.dart';
import 'admin_widgets.dart';
import 'command_dialog.dart';
import 'order_parts.dart';

/// An order on hold: both sides, the chat copy, and the decision.
class ProblemPage extends StatelessWidget {
  const ProblemPage(this.id, {super.key});

  final String id;

  @override
  Widget build(BuildContext context) {
    final AdminLocalizations l = context.l;
    return AdminDetail(
      kind: AdminPageKind.problem,
      id: id,
      title: l.problemTitle,
      builder: (BuildContext context, AdminData d) {
        final String orderId = d.text('orderId') ?? '';
        final AdminData? customer = d.child('customer');
        final AdminData? traveler = d.child('traveler');
        final num? fee = d.number('agreedFeeQar');
        final Map<String, String> names = <String, String>{
          customer?.text('uid') ?? '': l.customer,
          traveler?.text('uid') ?? '': l.traveler,
        };
        return <Widget>[
          AdminSection(
            title: l.reasonName(d.text('reason') ?? ''),
            children: <Widget>[
              AdminStatus(d.text('resolution') ?? d.text('status') ?? ''),
              const SizedBox(height: 8),
              InfoRow(l.createdLabel, context.when(d.time('createdAt'))),
              if (d.time('resolvedAt') != null)
                InfoRow(l.closedLabel, context.when(d.time('resolvedAt'))),
              if (d.text('fromStatus') case final String from)
                InfoRow(l.beforeProblem, l.statusName(from)),
              InfoRow(
                l.agreedFee,
                fee == null ? null : Formatters.qar(context, fee.toInt()),
              ),
              PersonTile(label: l.customer, person: customer),
              PersonTile(label: l.traveler, person: traveler),
              const SizedBox(height: 8),
              ActionButton(
                icon: Icons.open_in_new,
                label: l.openRequest,
                onPressed: () => context.go(
                  AdminRoutes.page(AdminPageKind.request, orderId),
                ),
              ),
            ],
          ),
          _side(context, l.customerSide, d.child('customerSide')),
          _side(context, l.travelerSide, d.child('travelerSide')),
          AdminSection(
            title: l.evidenceChat,
            help: l.evidenceTitle,
            children: <Widget>[
              EvidenceList(
                items: d.list('evidence'),
                photoKind: AdminPhotoKind.problem,
                id: id,
                names: names,
              ),
            ],
          ),
          if (d.list('evidenceAtDeletion').isNotEmpty)
            AdminSection(
              title: l.evidenceAtDeletion,
              children: <Widget>[
                EvidenceList(
                  items: d.list('evidenceAtDeletion'),
                  photoKind: AdminPhotoKind.problemAtDeletion,
                  id: id,
                  names: names,
                ),
              ],
            ),
          ItemSection(requestId: orderId, item: d.child('item')),
          HistorySection(d.list('events')),
          if (d.text('status') == 'open')
            _decide(context, l, orderId, d.text('orderStatus') ?? ''),
        ];
      },
    );
  }

  static Widget _side(BuildContext context, String title, AdminData? side) {
    final AdminLocalizations l = context.l;
    return AdminSection(
      title: title,
      children: <Widget>[
        if (side == null)
          Text(l.noSide)
        else ...<Widget>[
          if (side.text('reason') case final String r)
            InfoRow(l.reason, l.reasonName(r)),
          InfoRow(l.theirNote, side.text('note'), byUser: true),
          InfoRow(l.createdLabel, context.when(side.time('at'))),
        ],
      ],
    );
  }

  /// Two buttons, or one when the order already ended.
  Widget _decide(
    BuildContext context,
    AdminLocalizations l,
    String orderId,
    String orderStatus,
  ) {
    final bool ended = AdminRules.endedOrders.contains(orderStatus);
    Widget button(
      String label,
      IconData icon, {
      required bool completed,
      bool danger = false,
    }) => ActionButton(
      danger: danger,
      icon: icon,
      label: label,
      onPressed: () => askAndRun(
        context,
        title: label,
        help: ended ? l.problemEnded : l.problemHelp,
        noteRequired: true,
        danger: danger,
        command: (_, String? note) => AdminCommand.resolveProblem(
          orderId: orderId,
          problemId: id,
          completed: completed,
          note: note,
        ),
      ),
    );
    return AdminSection(
      title: l.decideTitle,
      help: ended ? l.problemEnded : l.problemHelp,
      children: <Widget>[
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: <Widget>[
            if (ended)
              button(
                l.problemClose,
                Icons.check,
                completed: orderStatus == 'completed',
              )
            else ...<Widget>[
              button(l.problemCompleted, Icons.check, completed: true),
              button(
                l.problemCancelled,
                Icons.close,
                completed: false,
                danger: true,
              ),
            ],
          ],
        ),
      ],
    );
  }
}
