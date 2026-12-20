import 'package:bilmarra/core/preferences/preferences_provider.dart';
import 'package:bilmarra/features/home/presentation/home_screen.dart';
import 'package:bilmarra/features/onboarding/presentation/language_screen.dart';
import 'package:bilmarra/features/onboarding/presentation/onboarding_screen.dart';
import 'package:bilmarra/features/requests/presentation/requests_screen.dart';
import 'package:bilmarra/features/profile/presentation/profile_screen.dart';
import 'package:bilmarra/features/trips/presentation/post_trip_screen.dart';
import 'package:bilmarra/features/trips/presentation/trips_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app.dart';

void main() {
  testWidgets('first run: splash, language, onboarding, then home', (
    WidgetTester tester,
  ) async {
    await pumpBilmarraApp(tester, localeCode: null, onboardingSeen: false);
    // Splash shows the Arabic app name (Arabic is the default).
    expect(find.text('بالمرّة'), findsOneWidget);
    await passSplash(tester);

    expect(find.byType(LanguageScreen), findsOneWidget);
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    // The screen is still Arabic until the choice is saved.
    await tester.tap(find.text('متابعة'));
    await tester.pumpAndSettle();

    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(find.text('Going somewhere?'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Agree and stay safe'), findsOneWidget);
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(PrefKeys.localeCode), 'en');
    expect(prefs.getBool(PrefKeys.onboardingSeen), isTrue);
  });

  testWidgets('onboarding can be skipped', (WidgetTester tester) async {
    await pumpBilmarraApp(tester, onboardingSeen: false);
    await passSplash(tester);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('bottom tabs open each main screen', (WidgetTester tester) async {
    await pumpBilmarraApp(tester, signedIn: true);
    await passSplash(tester);
    expect(find.byType(HomeScreen), findsOneWidget);

    final Map<String, Type> tabs = <String, Type>{
      'Trips': TripsScreen,
      'Post trip': PostTripScreen,
      'Orders': RequestsScreen,
      'Profile': ProfileScreen,
      'Home': HomeScreen,
    };
    for (final MapEntry<String, Type> tab in tabs.entries) {
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(tab.key),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(tab.value), findsOneWidget, reason: tab.key);
    }
  });

  testWidgets('switching language in Profile flips the layout to RTL', (
    WidgetTester tester,
  ) async {
    await pumpBilmarraApp(tester);
    await passSplash(tester);
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(
      Directionality.of(tester.element(find.byType(ProfileScreen))),
      TextDirection.ltr,
    );

    await tester.tap(find.text('العربية'));
    await tester.pumpAndSettle();
    expect(
      Directionality.of(tester.element(find.byType(ProfileScreen))),
      TextDirection.rtl,
    );
    expect(find.text('حسابي'), findsWidgets);
  });

  testWidgets('dark theme can be chosen in Profile', (
    WidgetTester tester,
  ) async {
    await pumpBilmarraApp(tester);
    await passSplash(tester);
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(ProfileScreen))).brightness,
      Brightness.dark,
    );
  });

  testWidgets('a saved dark theme is used at start', (
    WidgetTester tester,
  ) async {
    await pumpBilmarraApp(tester, themeMode: 'dark');
    await passSplash(tester);
    expect(
      Theme.of(tester.element(find.byType(HomeScreen))).brightness,
      Brightness.dark,
    );
  });

  testWidgets('language switch in Profile is saved on the device', (
    WidgetTester tester,
  ) async {
    await pumpBilmarraApp(tester);
    await passSplash(tester);
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('العربية'));
    await tester.pumpAndSettle();
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(PrefKeys.localeCode), 'ar');
  });

  testWidgets('Arabic onboarding is right-to-left', (
    WidgetTester tester,
  ) async {
    await pumpBilmarraApp(tester, localeCode: 'ar', onboardingSeen: false);
    await passSplash(tester);
    expect(find.text('رايح مكان؟'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(OnboardingScreen))),
      TextDirection.rtl,
    );
  });
}
