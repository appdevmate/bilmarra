import 'package:bilmarra/features/authentication/data/auth_repository.dart';
import 'package:bilmarra/features/favorites/domain/favorites.dart';
import 'package:bilmarra/features/favorites/presentation/favorites_screen.dart';
import 'package:bilmarra/features/home/presentation/home_screen.dart';
import 'package:bilmarra/features/profile/domain/qatar_area.dart';
import 'package:bilmarra/features/profile/domain/user_profile.dart';
import 'package:bilmarra/features/trips/data/sample_data.dart';
import 'package:bilmarra/features/trips/data/sample_trip_repository.dart';
import 'package:bilmarra/features/trips/data/trip_draft_store.dart';
import 'package:bilmarra/features/trips/domain/trip.dart';
import 'package:bilmarra/features/trips/domain/trip_draft.dart';
import 'package:bilmarra/features/trips/domain/trip_enums.dart';
import 'package:bilmarra/features/trips/presentation/details/trip_details_screen.dart';
import 'package:bilmarra/features/trips/presentation/post_trip_screen.dart';
import 'package:bilmarra/features/trips/presentation/wizard/trip_wizard_screen.dart';
import 'package:bilmarra/shared/widgets/state_views.dart';

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/test_app.dart';
import '../helpers/trip_builders.dart';

