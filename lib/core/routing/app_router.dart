import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/chat/presentation/blocked_people_screen.dart';
import '../../features/chat/presentation/chat_screen.dart';
import '../../features/authentication/application/auth_providers.dart';
import '../../features/authentication/domain/phone_verification.dart';
import '../../features/authentication/presentation/email_auth_screen.dart';
import '../../features/authentication/presentation/forgot_password_screen.dart';
import '../../features/authentication/presentation/phone_auth_screen.dart';
import '../../features/authentication/presentation/sign_in_screen.dart';
import '../../features/authentication/presentation/verify_email_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/invites/presentation/invite_screen.dart';
import '../../features/notifications/presentation/notification_settings_screen.dart';
import '../../features/notifications/presentation/notifications_screen.dart';
import '../../features/reviews/presentation/review_screen.dart';
import '../../features/onboarding/application/onboarding_controller.dart';
import '../../features/onboarding/presentation/language_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/onboarding/presentation/splash_screen.dart';
import '../../features/orders/presentation/handover_screen.dart';
import '../../features/orders/presentation/meeting_point_screen.dart';
import '../../features/orders/presentation/order_problem_screen.dart';
import '../../features/profile/application/profile_providers.dart';
import '../../features/requests/presentation/request_details_screen.dart';
import '../../features/requests/presentation/request_form_screen.dart';
import '../../features/requests/presentation/requests_screen.dart';
import '../../features/profile/domain/policy.dart';
import '../../features/profile/presentation/account_forms.dart';
import '../../features/profile/presentation/account_screen.dart';
import '../../features/profile/presentation/complete_profile_screen.dart';
import '../../features/profile/presentation/edit_profile_screen.dart';
import '../../features/profile/presentation/policy_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/profile/presentation/saved_addresses_screen.dart';
import '../../features/profile/presentation/your_data_screen.dart';
import '../../features/favorites/presentation/favorites_screen.dart';
import '../../features/support/domain/support_request.dart';
import '../../features/support/presentation/help_screen.dart';
import '../../features/support/presentation/new_question_screen.dart';
import '../../features/support/presentation/question_screen.dart';
import '../../features/travelers/presentation/traveler_profile_screen.dart';
import '../../features/trips/domain/trip_query.dart';
import '../../features/trips/presentation/details/trip_details_screen.dart';
import '../../features/trips/presentation/post_trip_screen.dart';
import '../../features/trips/presentation/search/search_screen.dart';
import '../../features/trips/presentation/trips_screen.dart';
import '../../features/trips/presentation/wizard/trip_wizard_screen.dart';
import '../localization/locale_controller.dart';
import 'app_routes.dart';
import 'auth_redirect.dart';
import 'main_shell.dart';

