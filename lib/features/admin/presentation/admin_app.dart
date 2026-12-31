import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/localization/locale_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_mode_controller.dart';
import '../application/admin_providers.dart';
import '../domain/admin_query.dart';
import '../l10n/generated/admin_localizations.dart';
import 'admin_routes.dart';
import 'admin_shell.dart';
import 'admin_widgets.dart';
import 'identity_page.dart';
import 'list_page.dart';
import 'overview_page.dart';
import 'problem_page.dart';
import 'report_page.dart';
import 'request_page.dart';
import 'settings_page.dart';
import 'sign_in_page.dart';
import 'support_page.dart';
import 'trip_page.dart';
import 'user_page.dart';

/// Own router: nothing of the phone app can be reached from here.
final adminRouterProvider = Provider<GoRouter>((ref) {
  final ValueNotifier<int> changed = ValueNotifier<int>(0);
  ref
    ..onDispose(changed.dispose)
    ..listen(adminSessionProvider, (_, _) => changed.value++);

  // Side by side, not one inside the other: a list is closed while one of its
  // pages is open, and its address with the filters brings it back.
  List<GoRoute> section(
    AdminListKind kind, [
    Widget Function(String id)? page,
  ]) => <GoRoute>[
    GoRoute(
      path: '/${kind.name}',
      pageBuilder: (_, GoRouterState s) => NoTransitionPage<void>(
        key: s.pageKey,
        child: AdminListPage(
          kind: kind,
          status: s.uri.queryParameters['status'],
          userId: s.uri.queryParameters['user'],
          dates: AdminRoutes.dates(s.uri.queryParameters),
        ),
      ),
    ),
    if (page != null)
      GoRoute(
        path: '/${kind.name}/:id',
        pageBuilder: (_, GoRouterState s) => NoTransitionPage<void>(
          key: s.pageKey,
          child: KeyedSubtree(
            key: ValueKey<String>(s.uri.path),
            child: page(s.pathParameters['id']!),
          ),
        ),
      ),
  ];

  final GoRouter router = GoRouter(
    initialLocation: AdminRoutes.overview,
    refreshListenable: changed,
    redirect: (_, GoRouterState state) {
      final AsyncValue<String?> session = ref.read(adminSessionProvider);
      final bool atSignIn = state.matchedLocation == AdminRoutes.signIn;
      // While the session loads, the sign-in page shows a loader and keeps
      // the address the admin asked for.
      if (session.value == null) {
        return atSignIn
            ? null
            : Uri(
                path: AdminRoutes.signIn,
                queryParameters: <String, String>{'from': '${state.uri}'},
              ).toString();
      }
      if (!atSignIn) return null;
      final String? from = state.uri.queryParameters['from'];
      // Only addresses inside the dashboard.
      return from != null && from.startsWith('/') && !from.startsWith('//')
          ? from
          : AdminRoutes.overview;
    },
    errorBuilder: (BuildContext context, _) => Scaffold(
      body: AdminMessage(
        icon: Icons.search_off,
        text: AdminLocalizations.of(context).pageMissing,
        action: OutlinedButton(
          onPressed: () => context.go(AdminRoutes.overview),
          child: Text(AdminLocalizations.of(context).navOverview),
        ),
      ),
    ),
    routes: <RouteBase>[
      GoRoute(
        path: AdminRoutes.signIn,
        builder: (_, _) => const AdminSignInPage(),
      ),
      ShellRoute(
        builder: (_, GoRouterState state, Widget child) =>
            AdminShell(path: state.uri.path, child: child),
        routes: <RouteBase>[
          GoRoute(
            path: AdminRoutes.overview,
            pageBuilder: (_, _) =>
                const NoTransitionPage<void>(child: OverviewPage()),
          ),
          ...section(AdminListKind.signals),
          ...section(AdminListKind.reports, (String id) => ReportPage(id)),
          ...section(AdminListKind.problems, (String id) => ProblemPage(id)),
          ...section(AdminListKind.users, (String id) => UserPage(id)),
          ...section(AdminListKind.trips, (String id) => TripPage(id)),
          ...section(AdminListKind.requests, (String id) => RequestPage(id)),
          ...section(AdminListKind.support, (String id) => SupportPage(id)),
          ...section(AdminListKind.identity, (String id) => IdentityPage(id)),
          ...section(AdminListKind.log),
          GoRoute(
            path: AdminRoutes.settings,
            pageBuilder: (_, _) =>
                const NoTransitionPage<void>(child: AdminSettingsPage()),
          ),
        ],
      ),
    ],
  );
  void remember() {
    final Uri uri = router.routerDelegate.currentConfiguration.uri;
    if (uri.path.length < 2 || uri.path == AdminRoutes.signIn) return;
    // After the frame: a provider cannot change while the page is built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (ref.mounted) ref.read(adminHistoryProvider.notifier).visited('$uri');
    });
  }

  router.routerDelegate.addListener(remember);
  ref.onDispose(() {
    router.routerDelegate.removeListener(remember);
    router.dispose();
  });
  return router;
});

