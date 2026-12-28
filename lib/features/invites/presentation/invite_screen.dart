import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/invites_providers.dart';
import '../data/invites_repository.dart';

/// Invite a friend (SPEC 22-H, decision D5): a code to copy and how many
/// people joined. No reward, and never who joined.
class InviteScreen extends ConsumerWidget {
  const InviteScreen({super.key});

  Future<void> _copy(BuildContext context, String code) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: code));
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.inviteCopied)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.inviteTitle)),
      body: SafeArea(
        child: switch (ref.watch(myInviteProvider)) {
          AsyncData(value: final InviteInfo info) => ListView(
            padding: const EdgeInsets.all(24),
            children: <Widget>[
              Text(l10n.inviteBody, style: theme.textTheme.bodyLarge),
              const SizedBox(height: 24),
              Text(
                l10n.inviteCodeLabel,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              // Codes are always read from left to right.
              Directionality(
                textDirection: TextDirection.ltr,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: SelectableText(
                    semanticsLabel: info.code.split('').join(' '),
                    '${info.code.substring(0, 4)} ${info.code.substring(4)}',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: 2,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => _copy(context, info.code),
                icon: const Icon(Icons.copy),
                label: Text(l10n.inviteCopy),
              ),
              const SizedBox(height: 24),
              Text(
                l10n.inviteJoined(info.joined),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                l10n.inviteNoReward,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
          AsyncError(error: InvitesOffException()) => EmptyView(
            icon: Icons.group_off_outlined,
            title: l10n.inviteOff,
          ),
          AsyncError() => ErrorView(
            onRetry: () => ref.invalidate(myInviteProvider),
          ),
          _ => const LoadingView(),
        },
      ),
    );
  }
}