/// App navigation. Redirects send first-time users through language choice
/// and onboarding, then apply the sign-in guard (see auth_redirect.dart).
final routerProvider = Provider<GoRouter>((ref) {
  final GlobalKey<NavigatorState> rootKey = GlobalKey<NavigatorState>(
    debugLabel: 'root',
  );
  final ValueNotifier<int> refresh = ValueNotifier<int>(0);
  ref.listen(localeControllerProvider, (_, _) => refresh.value++);
  ref.listen(onboardingControllerProvider, (_, _) => refresh.value++);
  ref.listen(sessionStatusProvider, (_, _) => refresh.value++);
  ref.listen(
    authStateProvider.select((a) => a.value?.needsEmailVerification),
    (_, _) => refresh.value++,
  );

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
      return authRedirect(
        ref.read(sessionStatusProvider),
        state.uri,
        needsEmailVerification:
            ref.read(authStateProvider).value?.needsEmailVerification ?? false,
      );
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
        path: AppRoutes.signIn,
        builder: (_, GoRouterState state) =>
            SignInScreen(from: state.uri.queryParameters['from']),
      ),
      GoRoute(
        path: AppRoutes.signInEmail,
        builder: (_, GoRouterState state) =>
            EmailAuthScreen(from: state.uri.queryParameters['from']),
      ),
      GoRoute(
        path: AppRoutes.signInPhone,
        builder: (_, _) => const PhoneAuthScreen(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (_, _) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.verifyEmail,
        builder: (_, GoRouterState state) =>
            VerifyEmailScreen(from: state.uri.queryParameters['from']),
      ),
      GoRoute(
        path: AppRoutes.completeProfile,
        builder: (_, _) => const CompleteProfileScreen(),
      ),
      GoRoute(
        path: '${AppRoutes.policyBase}/:type',
        builder: (_, GoRouterState state) => PolicyScreen(
          type:
              PolicyType.values.asNameMap()[state.pathParameters['type']] ??
              PolicyType.terms,
        ),
      ),
      GoRoute(
        path: AppRoutes.search,
        parentNavigatorKey: rootKey,
        builder: (_, GoRouterState state) =>
            SearchScreen(initialText: state.uri.queryParameters['q'] ?? ''),
      ),
      GoRoute(
        path: '${AppRoutes.travelersBase}/:uid',
        parentNavigatorKey: rootKey,
        builder: (_, GoRouterState state) => TravelerProfileScreen(
          uid: state.pathParameters['uid']!,
          asCustomer: state.uri.queryParameters['as'] == 'customer',
        ),
      ),
      GoRoute(
        path: AppRoutes.notifications,
        parentNavigatorKey: rootKey,
        builder: (_, _) => const NotificationsScreen(),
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
                    query: TripQuery.fromParameters(q),
                    mapView: q['view'] == 'map',
                  );
                },
                routes: <RouteBase>[
                  GoRoute(
                    path: ':tripId',
                    parentNavigatorKey: rootKey,
                    builder: (_, GoRouterState state) => TripDetailsScreen(
                      tripId: state.pathParameters['tripId']!,
                    ),
                    routes: <RouteBase>[
                      // Edit one of your own trips (Phase 4). Signed-in
                      // users only (AppRoutes.isProtected); the screen
                      // checks the owner and sends anyone else back.
                      GoRoute(
                        path: 'edit',
                        parentNavigatorKey: rootKey,
                        pageBuilder: (_, GoRouterState state) =>
                            MaterialPage<void>(
                              fullscreenDialog: true,
                              child: TripWizardScreen(
                                editTripId: state.pathParameters['tripId'],
                              ),
                            ),
                      ),
                      // Ask the traveler to bring an item (Phase 5).
                      // Signed-in users only (AppRoutes.isProtected).
                      GoRoute(
                        path: 'request',
                        parentNavigatorKey: rootKey,
                        pageBuilder: (_, GoRouterState state) =>
                            MaterialPage<void>(
                              fullscreenDialog: true,
                              child: RequestFormScreen(
                                tripId: state.pathParameters['tripId']!,
                              ),
                            ),
                      ),
                    ],
                  ),
                ],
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
                builder: (_, _) => const RequestsScreen(),
                routes: <RouteBase>[
                  // One request (Phase 5); only its two parties can read it.
                  GoRoute(
                    path: 'requests/:requestId',
                    parentNavigatorKey: rootKey,
                    builder: (_, GoRouterState state) => RequestDetailsScreen(
                      requestId: state.pathParameters['requestId']!,
                    ),
                    routes: <RouteBase>[
                      // Chat of the request (Phase 6); the two parties only.
                      GoRoute(
                        path: 'chat',
                        parentNavigatorKey: rootKey,
                        builder: (_, GoRouterState state) => ChatScreen(
                          requestId: state.pathParameters['requestId']!,
                        ),
                      ),
                      // Steps of the order (Phase 7); the two parties only.
                      GoRoute(
                        path: 'handover',
                        parentNavigatorKey: rootKey,
                        builder: (_, GoRouterState state) => HandoverScreen(
                          orderId: state.pathParameters['requestId']!,
                        ),
                      ),
                      GoRoute(
                        path: 'meeting',
                        parentNavigatorKey: rootKey,
                        builder: (_, GoRouterState state) => MeetingPointScreen(
                          orderId: state.pathParameters['requestId']!,
                        ),
                      ),
                      // Review of a completed order (Phase 8).
                      GoRoute(
                        path: 'review',
                        parentNavigatorKey: rootKey,
                        builder: (_, GoRouterState state) => ReviewScreen(
                          orderId: state.pathParameters['requestId']!,
                        ),
                      ),
                      GoRoute(
                        path: 'problem',
                        parentNavigatorKey: rootKey,
                        builder: (_, GoRouterState state) => OrderProblemScreen(
                          orderId: state.pathParameters['requestId']!,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.profile,
                builder: (_, _) => const ProfileScreen(),
                routes: <RouteBase>[
                  GoRoute(
                    path: 'edit',
                    parentNavigatorKey: rootKey,
                    builder: (_, _) => const EditProfileScreen(),
                  ),
                  GoRoute(
                    path: 'favorites',
                    parentNavigatorKey: rootKey,
                    builder: (_, _) => const FavoritesScreen(),
                  ),
                  GoRoute(
                    path: 'notifications',
                    parentNavigatorKey: rootKey,
                    builder: (_, _) => const NotificationSettingsScreen(),
                  ),
                  GoRoute(
                    path: 'invite',
                    parentNavigatorKey: rootKey,
                    builder: (_, _) => const InviteScreen(),
                  ),
                  GoRoute(
                    path: 'help',
                    parentNavigatorKey: rootKey,
                    builder: (_, _) => const HelpScreen(),
                    routes: <RouteBase>[
                      GoRoute(
                        path: 'new',
                        parentNavigatorKey: rootKey,
                        builder: (_, GoRouterState state) => NewQuestionScreen(
                          orderId: state.uri.queryParameters['order'],
                          topic: SupportTopic.values
                              .asNameMap()[state.uri.queryParameters['topic']],
                        ),
                      ),
                      GoRoute(
                        path: 'requests/:id',
                        parentNavigatorKey: rootKey,
                        builder: (_, GoRouterState state) =>
                            QuestionScreen(id: state.pathParameters['id']!),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'blocked',
                    parentNavigatorKey: rootKey,
                    builder: (_, _) => const BlockedPeopleScreen(),
                  ),
                  GoRoute(
                    path: 'addresses',
                    parentNavigatorKey: rootKey,
                    builder: (_, _) => const SavedAddressesScreen(),
                  ),
                  GoRoute(
                    path: 'data',
                    parentNavigatorKey: rootKey,
                    builder: (_, _) => const YourDataScreen(),
                  ),
                  GoRoute(
                    path: 'account',
                    parentNavigatorKey: rootKey,
                    builder: (_, _) => const AccountScreen(),
                    routes: <RouteBase>[
                      GoRoute(
                        path: 'phone',
                        parentNavigatorKey: rootKey,
                        builder: (_, _) =>
                            const PhoneAuthScreen(flow: PhoneFlow.link),
                      ),
                      GoRoute(
                        path: 'email',
                        parentNavigatorKey: rootKey,
                        builder: (_, _) => const AddEmailScreen(),
                      ),
                      GoRoute(
                        path: 'password',
                        parentNavigatorKey: rootKey,
                        builder: (_, _) => const ChangePasswordScreen(),
                      ),
                    ],
                  ),
                ],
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