/// Shared parts (loader, buttons) use the texts of the phone app, so both
/// sets of texts are loaded.
const List<LocalizationsDelegate<dynamic>> _delegates =
    <LocalizationsDelegate<dynamic>>[
      AdminLocalizations.delegate,
      ...AppLocalizations.localizationsDelegates,
    ];

/// Fields with a line around them (easier to find on a wide page), text
/// buttons that are easy to read, and messages above the bottom edge (the
/// auth emulator shows its own line there).
///
/// A PC page has more small text on buttons than the phone: the green is
/// darker in light mode and lighter in dark mode (contrast above 4.5).
ThemeData _adminTheme(ThemeData theme) => theme.copyWith(
  colorScheme: theme.brightness == Brightness.light
      ? theme.colorScheme.copyWith(primary: const Color(0xFF0E7A65))
      : theme.colorScheme.copyWith(
          primary: const Color(0xFF5FD3BA),
          onPrimary: const Color(0xFF00382E),
        ),
  inputDecorationTheme: InputDecorationTheme(
    border: const OutlineInputBorder(),
    // Small text: the button green is too light on a dialog.
    floatingLabelStyle: WidgetStateTextStyle.resolveWith(
      (Set<WidgetState> states) => TextStyle(
        color: states.contains(WidgetState.error)
            ? theme.colorScheme.error
            : states.contains(WidgetState.focused)
            ? theme.colorScheme.onPrimaryContainer
            : theme.colorScheme.onSurfaceVariant,
      ),
    ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: theme.colorScheme.onPrimaryContainer,
    ),
  ),
  snackBarTheme: const SnackBarThemeData(
    behavior: SnackBarBehavior.floating,
    insetPadding: EdgeInsets.fromLTRB(24, 0, 24, 32),
  ),
);

class AdminApp extends ConsumerWidget {
  const AdminApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
    onGenerateTitle: (BuildContext c) => AdminLocalizations.of(c).appTitle,
    debugShowCheckedModeBanner: false,
    theme: _adminTheme(AppTheme.light()),
    darkTheme: _adminTheme(AppTheme.dark()),
    themeMode: ref.watch(themeModeControllerProvider),
    locale: ref.watch(localeControllerProvider),
    supportedLocales: AdminLocalizations.supportedLocales,
    localizationsDelegates: _delegates,
    routerConfig: ref.watch(adminRouterProvider),
  );
}

/// Shown instead of the dashboard when it cannot start.
class AdminStartError extends StatelessWidget {
  const AdminStartError({this.notInRelease = false, super.key});

  final bool notInRelease;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: _adminTheme(AppTheme.light()),
    darkTheme: _adminTheme(AppTheme.dark()),
    supportedLocales: AdminLocalizations.supportedLocales,
    localizationsDelegates: _delegates,
    home: Scaffold(
      body: Builder(
        builder: (BuildContext context) => AdminMessage(
          icon: Icons.cloud_off,
          text: notInRelease
              ? AdminLocalizations.of(context).notInRelease
              : AdminLocalizations.of(context).startFailed,
        ),
      ),
    ),
  );
}
