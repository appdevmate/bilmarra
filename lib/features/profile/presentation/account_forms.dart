import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../shared/widgets/state_views.dart';
import '../../authentication/application/auth_providers.dart';
import '../../authentication/domain/auth_failure.dart';
import '../../authentication/domain/auth_validators.dart';
import '../../authentication/presentation/auth_messages.dart';
import '../../authentication/presentation/test_mode_banner.dart';

/// Adds email + password to an account without one (for example a
/// phone-only account), then sends the verification email.
class AddEmailScreen extends ConsumerStatefulWidget {
  const AddEmailScreen({super.key});

  @override
  ConsumerState<AddEmailScreen> createState() => _AddEmailScreenState();
}

class _AddEmailScreenState extends ConsumerState<AddEmailScreen> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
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
      await ref
          .read(authRepositoryProvider)
          .linkEmailPassword(email: _email.text, password: _password.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.verifyEmailSent)));
      context.pop();
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = l10n.authFailure(e.code));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.emailAddTitle)),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: <Widget>[
              const TestModeBanner(),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textDirection: TextDirection.ltr,
                autofillHints: const <String>[AutofillHints.email],
                decoration: InputDecoration(labelText: l10n.authEmailLabel),
                validator: (String? v) =>
                    l10n.authField(AuthValidators.email(v)),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _password,
                obscureText: true,
                textDirection: TextDirection.ltr,
                autofillHints: const <String>[AutofillHints.newPassword],
                decoration: InputDecoration(
                  labelText: l10n.authPasswordLabel,
                  helperText: l10n.authPasswordRule,
                  helperMaxLines: 3,
                ),
                validator: (String? v) =>
                    l10n.authField(AuthValidators.newPassword(v)),
              ),
              InlineError(_error),
              const SizedBox(height: 24),
              BusyButton(label: l10n.add, busy: _busy, onPressed: _submit),
            ],
          ),
        ),
      ),
    );
  }
}

/// Change password: asks for the current one first (re-authentication).
class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _current = TextEditingController();
  final TextEditingController _next = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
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
      await ref
          .read(authRepositoryProvider)
          .changePassword(
            currentPassword: _current.text,
            newPassword: _next.text,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.passwordChanged)));
      context.pop();
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = l10n.authFailure(e.code));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.passwordChangeTitle)),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: <Widget>[
              const TestModeBanner(),
              TextFormField(
                controller: _current,
                obscureText: true,
                textDirection: TextDirection.ltr,
                autofillHints: const <String>[AutofillHints.password],
                decoration: InputDecoration(labelText: l10n.passwordCurrent),
                validator: (String? v) =>
                    l10n.authField(AuthValidators.existingPassword(v)),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _next,
                obscureText: true,
                textDirection: TextDirection.ltr,
                autofillHints: const <String>[AutofillHints.newPassword],
                decoration: InputDecoration(
                  labelText: l10n.passwordNew,
                  helperText: l10n.authPasswordRule,
                  helperMaxLines: 3,
                ),
                validator: (String? v) =>
                    l10n.authField(AuthValidators.newPassword(v)),
              ),
              InlineError(_error),
              const SizedBox(height: 24),
              BusyButton(label: l10n.save, busy: _busy, onPressed: _submit),
            ],
          ),
        ),
      ),
    );
  }
}
