import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/state_views.dart';
import '../application/admin_providers.dart';
import '../domain/admin_failure.dart';
import '../l10n/generated/admin_localizations.dart';
import 'admin_shell.dart';
import 'admin_widgets.dart';

class AdminSignInPage extends ConsumerStatefulWidget {
  const AdminSignInPage({super.key});

  @override
  ConsumerState<AdminSignInPage> createState() => _AdminSignInPageState();
}

class _AdminSignInPageState extends ConsumerState<AdminSignInPage> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  bool _busy = false;
  Object? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (_busy || !_form.currentState!.validate()) return;
    ref.read(signInNoticeProvider.notifier).clear();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(adminAuthRepositoryProvider)
          .signIn(_email.text, _password.text);
      // The router opens the dashboard when the session arrives.
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AdminLocalizations l = context.l;
    final AdminFailureCode? notice = ref.watch(signInNoticeProvider);
    if (ref.watch(adminSessionProvider).isLoading) {
      return const Scaffold(body: LoadingView());
    }
    final Object? error =
        _error ?? (notice == null ? null : AdminFailure(notice));
    String? needed(String? v) =>
        (v ?? '').trim().isEmpty ? l.fieldRequired : null;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            const AdminTestBanner(),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Form(
                      key: _form,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Semantics(
                            header: true,
                            child: Text(
                              l.signInTitle,
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(l.signInBody),
                          const SizedBox(height: 24),
                          TextFormField(
                            controller: _email,
                            enabled: !_busy,
                            autofocus: true,
                            keyboardType: TextInputType.emailAddress,
                            textDirection: TextDirection.ltr,
                            decoration: InputDecoration(labelText: l.email),
                            validator: needed,
                            textInputAction: TextInputAction.next,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _password,
                            enabled: !_busy,
                            obscureText: true,
                            textDirection: TextDirection.ltr,
                            decoration: InputDecoration(labelText: l.password),
                            validator: needed,
                            onFieldSubmitted: (_) => _signIn(),
                          ),
                          InlineError(
                            error == null ? null : failureText(l, error),
                          ),
                          const SizedBox(height: 20),
                          BusyButton(
                            label: l.signIn,
                            busy: _busy,
                            onPressed: _signIn,
                          ),
                          const SizedBox(height: 16),
                          const DisplayControls(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
