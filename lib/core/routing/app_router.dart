import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/home/presentation/home_screen.dart';
import '../../features/onboarding/application/onboarding_controller.dart';
import '../../features/onboarding/presentation/language_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/onboarding/presentation/splash_screen.dart';
import '../../features/orders/presentation/orders_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/trips/domain/trip_enums.dart';
import '../../features/trips/presentation/post_trip_screen.dart';
import '../../features/trips/presentation/trips_screen.dart';
import '../../features/trips/presentation/wizard/trip_wizard_screen.dart';
import '../localization/locale_controller.dart';
import 'app_routes.dart';
import 'main_shell.dart';

/// App navigation. Redirects send first-time users through language choice
/// and onboarding. Auth guards are added in Phase 2.
final routerProvider = Provider<GoRouter>((ref) {
  final GlobalKey<NavigatorState> rootKey = GlobalKey<NavigatorState>(
    debugLabel: 'root',
  );
  final ValueNotifier<int> refresh = ValueNotifier<int>(0);
  ref.listen(localeControllerProvider, (_, _) => refresh.value++);
  ref.listen(onboardingControllerProvider, (_, _) => refresh.value++);

  final GoRouter router = GoRouter(
    navigatorKey: rootKey,
    initialLocation: AppRoutes.splash,
    refreshListenable: refresh,
    redirect: (BuildContext context, GoRouterState state) {
      final String path = state.uri.path;
      if (path == AppRoutes.splash) return null;
      final bool hasLanguage = ref.read(localeControllerProvider) != null;
      final bool seenOnboarding = ref.read(onboardingControllerProvider);
      if (!hasLanguage) {
        return path == AppRoutes.language ? null : AppRoutes.language;
      }
      if (!seenOnboarding) {
        return path == AppRoutes.onboarding ? null : AppRoutes.onboarding;
      }
      if (path == AppRoutes.language || path == AppRoutes.onboarding) {
        return AppRoutes.home;
      }
      return null;
    },
    routes: <RouteBase>[
      GoRoute(path: AppRoutes.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(
        path: AppRoutes.language,
        builder: (_, _) => const LanguageScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (_, _) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.tripWizard,
        parentNavigatorKey: rootKey,
        pageBuilder: (_, _) => const MaterialPage<void>(
          fullscreenDialog: true,
          child: TripWizardScreen(),
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, StatefulNavigationShell shell) =>
            MainShell(navigationShell: shell),
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.home,
                builder: (_, _) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.trips,
                builder: (_, GoRouterState state) {
                  final Map<String, String> q = state.uri.queryParameters;
                  return TripsScreen(
                    query: q['q'] ?? '',
                    category: TripCategory.values.asNameMap()[q['category']],
                  );
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.postTrip,
                builder: (_, _) => const PostTripScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.orders,
                builder: (_, _) => const OrdersScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.profile,
                builder: (_, _) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});
