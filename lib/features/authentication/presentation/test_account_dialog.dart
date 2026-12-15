import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../domain/auth_validators.dart';
import '../domain/phone_verification.dart';
import 'auth_messages.dart';

/// TEST ONLY (emulator builds): asks for an email to use as a test Google /
/// Apple account. Real Google and Apple sign-in need a real Firebase
/// project, which the owner has not approved yet.
Future<String?> showTestAccountDialog(
  BuildContext context,
  SocialProvider provider,
) {
  return showDialog<String>(
    context: context,
    builder: (BuildContext context) => _TestAccountDialog(provider: provider),
  );
}

class _TestAccountDialog extends StatefulWidget {
  const _TestAccountDialog({required this.provider});

  final SocialProvider provider;

  @override
  State<_TestAccountDialog> createState() => _TestAccountDialogState();
}

class _TestAccountDialogState extends State<_TestAccountDialog> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _submit() {
    if (_form.currentState!.validate()) {
      Navigator.of(context).pop(_email.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String provider = widget.provider == SocialProvider.google
        ? l10n.authProviderGoogle
        : l10n.authProviderApple;
    return AlertDialog(
      title: Text(l10n.authTestAccountTitle(provider)),
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(l10n.authTestAccountBody),
            const SizedBox(height: 12),
            TextFormField(
              controller: _email,
              autofocus: true,
              keyboardType: TextInputType.emailAddress,
              textDirection: TextDirection.ltr,
              decoration: InputDecoration(labelText: l10n.authEmailLabel),
              validator: (String? v) => l10n.authField(AuthValidators.email(v)),
              onFieldSubmitted: (_) => _submit(),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: _submit, child: Text(l10n.authContinue)),
      ],
    );
  }
}
