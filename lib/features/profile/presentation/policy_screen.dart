import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../domain/policy.dart';

/// Terms of Service, Privacy Policy or Community Guidelines.
/// DRAFT text: it must be reviewed by a lawyer before launch.
class PolicyScreen extends StatelessWidget {
  const PolicyScreen({required this.type, super.key});

  final PolicyType type;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.policyTitle(type.name))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: <Widget>[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: scheme.tertiaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                l10n.policyDraftBanner,
                style: TextStyle(color: scheme.onTertiaryContainer),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              l10n.policyBody(type.name),
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }
}
