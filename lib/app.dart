import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/localization/generated/app_localizations.dart';
import 'core/localization/locale_controller.dart';
import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_mode_controller.dart';
import 'features/profile/application/profile_providers.dart';
import 'features/trips/application/trips_providers.dart';

class BilmarraApp extends ConsumerWidget {
  const BilmarraApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final GoRouter router = ref.watch(routerProvider);
    final Locale? locale = ref.watch(localeControllerProvider);
    // Recent searches and the chosen home area are personal: clear them on
    // sign-out and after account deletion (which signs the user out).
    ref.listen<String?>(currentUidProvider, (String? before, String? now) {
      if (before != null && now == null) {
        ref.read(recentSearchesProvider.notifier).clear();
        ref.read(homeAreaProvider.notifier).reset();
      }
    });
    return MaterialApp.router(
      onGenerateTitle: (BuildContext context) =>
          AppLocalizations.of(context).appName,
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      // Before the user picks a language, Arabic is the default.
      locale: locale ?? kSupportedLocales.first,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ref.watch(themeModeControllerProvider),
    );
  }
}

/// Shown instead of the app when the build has no Firebase project (a
/// release build before the owner approves one). Not reachable in debug.
class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({this.notConfigured = true, super.key});

  /// True: no real Firebase project in a release build. False: another
  /// start-up error (for example no connection on first start).
  final bool notConfigured;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Builder(
        builder: (BuildContext context) => Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Text(
                notConfigured
                    ? AppLocalizations.of(context).startupNotConfigured
                    : AppLocalizations.of(context).startupFailed,
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
