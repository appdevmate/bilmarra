import 'package:bilmarra/app.dart';
import 'package:bilmarra/core/config/clock_provider.dart';
import 'package:bilmarra/core/preferences/preferences_provider.dart';
import 'package:bilmarra/features/authentication/application/auth_providers.dart';
import 'package:bilmarra/features/authentication/domain/auth_user.dart';
import 'package:bilmarra/features/profile/domain/qatar_area.dart';
import 'package:bilmarra/features/profile/domain/user_profile.dart';
import 'package:bilmarra/features/profile/application/profile_providers.dart';
import 'package:bilmarra/features/onboarding/presentation/splash_screen.dart';
import 'package:bilmarra/features/favorites/application/favorites_providers.dart';
import 'package:bilmarra/features/trips/data/sample_trip_repository.dart';
import 'package:bilmarra/features/trips/data/trip_repository.dart';
import 'package:bilmarra/features/trips/application/trips_providers.dart';
import 'package:bilmarra/shared/utils/formatters.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

/// Fake services with [kTestUser] signed in and a completed profile.
({FakeAuthRepository auth, FakeProfileRepository profiles}) signedInFakes({
  int level = 0,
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
  return (auth: FakeAuthRepository(signedIn: kTestUser), profiles: profiles);
}

/// Fixed "now" for stable tests: Monday 14 Dec 2026, 10:00.
final DateTime kTestNow = DateTime(2026, 12, 14, 10);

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
  FakeAuthRepository? auth,
  FakeProfileRepository? profiles,
  FakeSavedLocationRepository? savedLocations,
  FakeFavoritesRepository? favorites,
  FakeReportRepository? reports,
  Map<String, Object> prefs = const <String, Object>{},
  Size size = const Size(1170, 2532),
  bool signedIn = false,
}) async {
  if (signedIn && auth == null) {
    final ({FakeAuthRepository auth, FakeProfileRepository profiles}) fakes =
        signedInFakes();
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
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sharedPrefs),
        clockProvider.overrideWithValue(() => kTestNow),
        tripRepositoryProvider.overrideWithValue(
          repository ?? SampleTripRepository(clock: () => kTestNow),
        ),
        favoritesRepositoryProvider.overrideWithValue(
          favorites ?? FakeFavoritesRepository(),
        ),
        reportRepositoryProvider.overrideWithValue(
          reports ?? FakeReportRepository(),
        ),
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
