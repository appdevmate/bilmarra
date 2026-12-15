import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/routing/app_routes.dart';
import '../../../shared/widgets/state_views.dart';
import '../../profile/application/account_controller.dart';
import '../application/auth_providers.dart';
import '../domain/auth_failure.dart';
import '../domain/auth_user.dart';
import 'auth_messages.dart';

/// Asks the user to open the link in the verification email. Not blocking:
/// "Later" continues (a verified email is needed for the Level 1 badge).
class VerifyEmailScreen extends ConsumerStatefulWidget {
  const VerifyEmailScreen({this.from, super.key});

  /// Passed on to the complete-profile screen.
  final String? from;

  static const Duration resendCooldown = Duration(seconds: 60);

  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen> {
  bool _busy = false;
  String? _message;
  bool _isError = false;
  int _cooldown = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _check() async {
    await _run(() async {
      await ref.read(authRepositoryProvider).reloadUser();
      final AuthUser? user = ref.read(authRepositoryProvider).currentUser;
      if (!mounted) return;
      final AppLocalizations l10n = AppLocalizations.of(context);
      if (user?.emailVerified ?? false) {
        // Users who already have a profile may move up to Level 1.
        unawaited(
          ref.read(accountControllerProvider).refreshVerificationQuietly(),
        );
        _continue();
      } else {
        setState(() {
          _message = l10n.verifyEmailNotYet;
          _isError = true;
        });
      }
    });
  }

  Future<void> _resend() async {
    await _run(() async {
      await ref.read(authRepositoryProvider).sendEmailVerification();
      if (!mounted) return;
      setState(() {
        _message = AppLocalizations.of(context).verifyEmailSent;
        _isError = false;
        _cooldown = VerifyEmailScreen.resendCooldown.inSeconds;
      });
      _timer?.cancel();
      _timer = Timer.periodic(const Duration(seconds: 1), (Timer t) {
        if (!mounted) return t.cancel();
        setState(() => _cooldown--);
        if (_cooldown <= 0) t.cancel();
      });
    });
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    final AppLocalizations l10n = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await action();
    } on AuthFailure catch (e) {
      if (mounted) {
        setState(() {
          _message = l10n.authFailure(e.code);
          _isError = true;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _continue() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.withFrom(AppRoutes.completeProfile, widget.from));
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String email = ref.watch(authStateProvider).value?.email ?? '';
    final bool testMode = ref.watch(authRepositoryProvider).usesTestAccounts;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.verifyEmailTitle),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: <Widget>[
            if (testMode) ...<Widget>[
              const TestServerBanner(),
              const SizedBox(height: 16),
            ],
            Icon(
              Icons.mark_email_unread_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              l10n.verifyEmailBody('\u2066$email\u2069'),
              textAlign: TextAlign.center,
            ),
            if (testMode) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                l10n.verifyEmailTestHint,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            if (_message != null && !_isError) ...<Widget>[
              const SizedBox(height: 12),
              Semantics(
                liveRegion: true,
                child: Text(_message!, textAlign: TextAlign.center),
              ),
            ],
            InlineError(_isError ? _message : null),
            const SizedBox(height: 24),
            BusyButton(
              label: l10n.verifyEmailDone,
              busy: _busy,
              onPressed: _check,
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: _busy || _cooldown > 0 ? null : _resend,
              child: Text(
                _cooldown > 0
                    ? l10n.resendIn(_cooldown)
                    : l10n.verifyEmailResend,
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _busy ? null : _continue,
              child: Text(l10n.later),
            ),
          ],
        ),
      ),
    );
  }
}
