import 'package:bilmarra/features/authentication/domain/auth_user.dart';
import 'package:bilmarra/features/profile/presentation/account_screen.dart';
import 'package:bilmarra/features/profile/presentation/complete_profile_screen.dart';
import 'package:bilmarra/features/profile/presentation/your_data_screen.dart';
import 'package:bilmarra/features/support/presentation/help_screen.dart';
import 'package:bilmarra/features/support/presentation/new_question_screen.dart';
import 'package:bilmarra/features/trips/domain/trip.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/sample_trip_repository.dart';
import '../helpers/test_app.dart';
import '../helpers/trip_builders.dart';

/// Phase 10 in the phone app: exact times only with a confirmed phone (D4),
/// and a person who cannot come back can still ask why (D3).
void main() {
  Future<void> openTrip(
    WidgetTester tester, {
    AuthUser? user,
    String localeCode = 'en',
    bool rounded = false,
    double textScale = 1,
  }) async {
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final fakes = signedInFakes();
    final Trip trip = buildTrip(
      now: kTestNow,
      departsIn: const Duration(hours: 7, minutes: 40),
      timesRounded: rounded,
    );
    await pumpBilmarraApp(
      tester,
      auth: user == null ? null : FakeAuthRepository(signedIn: user),
      profiles: fakes.profiles,
      repository: SampleTripRepository(
        clock: () => kTestNow,
        trips: <Trip>[trip],
      ),
      localeCode: localeCode,
    );
    await passSplash(tester);
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go('/trips/trip');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  group('trip times (D4)', () {
    testWidgets('confirmed phone: exact, without a note', (
      WidgetTester tester,
    ) async {
      await openTrip(tester, user: kTestUserWithPhone);
      expect(find.textContaining('5:40'), findsOneWidget);
      expect(find.textContaining('rounded'), findsNothing);
    });

    testWidgets('signed in without a phone: rounded, and how to change it', (
      WidgetTester tester,
    ) async {
      await openTrip(tester, user: kTestUser);
      expect(find.textContaining('5:40'), findsNothing);
      expect(
        find.textContaining('Confirm your phone number to see the exact times'),
        findsOneWidget,
      );
    });

    testWidgets('guest: rounded, sign in to see them', (
      WidgetTester tester,
    ) async {
      await openTrip(tester);
      expect(find.textContaining('5:40'), findsNothing);
      expect(find.textContaining('Sign in to see'), findsOneWidget);
    });

    testWidgets('a rounded copy never looks exact', (
      WidgetTester tester,
    ) async {
      await openTrip(tester, user: kTestUserWithPhone, rounded: true);
      expect(find.textContaining('5:40'), findsNothing);
      expect(find.textContaining('rounded to the hour'), findsOneWidget);
    });

    testWidgets('Arabic at 200 % text', (WidgetTester tester) async {
      await openTrip(tester, user: kTestUser, localeCode: 'ar', textScale: 2);
      await tester.scrollUntilVisible(
        find.textContaining('أكّد رقم جوالك'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('someone who cannot come back (D3)', () {
    testWidgets('help opens from the profile form, and Back returns', (
      WidgetTester tester,
    ) async {
      await pumpBilmarraApp(
        tester,
        auth: FakeAuthRepository(signedIn: kTestUser),
        profiles: FakeProfileRepository()..currentUid = kTestUser.uid,
      );
      await passSplash(tester);
      expect(find.byType(CompleteProfileScreen), findsOneWidget);
      final Finder write = find.text('Problem with your account? Write to us');
      await tester.ensureVisible(write);
      await tester.pumpAndSettle();
      await tester.tap(write);
      await tester.pumpAndSettle();
      // The help page: old questions with their answers, and a new one.
      expect(find.byType(HelpScreen), findsOneWidget);
      final Finder ask = find.text('New question');
      await tester.scrollUntilVisible(
        ask,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tester.tap(ask);
      await tester.pumpAndSettle();
      expect(find.byType(NewQuestionScreen), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(CompleteProfileScreen), findsOneWidget);
    });
  });

  group('Your data (D1, D2)', () {
    for (final (String locale, double scale, String keeps)
        in <(String, double, String)>[
          ('en', 1, 'Deleted 6 months after the order or request ends.'),
          ('ar', 2, 'تنحذف بعد 6 شهور من نهاية الطلب.'),
        ]) {
      testWidgets('opens from the profile: $locale, text x$scale', (
        WidgetTester tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final fakes = signedInFakes();
        await pumpBilmarraApp(
          tester,
          auth: fakes.auth,
          profiles: fakes.profiles,
          localeCode: locale,
        );
        await passSplash(tester);
        GoRouter.of(tester.element(find.byType(Scaffold).first)).go('/profile');
        await tester.pumpAndSettle();
        final Finder row = find.byIcon(Icons.folder_shared_outlined);
        await tester.scrollUntilVisible(
          row,
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.pumpAndSettle();
        await tester.tap(row);
        await tester.pumpAndSettle();
        expect(find.byType(YourDataScreen), findsOneWidget);
        final Finder list = find.descendant(
          of: find.byType(YourDataScreen),
          matching: find.byType(Scrollable),
        );
        await tester.scrollUntilVisible(
          find.textContaining(keeps),
          200,
          scrollable: list.first,
        );
        final Finder delete = find.descendant(
          of: find.byType(YourDataScreen),
          matching: find.byIcon(Icons.delete_outline),
        );
        await tester.scrollUntilVisible(delete, 200, scrollable: list.first);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(delete);
        await tester.pumpAndSettle();
        expect(find.byType(AccountScreen), findsOneWidget);
      });
    }
  });
}
