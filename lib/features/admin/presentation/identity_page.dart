import 'package:material_ui/material_ui.dart';

import '../domain/admin_command.dart';
import '../domain/admin_data.dart';
import '../domain/admin_query.dart';
import '../l10n/generated/admin_localizations.dart';
import 'admin_widgets.dart';
import 'command_dialog.dart';

/// MOCK: no identity provider is chosen yet (ADR 0014). Works only on the
/// test servers, and the page says so.
class IdentityPage extends StatelessWidget {
  const IdentityPage(this.uid, {super.key});

  final String uid;

  @override
  Widget build(BuildContext context) {
    final AdminLocalizations l = context.l;
    Widget button(
      BuildContext context,
      String decision,
      String label,
      String help,
      IconData icon,
    ) {
      final bool approve = decision == 'approve';
      return ActionButton(
        icon: icon,
        label: label,
        danger: !approve,
        onPressed: () => askAndRun(
          context,
          title: label,
          help: help,
          reasons: approve ? const <String>[] : AdminRules.identityReasons,
          danger: !approve,
          command: (String? reason, String? note) =>
              AdminCommand.decideIdentity(
                uid,
                decision: decision,
                reason: reason,
                note: note,
              ),
        ),
      );
    }

    return AdminDetail(
      kind: AdminPageKind.identity,
      id: uid,
      title: l.identityTitle,
      builder: (BuildContext context, AdminData d) {
        final String status = d.text('status') ?? '';
        return <Widget>[
          AdminSection(
            title: l.identityTitle,
            help: l.identityTest,
            children: <Widget>[
              AdminStatus(status),
              const SizedBox(height: 8),
              InfoRow(l.createdLabel, context.when(d.time('createdAt'))),
              if (d.time('decidedAt') != null)
                InfoRow(l.closedLabel, context.when(d.time('decidedAt'))),
              if (d.text('reason') case final String r)
                InfoRow(l.reason, l.reasonName(r)),
              PersonTile(label: l.userTitle, person: d.child('person')),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: <Widget>[
                  if (status == 'pending') ...<Widget>[
                    button(
                      context,
                      'approve',
                      l.approve,
                      l.approveHelp,
                      Icons.check,
                    ),
                    button(
                      context,
                      'reject',
                      l.reject,
                      l.rejectHelp,
                      Icons.close,
                    ),
                  ],
                  if (status == 'approved')
                    button(
                      context,
                      'revoke',
                      l.revokeLevel,
                      l.revokeHelp,
                      Icons.undo,
                    ),
                ],
              ),
            ],
          ),
        ];
      },
    );
  }
}
