import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/routing/app_routes.dart';
import '../../../shared/widgets/bilmarra_logo.dart';
import '../../../shared/widgets/state_views.dart';
import '../../profile/domain/policy.dart';
import '../application/auth_providers.dart';
import '../data/auth_repository.dart';
import '../../../core/errors/app_failure.dart';
import '../domain/phone_verification.dart';
import 'auth_messages.dart';
import 'test_account_dialog.dart';

/// Choose how to sign in: phone, email, Google or Apple. Guests can close
/// it and keep browsing (owner decision D2).
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({this.from, super.key});

  /// Where to return after sign-in (an app route, checked by the router).
  final String? from;

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  SocialProvider? _busy;
  String? _error;

  Future<void> _social(SocialProvider provider) async {
    final AuthRepository repo = ref.read(authRepositoryProvider);
    final AppLocalizations l10n = AppLocalizations.of(context);
    String? testEmail;
    if (repo.usesTestAccounts) {
      // Ask first, so the button does not spin behind the dialog.
      testEmail = await showTestAccountDialog(context, provider);
      if (testEmail == null || !mounted) return;
    }
    setState(() {
      _busy = provider;
      _error = null;
    });
    try {
      if (testEmail != null) {
        await repo.signInWithTestAccount(provider: provider, email: testEmail);
      } else {
        await repo.signInWithProvider(provider);
      }
      // The router moves on once the session changes.
    } on AppFailure catch (e) {
      if (e.code != AppFailureCode.cancelled && mounted) {
        setState(() => _error = l10n.authFailure(e.code));
      }
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool testMode = ref.watch(authRepositoryProvider).usesTestAccounts;
    final bool busy = _busy != null;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: l10n.authBrowseAsGuest,
          icon: const Icon(Icons.close),
          // Back to where the guest came from (sign-in is opened with go).
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(AppRoutes.guestReturnPath(widget.from)),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsetsDirectional.fromSTEB(24, 0, 24, 24),
          children: <Widget>[
            if (testMode) ...<Widget>[
              const TestServerBanner(),
              const SizedBox(height: 16),
            ],
            const Center(child: BilmarraLogo(size: 72)),
            const SizedBox(height: 16),
            Text(
              l10n.authWelcomeTitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              l10n.authWelcomeBody,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 28),
            FilledButton.icon(
              onPressed: busy
                  ? null
                  : () => context.push(
                      AppRoutes.withFrom(AppRoutes.signInPhone, widget.from),
                    ),
              icon: const Icon(Icons.phone_iphone),
              label: Text(l10n.authContinuePhone),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: busy
                  ? null
                  : () => context.push(
                      AppRoutes.withFrom(AppRoutes.signInEmail, widget.from),
                    ),
              icon: const Icon(Icons.mail_outline),
              label: Text(l10n.authContinueEmail),
            ),
            const SizedBox(height: 12),
            _SocialButton(
              label: l10n.authContinueGoogle,
              icon: Icons.g_mobiledata,
              busy: _busy == SocialProvider.google,
              onPressed: busy ? null : () => _social(SocialProvider.google),
            ),
            const SizedBox(height: 12),
            _SocialButton(
              label: l10n.authContinueApple,
              icon: Icons.apple,
              busy: _busy == SocialProvider.apple,
              onPressed: busy ? null : () => _social(SocialProvider.apple),
            ),
            InlineError(_error),
            const SizedBox(height: 24),
            Text(
              l10n.authPoliciesNote,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            Wrap(
              alignment: WrapAlignment.center,
              children: <Widget>[
                for (final PolicyType type in PolicyType.values)
                  TextButton(
                    onPressed: () => context.push(AppRoutes.policy(type)),
                    child: Text(l10n.policyTitle(type.name)),
                  ),
              ],
            ),
            TextButton(
              onPressed: () =>
                  context.go(AppRoutes.guestReturnPath(widget.from)),
              child: Text(l10n.authBrowseAsGuest),
            ),
          ],
        ),
      ),
    );
  }
}

class _SocialButton extends StatelessWidget {
  const _SocialButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    required this.busy,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: onPressed,
    icon: busy
        ? const SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Icon(icon),
    label: Text(label),
  );
}
