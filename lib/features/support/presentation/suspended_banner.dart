import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/routing/app_routes.dart';
import '../../profile/application/profile_providers.dart';
import '../domain/support_request.dart';

/// Tells a suspended person why (reason group only), what they can still do,
/// and how to write to the team (BLM-D-0019, D4). Nothing for anyone else.
class SuspendedBanner extends ConsumerWidget {
  const SuspendedBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String? reason = ref
        .watch(myPrivateProfileProvider)
        .value
        ?.suspensionReason;
    if (reason == null) return const SizedBox.shrink();
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final TextStyle on = TextStyle(color: colors.onErrorContainer);
    return Semantics(
      container: true,
      child: Container(
        margin: const EdgeInsetsDirectional.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colors.errorContainer,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(
                  Icons.pause_circle_outline,
                  color: colors.onErrorContainer,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.suspendedTitle,
                    style: theme.textTheme.titleMedium?.merge(on),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(l10n.suspendedReason(reason), style: on),
            const SizedBox(height: 4),
            Text(l10n.suspendedBody, style: on),
            const SizedBox(height: 8),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: colors.onErrorContainer,
                side: BorderSide(color: colors.onErrorContainer),
              ),
              onPressed: () => context.push(
                AppRoutes.helpNewAbout(topic: SupportTopic.suspension.name),
              ),
              child: Text(l10n.suspendedWrite),
            ),
          ],
        ),
      ),
    );
  }
}
