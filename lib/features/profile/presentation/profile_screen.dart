import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/localization/locale_controller.dart';
import '../../../core/theme/theme_mode_controller.dart';

/// Profile tab. Phase 1: language and theme settings only.
/// Sign-in, profile editing and account deletion come in Phase 2.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Locale current =
        ref.watch(localeControllerProvider) ?? kSupportedLocales.first;
    final ThemeMode mode = ref.watch(themeModeControllerProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.profileTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Card(
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.person)),
              title: Text(l10n.profileGuest),
              subtitle: Text(l10n.profileSignInLater),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            l10n.settingsLanguage,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: <ButtonSegment<String>>[
              ButtonSegment<String>(
                value: 'ar',
                label: Text(l10n.languageArabic),
              ),
              ButtonSegment<String>(
                value: 'en',
                label: Text(l10n.languageEnglish),
              ),
            ],
            selected: <String>{current.languageCode},
            onSelectionChanged: (Set<String> s) => ref
                .read(localeControllerProvider.notifier)
                .setLocale(Locale(s.first)),
          ),
          const SizedBox(height: 24),
          Text(
            l10n.settingsTheme,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          SegmentedButton<ThemeMode>(
            segments: <ButtonSegment<ThemeMode>>[
              ButtonSegment<ThemeMode>(
                value: ThemeMode.system,
                icon: const Icon(Icons.brightness_auto),
                label: Text(l10n.themeSystem),
              ),
              ButtonSegment<ThemeMode>(
                value: ThemeMode.light,
                icon: const Icon(Icons.light_mode),
                label: Text(l10n.themeLight),
              ),
              ButtonSegment<ThemeMode>(
                value: ThemeMode.dark,
                icon: const Icon(Icons.dark_mode),
                label: Text(l10n.themeDark),
              ),
            ],
            selected: <ThemeMode>{mode},
            onSelectionChanged: (Set<ThemeMode> s) => ref
                .read(themeModeControllerProvider.notifier)
                .setThemeMode(s.first),
          ),
        ],
      ),
    );
  }
}
