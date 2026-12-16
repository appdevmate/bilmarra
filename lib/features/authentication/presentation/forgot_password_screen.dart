import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/auth_providers.dart';
import '../../../core/errors/app_failure.dart';
import '../domain/auth_validators.dart';
import 'auth_messages.dart';
import 'test_mode_banner.dart';

/// Sends a password reset email. The answer is the same whether or not the
/// email has an account, so nobody can test which emails are registered.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _email = TextEditingController();
  bool _busy = false;
  bool _sent = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    final AppLocalizations l10n = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).sendPasswordReset(_email.text);
      if (mounted) setState(() => _sent = true);
    } on AppFailure catch (e) {
      if (!mounted) return;
      // Unknown email: show the same success message (no account guessing).
      if (e.code == AppFailureCode.invalidCredentials) {
        setState(() => _sent = true);
      } else {
        setState(() => _error = l10n.authFailure(e.code));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.authResetTitle)),
      body: SafeArea(
        child: _sent
            ? EmptyView(
                icon: Icons.mark_email_read_outlined,
                title: l10n.authResetSentTitle,
                message: l10n.authResetSentBody,
              )
            : Form(
                key: _form,
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  children: <Widget>[
                    const TestModeBanner(),
                    Text(l10n.authResetBody),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      textDirection: TextDirection.ltr,
                      autofillHints: const <String>[AutofillHints.email],
                      decoration: InputDecoration(
                        labelText: l10n.authEmailLabel,
                        prefixIcon: const Icon(Icons.mail_outline),
                      ),
                      validator: (String? v) =>
                          l10n.authField(AuthValidators.email(v)),
                      onFieldSubmitted: (_) => _submit(),
                    ),
                    InlineError(_error),
                    const SizedBox(height: 24),
                    BusyButton(
                      label: l10n.authResetSend,
                      busy: _busy,
                      onPressed: _submit,
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
