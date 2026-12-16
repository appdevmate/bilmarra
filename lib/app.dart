import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/localization/generated/app_localizations.dart';
import 'core/localization/locale_controller.dart';
import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_mode_controller.dart';
import 'features/authentication/application/auth_providers.dart';
import 'features/authentication/data/auth_repository.dart';
import 'features/profile/application/profile_providers.dart';
import 'features/trips/application/trips_providers.dart';

class BilmarraApp extends ConsumerStatefulWidget {
  const BilmarraApp({super.key});

  @override
  ConsumerState<BilmarraApp> createState() => _BilmarraAppState();
}

class _BilmarraAppState extends ConsumerState<BilmarraApp> {
  final GlobalKey<ScaffoldMessengerState> _messenger =
      GlobalKey<ScaffoldMessengerState>();
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // BLM-T-0045: when the app opens, a user signs in, or the app comes
    // back to the front, check the account still exists. If it was deleted
    // elsewhere (or the emulators restarted), sign out instead of failing
    // on every call.
    ref.listenManual<String?>(currentUidProvider, (
      String? before,
      String? now,
    ) {
      if (before != null && now == null) _clearPersonalData(before);
      if (now != null) _checkAccount();
    }, fireImmediately: true);
    _lifecycle = AppLifecycleListener(onResume: _checkAccount);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  /// Recent searches, the chosen home area and the unfinished trip are
  /// personal: cleared on sign-out and after account deletion (which signs
  /// the user out).
  void _clearPersonalData(String uid) {
    ref.read(recentSearchesProvider.notifier).clear();
    ref.read(homeAreaProvider.notifier).reset();
    ref.read(tripDraftStoreProvider).clear(uid);
  }

  Future<void> _checkAccount() async {
    final AuthRepository auth = ref.read(authRepositoryProvider);
    if (auth.currentUser == null) return;
    final AccountCheck result = await auth.checkAccount();
    if (result != AccountCheck.gone || !mounted) return;
    await auth.signOut();
    final Locale locale =
        ref.read(localeControllerProvider) ?? kSupportedLocales.first;
    _messenger.currentState?.showSnackBar(
      SnackBar(
        content: Text(lookupAppLocalizations(locale).accountGoneSignedOut),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final GoRouter router = ref.watch(routerProvider);
    final Locale? locale = ref.watch(localeControllerProvider);
    return MaterialApp.router(
      scaffoldMessengerKey: _messenger,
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
