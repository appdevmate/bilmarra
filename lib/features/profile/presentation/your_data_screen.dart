import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/routing/app_routes.dart';
import '../domain/policy.dart';

/// Profile > Your data (Phase 10, D1 and D2): what is kept, for how long,
/// and what the person can do. The times are in docs/data-retention.md and
/// functions/src/config.ts (RETENTION).
class YourDataScreen extends StatelessWidget {
  const YourDataScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final TextTheme text = Theme.of(context).textTheme;
    Widget title(String t) => Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(4, 24, 4, 8),
      child: Semantics(header: true, child: Text(t, style: text.titleMedium)),
    );
    Widget kept(IconData icon, String name, String body) =>
        ListTile(leading: Icon(icon), title: Text(name), subtitle: Text(body));
    Widget link(IconData icon, String name, String location) => ListTile(
      leading: Icon(icon),
      title: Text(name),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.push(location),
    );
    return Scaffold(
      appBar: AppBar(title: Text(l10n.yourDataTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            Text(l10n.yourDataIntro, style: text.bodyLarge),
            const SizedBox(height: 8),
            Text(l10n.yourDataPrivateNote),
            title(l10n.yourDataKeepTitle),
            Card(
              child: Column(
                children: <Widget>[
                  kept(
                    Icons.chat_bubble_outline,
                    l10n.yourDataChats,
                    l10n.yourDataChatsBody,
                  ),
                  kept(
                    Icons.shopping_bag_outlined,
                    l10n.yourDataOrders,
                    l10n.yourDataOrdersBody,
                  ),
                  kept(
                    Icons.flag_outlined,
                    l10n.yourDataReports,
                    l10n.yourDataReportsBody,
                  ),
                  kept(
                    Icons.help_outline,
                    l10n.yourDataHelp,
                    l10n.yourDataHelpBody,
                  ),
                  kept(
                    Icons.person_outline,
                    l10n.yourDataAccount,
                    l10n.yourDataAccountBody,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(l10n.yourDataOpenNote),
            title(l10n.yourDataSafetyTitle),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(l10n.yourDataSafetyBody),
              ),
            ),
            title(l10n.yourDataChoicesTitle),
            Card(
              child: Column(
                children: <Widget>[
                  link(
                    Icons.notifications_none,
                    l10n.notificationSettingsTitle,
                    AppRoutes.notificationSettings,
                  ),
                  link(Icons.block, l10n.blockedTitle, AppRoutes.blockedPeople),
                  link(
                    Icons.description_outlined,
                    l10n.policyTitle(PolicyType.privacy.name),
                    AppRoutes.policy(PolicyType.privacy),
                  ),
                  link(
                    Icons.delete_outline,
                    l10n.deleteAccountTitle,
                    AppRoutes.account,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
