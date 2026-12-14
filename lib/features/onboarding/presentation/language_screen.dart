import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/localization/locale_controller.dart';
import '../../../shared/widgets/bilmarra_logo.dart';

/// First-run language choice (SPEC section 25, screen 2).
class LanguageScreen extends ConsumerStatefulWidget {
  const LanguageScreen({super.key});

  @override
  ConsumerState<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends ConsumerState<LanguageScreen> {
  Locale _selected = kSupportedLocales.first;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        // Scrolls when text is large; the button stays at the bottom.
        child: CustomScrollView(
          slivers: <Widget>[
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    const SizedBox(height: 32),
                    const Center(child: BilmarraLogo(size: 80)),
                    const SizedBox(height: 32),
                    Text(
                      l10n.languageTitle,
                      style: theme.textTheme.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.languageSubtitle,
                      style: theme.textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 32),
                    RadioGroup<Locale>(
                      groupValue: _selected,
                      onChanged: (Locale? l) {
                        if (l != null) setState(() => _selected = l);
                      },
                      child: Column(
                        children: <Widget>[
                          _LanguageTile(
                            locale: const Locale('ar'),
                            label: l10n.languageArabic,
                          ),
                          const SizedBox(height: 12),
                          _LanguageTile(
                            locale: const Locale('en'),
                            label: l10n.languageEnglish,
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    FilledButton(
                      onPressed: () => ref
                          .read(localeControllerProvider.notifier)
                          .setLocale(_selected),
                      child: Text(l10n.continueButton),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LanguageTile extends StatelessWidget {
  const _LanguageTile({required this.locale, required this.label});

  final Locale locale;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: RadioListTile<Locale>(
        value: locale,
        title: Text(label),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}
