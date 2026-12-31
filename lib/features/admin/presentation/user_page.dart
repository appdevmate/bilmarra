import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/user_text.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/admin_providers.dart';
import '../domain/admin_command.dart';
import '../domain/admin_data.dart';
import '../domain/admin_query.dart';
import '../l10n/generated/admin_localizations.dart';
import 'admin_routes.dart';
import 'admin_widgets.dart';
import 'command_dialog.dart';
import 'list_rows.dart';

class UserPage extends StatelessWidget {
  const UserPage(this.uid, {super.key});

  final String uid;

  @override
  Widget build(BuildContext context) {
    final AdminLocalizations l = context.l;
    return AdminDetail(
      kind: AdminPageKind.user,
      id: uid,
      title: l.userTitle,
      builder: (BuildContext context, AdminData d) => <Widget>[
        if (d.list('signals').isNotEmpty || d.text('signalStatus') == 'looked')
          _signals(context, l, d),
        _profile(context, l, d),
        _account(context, l, d),
        _facts(context, l, d.child('facts') ?? AdminData.from(null)),
        AdminSection(
          title: l.contactTitle,
          help: l.contactHelp,
          children: <Widget>[ContactDetails(uid)],
        ),
        AdminSection(
          title: l.sanctionsTitle,
          children: <Widget>[
            if (d.list('sanctions').isEmpty) Text(l.sanctionsNone),
            for (final AdminData s in d.list('sanctions'))
              InfoRow(
                context.when(s.time('at')),
                <String>[
                  l.actionName(s.text('action') ?? ''),
                  if (s.text('reason') case final String r) l.reasonName(r),
                  if (s.text('note') case final String n) UserText.isolate(n),
                ].join(' · '),
              ),
          ],
        ),
      ],
    );
  }

