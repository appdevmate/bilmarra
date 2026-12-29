import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/admin_command.dart';
import '../domain/admin_data.dart';
import '../domain/admin_query.dart';
import '../l10n/generated/admin_localizations.dart';
import 'admin_routes.dart';
import 'admin_widgets.dart';
import 'command_dialog.dart';

class ReportPage extends StatelessWidget {
  const ReportPage(this.id, {super.key});

  final String id;

  @override
  Widget build(BuildContext context) {
    final AdminLocalizations l = context.l;
    return AdminDetail(
      kind: AdminPageKind.report,
      id: id,
      title: l.reportTitle,
      builder: (BuildContext context, AdminData d) {
        final String target = d.text('targetType') ?? '';
        final String targetId = d.text('targetId') ?? '';
        final AdminData? reported = d.child('reported');
        final AdminData? reporter = d.child('reporter');
        final String? review = d.text('reviewState');
        final AdminPageKind? page = switch (target) {
          'trip' => AdminPageKind.trip,
          // A conversation has the id of its request.
          'request' || 'conversation' => AdminPageKind.request,
          'user' => AdminPageKind.user,
          _ => null,
        };
        return <Widget>[
          AdminSection(
            title:
                '${l.targetName(target)} · ${l.reasonName(d.text('reason') ?? '')}',
            children: <Widget>[
              AdminStatus(d.text('status') ?? ''),
              const SizedBox(height: 8),
              InfoRow(l.createdLabel, context.when(d.time('createdAt'))),
              if (d.time('decidedAt') != null)
                InfoRow(l.closedLabel, context.when(d.time('decidedAt'))),
              InfoRow(l.theirNote, d.text('note'), byUser: true),
              if (d.text('source') == 'system')
                Text(
                  '${l.bySystem}. ${l.wordsFound(d.strings('words').join(', '))}',
                ),
              PersonTile(label: l.reported, person: reported),
              PersonTile(label: l.reporter, person: reporter),
              Text(l.differentReporters(d.count('differentReporters'))),
              if (_dates(context, d) case final String dates)
                Text(l.reporterAccounts(dates)),
            ],
          ),
          AdminSection(
            title: l.evidenceTitle,
            children: <Widget>[
              EvidenceList(
                items: d.list('evidence'),
                photoKind: AdminPhotoKind.report,
                id: id,
                names: <String, String>{
                  for (final AdminData p in <AdminData>[?reported, ?reporter])
                    p.text('uid') ?? '':
                        p.text('displayName') ?? l.deletedPerson,
                },
              ),
              if (page != null) ...<Widget>[
                const SizedBox(height: 12),
                ActionButton(
                  icon: Icons.open_in_new,
                  label: l.openTarget,
                  onPressed: () => context.go(AdminRoutes.page(page, targetId)),
                ),
              ],
              if (review != null) ...<Widget>[
                const SizedBox(height: 12),
                Text(l.reviewState(l.statusName(review))),
                const SizedBox(height: 8),
                _reviewButton(context, l, targetId, hidden: review == 'hidden'),
              ],
            ],
          ),
          if (d.text('status') == 'open')
            AdminSection(
              title: l.decideTitle,
              help: l.decideHelp,
              children: <Widget>[
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: <Widget>[
                    for (final bool resolved in <bool>[true, false])
                      ActionButton(
                        icon: resolved ? Icons.check : Icons.close,
                        label: resolved ? l.decideResolved : l.decideDismissed,
                        onPressed: () => askAndRun(
                          context,
                          title: resolved
                              ? l.decideResolved
                              : l.decideDismissed,
                          help: l.decideHelp,
                          noteRequired: true,
                          command: (_, String? note) =>
                              AdminCommand.decideReport(
                                id,
                                resolved: resolved,
                                note: note,
                              ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
        ];
      },
    );
  }

  static String? _dates(BuildContext context, AdminData d) {
    final Object? list = d.json['reporterCreatedAt'];
    if (list is! List<Object?>) return null;
    final List<String> days = <String>[
      for (final Object? at in list)
        if (at is num)
          context.day(DateTime.fromMillisecondsSinceEpoch(at.toInt())),
    ];
    return days.isEmpty ? null : days.join(' · ');
  }

  static Widget _reviewButton(
    BuildContext context,
    AdminLocalizations l,
    String reviewId, {
    required bool hidden,
  }) {
    final String label = hidden ? l.showReview : l.hideReview;
    return ActionButton(
      icon: hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
      label: label,
      danger: !hidden,
      onPressed: () => askAndRun(
        context,
        title: label,
        help: l.reviewState(l.statusName(hidden ? 'hidden' : 'published')),
        reasons: hidden
            ? AdminRules.showReviewReasons
            : AdminRules.hideReviewReasons,
        danger: !hidden,
        command: (String? reason, String? note) => AdminCommand.moderateReview(
          reviewId,
          hide: !hidden,
          reason: reason,
          note: note,
        ),
      ),
    );
  }
}
