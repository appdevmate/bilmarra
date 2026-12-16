import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/routing/app_routes.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/auth_providers.dart';
import '../../../core/errors/app_failure.dart';
import '../domain/auth_validators.dart';
import 'auth_messages.dart';
import 'test_mode_banner.dart';

/// Email + password: sign in, or create an account (then verify the email).
class EmailAuthScreen extends ConsumerStatefulWidget {
  const EmailAuthScreen({this.from, this.startWithSignUp = false, super.key});

  final String? from;
  final bool startWithSignUp;

  @override
  ConsumerState<EmailAuthScreen> createState() => _EmailAuthScreenState();
}

class _EmailAuthScreenState extends ConsumerState<EmailAuthScreen> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  late bool _signUp = widget.startWithSignUp;
  bool _obscure = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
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
      final repo = ref.read(authRepositoryProvider);
      if (_signUp) {
        await repo.signUpWithEmail(
          email: _email.text,
          password: _password.text,
        );
      } else {
        await repo.signInWithEmail(
          email: _email.text,
          password: _password.text,
        );
      }
      TextInput.finishAutofillContext();
      // The router moves on (verify email / complete profile / back).
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = l10n.authFailure(e.code));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(_signUp ? l10n.authCreateAccount : l10n.authSignIn),
      ),
      body: SafeArea(
        child: Form(
          key: _form,
          child: AutofillGroup(
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: <Widget>[
                const TestModeBanner(),
                SegmentedButton<bool>(
                  segments: <ButtonSegment<bool>>[
                    ButtonSegment<bool>(
                      value: false,
                      label: Text(l10n.authSignIn),
                    ),
                    ButtonSegment<bool>(
                      value: true,
                      label: Text(l10n.authCreateAccount),
                    ),
                  ],
                  selected: <bool>{_signUp},
                  onSelectionChanged: _busy
                      ? null
                      : (Set<bool> s) => setState(() {
                          _signUp = s.first;
                          _error = null;
                        }),
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  textDirection: TextDirection.ltr,
                  autofillHints: const <String>[AutofillHints.email],
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: l10n.authEmailLabel,
                    prefixIcon: const Icon(Icons.mail_outline),
                  ),
                  validator: (String? v) =>
                      l10n.authField(AuthValidators.email(v)),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _password,
                  obscureText: _obscure,
                  textDirection: TextDirection.ltr,
                  autofillHints: <String>[
                    if (_signUp)
                      AutofillHints.newPassword
                    else
                      AutofillHints.password,
                  ],
                  decoration: InputDecoration(
                    labelText: l10n.authPasswordLabel,
                    helperText: _signUp ? l10n.authPasswordRule : null,
                    helperMaxLines: 3,
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      tooltip: _obscure
                          ? l10n.authShowPassword
                          : l10n.authHidePassword,
                      icon: Icon(
                        _obscure ? Icons.visibility : Icons.visibility_off,
                      ),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                  validator: (String? v) => l10n.authField(
                    _signUp
                        ? AuthValidators.newPassword(v)
                        : AuthValidators.existingPassword(v),
                  ),
                  onFieldSubmitted: (_) => _submit(),
                ),
                if (!_signUp)
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(
                      onPressed: () => context.push(AppRoutes.forgotPassword),
                      child: Text(l10n.authForgotPassword),
                    ),
                  ),
                InlineError(_error),
                const SizedBox(height: 24),
                BusyButton(
                  label: _signUp ? l10n.authCreateAccount : l10n.authSignIn,
                  busy: _busy,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
