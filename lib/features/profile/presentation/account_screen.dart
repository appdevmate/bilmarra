import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/routing/app_routes.dart';
import '../../../shared/widgets/state_views.dart';
import '../../authentication/application/auth_providers.dart';
import '../../authentication/data/auth_repository.dart';
import '../../authentication/domain/auth_failure.dart';
import '../../authentication/domain/auth_user.dart';
import '../../authentication/presentation/auth_messages.dart';
import '../../verification/presentation/verification_status_card.dart';
import '../application/profile_providers.dart';
import '../application/account_controller.dart';
import 'sign_out_dialog.dart';

/// Account and security: email, phone, password, verification level, sign
/// out and delete account (required by both app stores).
class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AuthUser? user = ref.watch(authStateProvider).value;
    final int level =
        ref.watch(myProfileProvider).value?.verificationLevel ?? 0;
    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.accountTitle)),
        body: const LoadingView(),
      );
    }
    // Phone numbers read left to right, also in Arabic.
    String ltr(String s) => '\u2066$s\u2069';
    return Scaffold(
      appBar: AppBar(title: Text(l10n.accountTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            VerificationStatusCard(user: user, level: level),
            const SizedBox(height: 8),
            Text(
              l10n.accountPrivateNote,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: <Widget>[
                  ListTile(
                    leading: const Icon(Icons.mail_outline),
                    title: Text(l10n.authEmailLabel),
                    subtitle: Text(
                      !user.hasEmail
                          ? l10n.accountNotAdded
                          : '${ltr(user.email!)}\n${user.emailVerified ? l10n.accountVerified : l10n.accountNotVerified}',
                    ),
                    isThreeLine: user.hasEmail,
                    trailing: !user.hasEmail
                        ? TextButton(
                            onPressed: () => context.push(AppRoutes.addEmail),
                            child: Text(l10n.add),
                          )
                        : !user.emailVerified
                        ? TextButton(
                            onPressed: () =>
                                context.push(AppRoutes.verifyEmail),
                            child: Text(l10n.accountVerify),
                          )
                        : null,
                  ),
                  ListTile(
                    leading: const Icon(Icons.phone_iphone),
                    title: Text(l10n.phoneLabel),
                    subtitle: Text(
                      user.hasPhone
                          ? '${ltr(user.phoneNumber!)}\n${l10n.accountVerified}'
                          : l10n.accountNotAdded,
                    ),
                    isThreeLine: user.hasPhone,
                    trailing: user.hasPhone
                        ? null
                        : TextButton(
                            onPressed: () => context.push(AppRoutes.addPhone),
                            child: Text(l10n.add),
                          ),
                  ),
                  if (user.hasPassword)
                    ListTile(
                      leading: const Icon(Icons.password),
                      title: Text(l10n.passwordChangeTitle),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push(AppRoutes.changePassword),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: () => confirmSignOut(context, ref),
              icon: const Icon(Icons.logout),
              label: Text(l10n.signOut),
            ),
            const SizedBox(height: 32),
            Text(
              l10n.deleteAccountTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(l10n.deleteAccountBody),
            const SizedBox(height: 12),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error,
                foregroundColor: Theme.of(context).colorScheme.onError,
              ),
              onPressed: () => deleteAccountFlow(context, ref),
              icon: const Icon(Icons.delete_forever_outlined),
              label: Text(l10n.deleteAccountButton),
            ),
          ],
        ),
      ),
    );
  }
}

/// Two-step confirmation, then the backend deletes everything. If the last
/// sign-in is older than 5 minutes, the user is asked to sign in again.
Future<void> deleteAccountFlow(BuildContext context, WidgetRef ref) async {
  final AppLocalizations l10n = AppLocalizations.of(context);
  final bool? confirmed = await showDialog<bool>(
    context: context,
    builder: (_) => const _DeleteConfirmDialog(),
  );
  if (confirmed != true || !context.mounted) return;

  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
  final GoRouter router = GoRouter.of(context);
  // Read before any await: this screen may be gone when the work ends.
  final AuthRepository auth = ref.read(authRepositoryProvider);
  final NavigatorState rootNavigator = Navigator.of(
    context,
    rootNavigator: true,
  );
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => PopScope(
      canPop: false,
      child: AlertDialog(
        content: Row(
          children: <Widget>[
            const CircularProgressIndicator(),
            const SizedBox(width: 16),
            Expanded(child: Text(l10n.deleteAccountWorking)),
          ],
        ),
      ),
    ),
  );
  void closeProgress() {
    if (rootNavigator.mounted) rootNavigator.pop();
  }

  try {
    await ref.read(accountControllerProvider).deleteAccount();
    closeProgress();
    router.go(AppRoutes.home);
    messenger.showSnackBar(SnackBar(content: Text(l10n.deleteAccountDone)));
  } on AuthFailure catch (e) {
    closeProgress();
    if (e.code == AuthFailureCode.requiresRecentSignIn) {
      if (!context.mounted) {
        return;
      }
      final bool? again = await showDialog<bool>(
        context: context,
        builder: (BuildContext dialog) => AlertDialog(
          title: Text(l10n.deleteAccountSignInAgainTitle),
          content: Text(l10n.deleteAccountSignInAgainBody),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialog).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialog).pop(true),
              child: Text(l10n.authSignIn),
            ),
          ],
        ),
      );
      if (again == true) {
        await auth.signOut();
        router.go(AppRoutes.withFrom(AppRoutes.signIn, AppRoutes.account));
      }
    } else {
      messenger.showSnackBar(SnackBar(content: Text(l10n.authFailure(e.code))));
    }
  }
}

class _DeleteConfirmDialog extends StatefulWidget {
  const _DeleteConfirmDialog();

  @override
  State<_DeleteConfirmDialog> createState() => _DeleteConfirmDialogState();
}

class _DeleteConfirmDialogState extends State<_DeleteConfirmDialog> {
  bool _understood = false;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.deleteAccountConfirmTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(l10n.deleteAccountConfirmBody),
            const SizedBox(height: 8),
            CheckboxListTile(
              value: _understood,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(l10n.deleteAccountUnderstand),
              onChanged: (bool? v) => setState(() => _understood = v ?? false),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
            foregroundColor: Theme.of(context).colorScheme.onError,
          ),
          onPressed: _understood ? () => Navigator.of(context).pop(true) : null,
          child: Text(l10n.deleteAccountButton),
        ),
      ],
    );
  }
}
