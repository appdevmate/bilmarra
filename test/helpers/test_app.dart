import 'package:bilmarra/app.dart';
import 'package:bilmarra/core/config/clock_provider.dart';
import 'package:bilmarra/core/preferences/preferences_provider.dart';
import 'package:bilmarra/core/push/push_client.dart';
import 'package:bilmarra/core/push/push_service.dart';
import 'package:bilmarra/features/invites/application/invites_providers.dart';
import 'package:bilmarra/features/notifications/application/notifications_providers.dart';
import 'package:bilmarra/features/reviews/application/reviews_providers.dart';
import 'package:bilmarra/features/authentication/application/auth_providers.dart';
import 'package:bilmarra/features/authentication/domain/auth_user.dart';
import 'package:bilmarra/features/profile/domain/qatar_area.dart';
import 'package:bilmarra/features/profile/domain/user_profile.dart';
import 'package:bilmarra/features/profile/application/profile_providers.dart';
import 'package:bilmarra/features/onboarding/presentation/splash_screen.dart';
import 'package:bilmarra/features/favorites/application/favorites_providers.dart';
import 'package:bilmarra/features/chat/application/chat_providers.dart';
import 'package:bilmarra/features/requests/application/requests_providers.dart';
import 'package:bilmarra/features/requests/data/requests_repository.dart';

import 'sample_trip_repository.dart';

import 'package:bilmarra/features/trips/data/my_trips_repository.dart';
import 'package:bilmarra/features/trips/data/trip_repository.dart';
import 'package:bilmarra/features/trips/domain/trip.dart';
import 'package:bilmarra/features/support/application/support_providers.dart';
import 'package:bilmarra/features/verification/application/identity_providers.dart';
import 'package:bilmarra/features/orders/application/orders_providers.dart';
import 'package:bilmarra/features/trips/application/trips_providers.dart';
import 'package:bilmarra/shared/utils/formatters.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_chat.dart';
import 'fake_orders.dart';
import 'fake_phase8.dart';
import 'fake_phase9.dart';
import 'fake_requests.dart';
import 'fakes.dart';

/// Signed-in test user with a completed profile (see [pumpBilmarraApp]).
const AuthUser kTestUser = AuthUser(
  uid: 'test-user',
  email: 'sara@example.com',
  emailVerified: true,
  providerIds: <String>{'password'},
);

extension TestUserCopy on AuthUser {
  /// Same identity; used where the fake profile store has no profile yet.
  AuthUser copyNoProfile() => AuthUser(
    uid: uid,
    email: email,
    emailVerified: emailVerified,
    phoneNumber: phoneNumber,
    providerIds: providerIds,
  );
}

/// [kTestUser] with a phone number on the account (needed to post a trip,
/// Phase 2 decision D3).
const AuthUser kTestUserWithPhone = AuthUser(
  uid: 'test-user',
  email: 'sara@example.com',
  emailVerified: true,
  phoneNumber: '+97455512345',
  providerIds: <String>{'password', 'phone'},
);

/// Fake services with [kTestUser] signed in and a completed profile.
({FakeAuthRepository auth, FakeProfileRepository profiles}) signedInFakes({
  int level = 0,
  bool withPhone = false,
}) {
  final FakeProfileRepository profiles = FakeProfileRepository(
    profiles: <String, PublicProfile>{
      kTestUser.uid: PublicProfile(
        uid: kTestUser.uid,
        displayName: 'Sara',
        city: QatarArea.doha,
        verificationLevel: level,
      ),
    },
  )..currentUid = kTestUser.uid;
  return (
    auth: FakeAuthRepository(
      signedIn: withPhone ? kTestUserWithPhone : kTestUser,
    ),
    profiles: profiles,
  );
}

/// Fixed "now" for stable tests: Monday 14 Dec 2026, 10:00.
final DateTime kTestNow = DateTime(2026, 12, 14, 10);

/// Moves the app clock forward in a test (reset it in tearDown).
Duration kTestClockOffset = Duration.zero;

