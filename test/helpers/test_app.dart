import 'package:bilmarra/app.dart';
import 'package:bilmarra/core/config/clock_provider.dart';
import 'package:bilmarra/core/preferences/preferences_provider.dart';
import 'package:bilmarra/features/onboarding/presentation/splash_screen.dart';
import 'package:bilmarra/features/trips/data/trip_repository.dart';
import 'package:bilmarra/features/trips/application/trips_providers.dart';
import 'package:bilmarra/shared/utils/formatters.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Fixed "now" for stable tests: Monday 14 Dec 2026, 10:00.
final DateTime kTestNow = DateTime(2026, 12, 14, 10);

/// Starts the full app with fake device storage and a fixed clock.
///
/// [localeCode] null means a first-time user who has not picked a language.
Future<void> pumpBilmarraApp(
  WidgetTester tester, {
  String? localeCode = 'en',
  bool onboardingSeen = true,
  String? themeMode,
  TripRepository? repository,
}) async {
  Formatters.init();
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues(<String, Object>{
    PrefKeys.localeCode: ?localeCode,
    PrefKeys.onboardingSeen: onboardingSeen,
    PrefKeys.themeMode: ?themeMode,
  });
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        clockProvider.overrideWithValue(() => kTestNow),
        if (repository != null)
          tripRepositoryProvider.overrideWithValue(repository),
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