  Widget _profile(BuildContext context, AdminLocalizations l, AdminData d) {
    String rating(String avg, String count) => d.count(count) == 0
        ? l.ratingNone
        : l.ratingValue(
            Formatters.decimal(context, (d.number(avg) ?? 0).toDouble()),
            d.count(count),
          );
    Widget clear({required bool photo}) {
      final String label = photo ? l.clearPhoto : l.clearBio;
      return ActionButton(
        icon: Icons.delete_outline,
        label: label,
        danger: true,
        onPressed: () => askAndRun(
          context,
          title: label,
          help: l.clearHelp,
          reasons: AdminRules.removalReasons,
          danger: true,
          command: (String? reason, String? note) => AdminCommand.clearProfile(
            uid,
            photo: photo,
            reason: reason,
            note: note,
          ),
        ),
      );
    }

    return AdminSection(
      title: d.text('displayName') ?? l.unnamed,
      children: <Widget>[
        if (d.flag('isSample')) Text(l.sample),
        InfoRow(l.joined, context.day(d.time('createdAt'))),
        InfoRow(l.city, cityName(context, d.text('city'))),
        InfoRow(l.fieldLevel, l.level(d.count('verificationLevel'))),
        if (d.text('identityStatus') case final String s)
          InfoRow(l.identityTitle, l.statusName(s)),
        if (d.flag('isTrustedTraveler')) Text(l.trusted),
        InfoRow(l.ratingTraveler, rating('ratingAvg', 'ratingCount')),
        InfoRow(
          l.ratingCustomer,
          rating('customerRatingAvg', 'customerRatingCount'),
        ),
        InfoRow(l.bio, d.text('bio'), byUser: true),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            if (d.flag('hasPhoto')) ...<Widget>[
              AdminPhoto(kind: AdminPhotoKind.profile, id: uid),
              clear(photo: true),
            ],
            if (d.text('bio') != null) clear(photo: false),
          ],
        ),
      ],
    );
  }

  /// Phase 10 (D2). Suspending is in the status section below.
  Widget _signals(BuildContext context, AdminLocalizations l, AdminData d) =>
      AdminSection(
        title: l.navSignals,
        help: l.signalsHelp,
        children: <Widget>[
          for (final String line in signalLines(context, l, d))
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.info_outline),
              title: Text(line),
            ),
          const SizedBox(height: 8),
          if (d.text('signalStatus') == 'looked')
            Text(l.signalLookedOn(context.when(d.time('lookedAt'))))
          else
            ActionButton(
              icon: Icons.check,
              label: l.signalLooked,
              onPressed: () => askAndRun(
                context,
                title: l.signalLooked,
                help: l.signalLookedHelp,
                noteRequired: true,
                command: (_, String? note) =>
                    AdminCommand.lookedAtSignal(uid, note: note),
              ),
            ),
        ],
      );

  Widget _account(BuildContext context, AdminLocalizations l, AdminData d) {
    final bool suspended = d.flag('suspended');
    return AdminSection(
      title: l.statusLabel,
      children: <Widget>[
        AdminStatus(
          suspended ? 'suspended' : 'active',
          label: suspended ? null : l.accountActive,
        ),
        const SizedBox(height: 8),
        if (suspended) ...<Widget>[
          Text(
            l.suspendedSince(l.reasonName(d.text('suspensionReason') ?? '')),
          ),
          Text(d.flag('cleanupDone') ? l.cleanupDone : l.cleanupRunning),
          const SizedBox(height: 8),
        ],
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: <Widget>[
            if (suspended)
              ActionButton(
                icon: Icons.lock_open,
                label: l.lift,
                onPressed: () => askAndRun(
                  context,
                  title: l.lift,
                  help: l.liftHelp,
                  noteRequired: true,
                  command: (_, String? note) =>
                      AdminCommand.liftSuspension(uid, note: note),
                ),
              )
            else
              ActionButton(
                icon: Icons.block,
                label: l.suspend,
                danger: true,
                onPressed: () => askAndRun(
                  context,
                  title: l.suspend,
                  help: l.suspendHelp,
                  reasons: AdminRules.suspendReasons,
                  noteRequired: true,
                  danger: true,
                  command: (String? reason, String? note) =>
                      AdminCommand.suspend(uid, reason: reason, note: note),
                ),
              ),
            if (d.text('identityStatus') != null)
              ActionButton(
                icon: Icons.badge_outlined,
                label: l.identityTitle,
                onPressed: () =>
                    context.go(AdminRoutes.page(AdminPageKind.identity, uid)),
              ),
          ],
        ),
      ],
    );
  }

  Widget _facts(BuildContext context, AdminLocalizations l, AdminData f) {
    Widget link(String label, AdminListKind kind, [String? side]) => TextButton(
      onPressed: () =>
          context.go(AdminRoutes.list(kind, status: side, userId: uid)),
      child: Text(label),
    );
    return AdminSection(
      title: l.factsTitle,
      help: l.factsHelp,
      children: <Widget>[
        for (final (String label, String field) in <(String, String)>[
          (l.factTrips, 'trips'),
          (l.factAsCustomer, 'requestsAsCustomer'),
          (l.factAsTraveler, 'requestsAsTraveler'),
          (l.factCompleted, 'completedOrders'),
          (l.factCancelled, 'cancelledOrders'),
          (l.factProblemsBy, 'problemsOpenedByThem'),
          (l.factProblemsAgainst, 'problemsOpenedByOthers'),
          (l.factReports, 'reports'),
          (l.factReporters, 'differentReporters'),
          (l.factBlocked, 'blockedByOthers'),
          (l.factSamePerson, 'mostOrdersWithOnePerson'),
        ])
          InfoRow(label, '${f.count(field)}'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: <Widget>[
            link(l.seeReports, AdminListKind.reports),
            link(l.seeTrips, AdminListKind.trips),
            link(l.seeAsCustomer, AdminListKind.requests, 'customerId'),
            link(l.seeAsTraveler, AdminListKind.requests, 'travelerId'),
            link(l.seeLog, AdminListKind.log),
          ],
        ),
      ],
    );
  }
}

/// Email and phone: hidden until the admin asks, and forgotten when the
/// page closes.
class ContactDetails extends ConsumerStatefulWidget {
  const ContactDetails(this.uid, {super.key});

  final String uid;

  @override
  ConsumerState<ContactDetails> createState() => _ContactDetailsState();
}

class _ContactDetailsState extends ConsumerState<ContactDetails> {
  AdminData? _contact;
  Object? _error;
  bool _busy = false;

  Future<void> _show() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final AdminData contact = await ref
          .read(adminRepositoryProvider)
          .contact(widget.uid);
      if (mounted) setState(() => _contact = contact);
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AdminLocalizations l = context.l;
    final AdminData? c = _contact;
    if (c != null) {
      return Column(
        children: <Widget>[
          InfoRow(l.email, c.text('email') ?? l.notSet, byUser: true),
          InfoRow(l.phone, c.text('phone') ?? l.notSet, byUser: true),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ActionButton(
          icon: Icons.visibility_outlined,
          label: l.contactShow,
          busy: _busy,
          onPressed: _show,
        ),
        InlineError(_error == null ? null : failureText(l, _error!)),
      ],
    );
  }
}