/// Starts the full app with fake device storage, a fixed clock and fake
/// (in-memory) sign-in and profile services. Signed out by default.
///
/// [localeCode] null means a first-time user who has not picked a language.
Future<void> pumpBilmarraApp(
  WidgetTester tester, {
  String? localeCode = 'en',
  bool onboardingSeen = true,
  String? themeMode,
  TripRepository? repository,
  MyTripsRepository? myTrips,
  FakeAuthRepository? auth,
  FakeProfileRepository? profiles,
  FakeSavedLocationRepository? savedLocations,
  FakeFavoritesRepository? favorites,
  FakeReportRepository? reports,
  RequestsRepository? requests,
  FakeChat? chat,
  FakeOrders? orders,
  FakeReviews? reviews,
  FakeNotifications? notifications,
  FakeInvites? invites,
  FakeSupport? support,
  FakeIdentity? identity,
  FakePush? push,
  Future<void> Function()? clearLocalData,
  Map<String, Object> prefs = const <String, Object>{},
  Size size = const Size(1170, 2532),
  bool signedIn = false,
  bool withPhone = false,
}) async {
  if (signedIn && auth == null) {
    final ({FakeAuthRepository auth, FakeProfileRepository profiles}) fakes =
        signedInFakes(withPhone: withPhone);
    auth = fakes.auth;
    profiles ??= fakes.profiles;
  }
  Formatters.init();
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues(<String, Object>{
    PrefKeys.localeCode: ?localeCode,
    PrefKeys.onboardingSeen: onboardingSeen,
    PrefKeys.themeMode: ?themeMode,
    ...prefs,
  });
  final SharedPreferences sharedPrefs = await SharedPreferences.getInstance();
  final TripRepository trips =
      repository ?? SampleTripRepository(clock: () => kTestNow);
  final MyTripsRepository mine =
      myTrips ??
      (trips is SampleTripRepository
          ? SampleMyTripsRepository(trips, clock: () => kTestNow)
          : SampleMyTripsRepository(
              SampleTripRepository(clock: () => kTestNow, trips: <Trip>[]),
              clock: () => kTestNow,
            ));
  final FakeChat fakeChat = chat ?? FakeChat(clock: () => kTestNow);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sharedPrefs),
        clockProvider.overrideWithValue(() => kTestNow.add(kTestClockOffset)),
        tripRepositoryProvider.overrideWithValue(trips),
        myTripsRepositoryProvider.overrideWithValue(mine),
        favoritesRepositoryProvider.overrideWithValue(
          favorites ?? FakeFavoritesRepository(),
        ),
        reportRepositoryProvider.overrideWithValue(
          reports ?? FakeReportRepository(),
        ),
        requestsRepositoryProvider.overrideWithValue(
          requests ?? FakeRequestsRepository(),
        ),
        ordersRepositoryProvider.overrideWithValue(orders ?? FakeOrders()),
        reviewsRepositoryProvider.overrideWithValue(reviews ?? FakeReviews()),
        notificationsRepositoryProvider.overrideWithValue(
          notifications ?? FakeNotifications(),
        ),
        supportRepositoryProvider.overrideWithValue(support ?? FakeSupport()),
        // The test version of the identity check, only when a test asks.
        identityCheckAvailableProvider.overrideWithValue(identity != null),
        identityRepositoryProvider.overrideWithValue(
          identity ?? FakeIdentity(),
        ),
        invitesRepositoryProvider.overrideWithValue(invites ?? FakeInvites()),
        // No push, as in the emulator build, unless a test brings a phone.
        pushClientProvider.overrideWithValue(push ?? const NoPushClient()),
        if (push != null) pushDeviceRepositoryProvider.overrideWithValue(push),
        localDataCleanerProvider.overrideWithValue(
          clearLocalData ?? () async {},
        ),
        chatRepositoryProvider.overrideWithValue(fakeChat),
        chatCommandsProvider.overrideWithValue(fakeChat),
        authRepositoryProvider.overrideWithValue(auth ?? FakeAuthRepository()),
        profileRepositoryProvider.overrideWithValue(
          profiles ?? FakeProfileRepository(),
        ),
        savedLocationRepositoryProvider.overrideWithValue(
          savedLocations ?? FakeSavedLocationRepository(),
        ),
      ],
      child: const BilmarraApp(),
    ),
  );
}

/// Waits past the splash screen and settles.
Future<void> passSplash(WidgetTester tester) async {
  await tester.pump(
    SplashScreen.displayTime + const Duration(milliseconds: 100),
  );
  await tester.pumpAndSettle();
}
