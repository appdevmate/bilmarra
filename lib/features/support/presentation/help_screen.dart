import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/routing/app_routes.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/state_views.dart';
import '../../profile/application/profile_providers.dart';
import '../../profile/domain/policy.dart';
import '../application/support_providers.dart';
import '../domain/support_request.dart';
import 'support_labels.dart';

/// Help (SPEC 22-K): questions and answers for everyone, also guests and
/// offline; writing to the team for signed-in people, also suspended ones.
class HelpScreen extends ConsumerWidget {
  const HelpScreen({super.key});

  static List<(String, String)> questions(AppLocalizations l) =>
      <(String, String)>[
        (l.faqWhatQ, l.faqWhatA),
        (l.faqAskQ, l.faqAskA),
        (l.faqTripQ, l.faqTripA),
        (l.faqPayQ, l.faqPayA),
        (l.faqCodeQ, l.faqCodeA),
        (l.faqCancelQ, l.faqCancelA),
        (l.faqProblemQ, l.faqProblemA),
        (l.faqItemsQ, l.faqItemsA),
        (l.faqPhoneQ, l.faqPhoneA),
        (l.faqReportQ, l.faqReportA),
        (l.faqLevelsQ, l.faqLevelsA),
        (l.faqDeleteQ, l.faqDeleteA),
      ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    // Also without a profile (Phase 10): a person who cannot make one can ask.
    final SessionStatus session = ref.watch(sessionStatusProvider);
    final bool ready =
        session == SessionStatus.ready || session == SessionStatus.needsProfile;
    Widget heading(String text) => Semantics(
      header: true,
      child: Text(
        text,
        style: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
    );
    return Scaffold(
      appBar: AppBar(title: Text(l10n.helpTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            heading(l10n.helpQuestions),
            const SizedBox(height: 8),
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: <Widget>[
                  for (final (String q, String a) in questions(l10n))
                    ExpansionTile(
                      title: Text(q),
                      expandedCrossAxisAlignment: CrossAxisAlignment.start,
                      childrenPadding: const EdgeInsetsDirectional.fromSTEB(
                        16,
                        0,
                        16,
                        16,
                      ),
                      children: <Widget>[
                        Text(a),
                        if (q == l10n.faqItemsQ)
                          TextButton(
                            onPressed: () => context.push(
                              AppRoutes.policy(PolicyType.guidelines),
                            ),
                            child: Text(l10n.helpSeeItems),
                          ),
                      ],
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            heading(l10n.helpWrite),
            const SizedBox(height: 4),
            Text(l10n.helpWriteBody),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => ready
                  ? context.push(AppRoutes.helpNew)
                  : context.go(AppRoutes.signInFrom(AppRoutes.helpNew)),
              icon: const Icon(Icons.edit_outlined),
              label: Text(ready ? l10n.helpNew : l10n.helpWriteSignIn),
            ),
            if (ready) ...<Widget>[
              const SizedBox(height: 24),
              heading(l10n.helpMine),
              const SizedBox(height: 8),
              const _MyQuestions(),
            ],
          ],
        ),
      ),
    );
  }
}

class _MyQuestions extends ConsumerWidget {
  const _MyQuestions();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return switch (ref.watch(mySupportRequestsProvider)) {
      AsyncData(value: final List<SupportRequest> list) when list.isEmpty =>
        Text(l10n.helpMineEmpty),
      AsyncData(value: final List<SupportRequest> list) => Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: <Widget>[
            for (final SupportRequest r in list)
              ListTile(
                title: Text(l10n.helpTopicName(r.topic.name)),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(Formatters.dayTime(context, r.updatedAt)),
                    const SizedBox(height: 4),
                    SupportStatusChip(status: r.status),
                  ],
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(AppRoutes.helpRequest(r.id)),
              ),
          ],
        ),
      ),
      AsyncError() => ErrorView(
        onRetry: () => ref.invalidate(mySupportRequestsProvider),
      ),
      _ => const LoadingView(),
    };
  }
}