/// Phase 4 screens: My trips, owner actions, edit, draft, phone gate,
/// account-gone sign-out, sample banners.
void main() {
  SampleTripRepository repoWithMine() => SampleTripRepository(
    clock: () => kTestNow,
    trips: <Trip>[
      buildTrip(
        now: kTestNow,
        id: 'mine_open',
        travelerId: kTestUser.uid,
        place: SamplePlaces.villaggio,
        departsInHours: 3,
      ),
      buildTrip(
        now: kTestNow,
        id: 'mine_active',
        travelerId: kTestUser.uid,
        place: SamplePlaces.lulu,
        status: TripStatus.active,
        departsInHours: -1,
      ),
      buildTrip(
        now: kTestNow,
        id: 'mine_cancelled',
        travelerId: kTestUser.uid,
        place: SamplePlaces.starbucks,
        status: TripStatus.cancelled,
        departsInHours: -30,
      ),
      buildTrip(now: kTestNow, id: 'someone_else'),
    ],
  );

  Future<void> openPostTab(
    WidgetTester tester, {
    String localeCode = 'en',
    SampleTripRepository? repo,
    double textScale = 1,
  }) async {
    await pumpBilmarraApp(
      tester,
      localeCode: localeCode,
      signedIn: true,
      withPhone: true,
      repository: repo ?? repoWithMine(),
    );
    if (textScale != 1) {
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    }
    await passSplash(tester);
    await tester.tap(find.byIcon(Icons.add_circle_outline));
    await tester.pumpAndSettle();
    expect(find.byType(PostTripScreen), findsOneWidget);
  }

  testWidgets('My trips lists open trips first, then past ones', (
    WidgetTester tester,
  ) async {
    await openPostTab(tester);
    expect(find.text('My trips'), findsOneWidget);
    expect(find.text('Open trips: 2 of 5'), findsOneWidget);
    expect(find.text('Open trips'), findsOneWidget);
    expect(find.text('Past trips'), findsOneWidget);
    expect(find.text('Published'), findsOneWidget);
    expect(find.text('On the way'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Cancelled'), 200);
    expect(find.text('Cancelled'), findsOneWidget);
    // Someone else's trip is not listed.
    expect(find.text('Test Traveler'), findsNothing);
  });

  testWidgets('My trips empty state', (WidgetTester tester) async {
    await openPostTab(
      tester,
      repo: SampleTripRepository(clock: () => kTestNow, trips: <Trip>[]),
    );
    expect(find.text('You have not posted a trip yet.'), findsOneWidget);
  });

  testWidgets('cancel a trip asks first, then shows it as cancelled', (
    WidgetTester tester,
  ) async {
    await openPostTab(tester);
    await tester.tap(find.text('Villaggio Mall'));
    await tester.pumpAndSettle();
    expect(find.byType(TripDetailsScreen), findsOneWidget);
    expect(find.text('Edit trip'), findsOneWidget);
    expect(find.text('Mark as done'), findsNothing); // not started yet

    await tester.tap(find.text('Cancel trip'));
    await tester.pumpAndSettle();
    expect(find.text('Cancel this trip?'), findsOneWidget);
    await tester.tap(find.text('Keep trip'));
    await tester.pumpAndSettle();
    expect(find.text('Edit trip'), findsOneWidget);

    await tester.tap(find.text('Cancel trip'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Cancel trip'));
    await tester.pumpAndSettle();
    expect(find.text('Trip cancelled.'), findsOneWidget);
    expect(find.text('Edit trip'), findsNothing);
    expect(find.widgetWithText(FilledButton, 'Cancelled'), findsOneWidget);
  });

  testWidgets('an active trip can be marked as done', (
    WidgetTester tester,
  ) async {
    await openPostTab(tester);
    await tester.tap(find.text('Lulu Hypermarket'));
    await tester.pumpAndSettle();
    expect(find.text('Edit trip'), findsNothing);
    await tester.tap(find.text('Mark as done'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Mark as done'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Trip marked as done.'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Done'), findsOneWidget);
  });

  testWidgets('edit opens the filled wizard on review and saves changes', (
    WidgetTester tester,
  ) async {
    await openPostTab(tester);
    await tester.tap(find.text('Villaggio Mall'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit trip'));
    await tester.pumpAndSettle();
    expect(find.byType(TripWizardScreen), findsOneWidget);
    expect(find.text('Edit trip'), findsOneWidget); // title
    expect(find.text('Step 10 of 10'), findsOneWidget);
    expect(find.text('Save changes'), findsOneWidget);

    // Tap the fee row to change it.
    await tester.tap(find.text('Minimum fee'));
    await tester.pumpAndSettle();
    expect(find.text('Step 8 of 10'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '35');
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(find.text('Trip updated.'), findsOneWidget);
    expect(find.byType(TripDetailsScreen), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('35'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('35'), findsWidgets);
  });

  testWidgets('someone else\'s trip cannot be edited (deep link)', (
    WidgetTester tester,
  ) async {
    await openPostTab(tester);
    final BuildContext context = tester.element(find.byType(PostTripScreen));
    GoRouterHelper(context).go('/trips/someone_else/edit');
    await tester.pumpAndSettle();
    expect(find.text('This trip is not available.'), findsOneWidget);
    await tester.tap(find.text('Back to the trip'));
    await tester.pumpAndSettle();
    expect(find.byType(TripDetailsScreen), findsOneWidget);
    expect(find.text('Edit trip'), findsNothing);
  });

  for (final String id in <String>['mine_cancelled', 'mine_active']) {
    testWidgets('own trip "$id" cannot be edited (deep link)', (
      WidgetTester tester,
    ) async {
      await openPostTab(tester);
      final BuildContext context = tester.element(find.byType(PostTripScreen));
      GoRouterHelper(context).go('/trips/$id/edit');
      await tester.pumpAndSettle();
      expect(find.text('This trip can no longer be edited.'), findsOneWidget);
    });
  }

  testWidgets('without a phone number the wizard asks for one first', (
    WidgetTester tester,
  ) async {
    await pumpBilmarraApp(tester, signedIn: true);
    await passSplash(tester);
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.text('Add your phone number first'), findsOneWidget);
    expect(find.text('Add phone number'), findsOneWidget);
    expect(find.text('Step 1 of 10'), findsNothing);
  });

  testWidgets('save for later keeps the draft; the wizard offers it again', (
    WidgetTester tester,
  ) async {
    await pumpBilmarraApp(tester, signedIn: true, withPhone: true);
    await passSplash(tester);
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Villaggio Mall'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save for later'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.text('Continue your trip?'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Step 1 of 10'), findsOneWidget);
    final Finder selected = find.byWidgetPredicate(
      (Widget w) => w is ListTile && w.selected,
    );
    expect(
      find.descendant(of: selected, matching: find.text('Villaggio Mall')),
      findsOneWidget,
    );
  });

  testWidgets('start again throws the saved draft away', (
    WidgetTester tester,
  ) async {
    await pumpBilmarraApp(
      tester,
      signedIn: true,
      withPhone: true,
      prefs: <String, Object>{
        TripDraftStore.keyFor(kTestUser.uid): jsonEncode(
          draftToJson(const TripDraft(destination: SamplePlaces.lulu)),
        ),
      },
    );
    await passSplash(tester);
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start again'));
    await tester.pumpAndSettle();
    final Finder selected = find.byWidgetPredicate(
      (Widget w) => w is ListTile && w.selected,
    );
    expect(selected, findsNothing);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.text('Continue your trip?'), findsNothing);
  });

  testWidgets('a deleted account is signed out with a message', (
    WidgetTester tester,
  ) async {
    final ({FakeAuthRepository auth, FakeProfileRepository profiles}) fakes =
        signedInFakes();
    fakes.auth.accountCheck = AccountCheck.gone;
    await pumpBilmarraApp(tester, auth: fakes.auth, profiles: fakes.profiles);
    await passSplash(tester);
    expect(fakes.auth.calls, contains('checkAccount'));
    expect(fakes.auth.currentUser, isNull);
    expect(
      find.text(
        'You were signed out because your account is no longer available.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a network problem does not sign the user out', (
    WidgetTester tester,
  ) async {
    final ({FakeAuthRepository auth, FakeProfileRepository profiles}) fakes =
        signedInFakes();
    fakes.auth.accountCheck = AccountCheck.unknown;
    await pumpBilmarraApp(tester, auth: fakes.auth, profiles: fakes.profiles);
    await passSplash(tester);
    expect(fakes.auth.currentUser, isNotNull);
  });

  testWidgets('Favorites shows the Sample data banner for sample travelers', (
    WidgetTester tester,
  ) async {
    final ({FakeAuthRepository auth, FakeProfileRepository profiles}) fakes =
        signedInFakes();
    fakes.profiles.putPublicProfile(
      const PublicProfile(
        uid: 'sample_t1',
        displayName: 'Sample Traveler',
        city: QatarArea.doha,
        isSample: true,
      ),
    );
    final FakeFavoritesRepository favorites = FakeFavoritesRepository(
      initial: const Favorites(travelerIds: <String>{'sample_t1'}),
    );
    await pumpBilmarraApp(
      tester,
      auth: fakes.auth,
      profiles: fakes.profiles,
      favorites: favorites,
    );
    await passSplash(tester);
    final BuildContext context = tester.element(find.byType(HomeScreen));
    GoRouterHelper(context).go('/profile/favorites');
    await tester.pumpAndSettle();
    expect(find.byType(FavoritesScreen), findsOneWidget);
    expect(find.text('Sample Traveler'), findsOneWidget);
    expect(find.byType(SampleDataBanner), findsOneWidget);
  });

  testWidgets('My trips and owner actions work in Arabic with large text', (
    WidgetTester tester,
  ) async {
    await openPostTab(tester, localeCode: 'ar', textScale: 2);
    expect(find.text('رحلاتي'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(PostTripScreen))),
      TextDirection.rtl,
    );
    // The status chip sits under the name: once it shows, the whole card
    // is above the bottom bar.
    await tester.scrollUntilVisible(find.text('منشورة'), 200);
    await tester.ensureVisible(find.text('فيلاجيو مول'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('فيلاجيو مول'));
    await tester.pumpAndSettle();
    expect(find.text('تعديل الرحلة'), findsOneWidget);
    expect(find.text('إلغاء الرحلة'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
