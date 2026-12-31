import 'package:bilmarra/features/authentication/application/auth_providers.dart';
import 'package:bilmarra/features/favorites/presentation/favorites_screen.dart';

import '../helpers/sample_data.dart';
import '../helpers/sample_trip_repository.dart';

import 'package:bilmarra/features/trips/domain/trip.dart';
import 'package:bilmarra/features/trips/domain/trip_report.dart';
import 'package:bilmarra/features/trips/presentation/details/trip_details_screen.dart';
import 'package:bilmarra/features/trips/application/trip_search_controller.dart';
import 'package:bilmarra/features/trips/domain/trip_query.dart';
import 'package:bilmarra/features/trips/presentation/map/trip_map_view.dart';
import 'package:bilmarra/features/trips/presentation/trips_screen.dart';
import 'package:bilmarra/features/trips/presentation/widgets/trip_card.dart';
import 'package:bilmarra/features/authentication/presentation/sign_in_screen.dart';
import 'package:bilmarra/features/travelers/presentation/traveler_profile_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/test_app.dart';
import '../helpers/trip_builders.dart';

/// Phase 3: search results, filters, paging, map, trip details, traveler
/// profile, favorites and reports. Arabic RTL, guests and large text.
void main() {
  Future<void> openTrips(WidgetTester tester) async {
    await tester.tap(find.text('Trips').last);
    await tester.pumpAndSettle();
  }

  Future<void> go(WidgetTester tester, String location) async {
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(location);
    await tester.pumpAndSettle();
  }

  Future<void> scrollTo(WidgetTester tester, Finder f) async {
    await tester.scrollUntilVisible(
      f,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
  }

  // One trip to Villaggio Mall (al_rayyan, 25.2603, 51.4436).
  SampleTripRepository villaggioOnly() => SampleTripRepository(
    clock: () => kTestNow,
    trips: <Trip>[buildTrip(now: kTestNow, id: 'vil')],
  );

  group('results', () {
    testWidgets('filters by category with a chip, and clears it', (
      WidgetTester tester,
    ) async {
      await pumpBilmarraApp(tester);
      await passSplash(tester);
      await go(tester, '/trips?category=coffee');
      expect(find.byType(TripCard), findsOneWidget);
      expect(find.text('Filters (1)'), findsOneWidget);
      await tester.tap(find.byTooltip('Remove filter').first);
      await tester.pumpAndSettle();
      expect(find.text('Filters'), findsOneWidget);
      expect(find.byType(TripCard), findsWidgets);
    });

    testWidgets('the filter sheet checks the fee range and applies', (
      WidgetTester tester,
    ) async {
      await pumpBilmarraApp(tester);
      await passSplash(tester);
      await openTrips(tester);
      await tester.tap(find.text('Filters'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.widgetWithText(TextFormField, 'Up to'),
        200,
        scrollable: find.byType(Scrollable).last,
      );

      await tester.enterText(find.widgetWithText(TextFormField, 'From'), '20');
      await tester.enterText(find.widgetWithText(TextFormField, 'Up to'), '5');
      await tester.ensureVisible(find.text('Show results'));
      await tester.tap(find.text('Show results'));
      await tester.pumpAndSettle();
      expect(find.text('Must be more than "From".'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Up to'),
        '١٢',
      ); // Arabic digits
      await tester.enterText(find.widgetWithText(TextFormField, 'From'), '');
      await tester.ensureVisible(find.text('Show results'));
      await tester.tap(find.text('Show results'));
      await tester.pumpAndSettle();
      expect(find.text('Filters (1)'), findsOneWidget);
      for (final Trip t
          in tester
              .widgetList<TripCard>(find.byType(TripCard))
              .map((TripCard c) => c.trip)) {
        expect(t.minServiceFeeQar, lessThanOrEqualTo(12));
      }
    });

    testWidgets('no match shows an empty state with "Clear all"', (
      WidgetTester tester,
    ) async {
      await pumpBilmarraApp(tester);
      await passSplash(tester);
      await go(tester, '/trips?q=zzzz');
      expect(find.text('No place matches "zzzz"'), findsOneWidget);
      await tester.tap(find.widgetWithText(OutlinedButton, 'Clear all'));
      await tester.pumpAndSettle();
      expect(find.byType(TripCard), findsWidgets);
    });

    testWidgets('nothing in the first pages, but there are more trips', (
      WidgetTester tester,
    ) async {
      final SampleTripRepository repo = SampleTripRepository(
        clock: () => kTestNow,
        trips: <Trip>[
          for (int i = 0; i < 70; i++)
            buildTrip(now: kTestNow, id: 't$i', departsInHours: i, fee: 30),
          buildTrip(now: kTestNow, id: 'cheap', departsInHours: 71, fee: 5),
        ],
      );
      await pumpBilmarraApp(tester, repository: repo);
      await passSplash(tester);
      await go(tester, '/trips?feeMax=10');
      expect(find.text('Nothing in the first trips'), findsOneWidget);
      expect(find.text('No trips match'), findsNothing);
      expect(find.text('Load more'), findsOneWidget);
      // The map says the same.
      await tester.tap(find.byIcon(Icons.map_outlined).first);
      await tester.pumpAndSettle();
      expect(find.text('Nothing in the first trips'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Load more'));
      await tester.pumpAndSettle();
      expect(find.text('Nothing in the first trips'), findsNothing);
      await tester.tap(find.byIcon(Icons.view_list).first);
      await tester.pumpAndSettle();
      expect(find.byType(TripCard), findsOneWidget);
    });

    testWidgets('scrolling loads the next page without duplicates', (
      WidgetTester tester,
    ) async {
      final SampleTripRepository repo = SampleTripRepository(
        clock: () => kTestNow,
        trips: <Trip>[
          for (int i = 0; i < 30; i++)
            buildTrip(now: kTestNow, id: 't$i', departsInHours: i),
        ],
      );
      await pumpBilmarraApp(tester, repository: repo);
      await passSplash(tester);
      await openTrips(tester);
      expect(repo.searchCalls, greaterThanOrEqualTo(1));
      final int before = repo.searchCalls;
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -20000));
      await tester.pumpAndSettle();
      expect(repo.searchCalls, before + 1);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -20000));
      await tester.pumpAndSettle();
      expect(find.text('Load more'), findsNothing);
      // Every trip once: read the list's state, not the (lazy) widgets.
      final ProviderContainer c = ProviderScope.containerOf(
        tester.element(find.byType(TripsScreen)),
      );
      final List<String> ids = c
          .read(tripSearchProvider(const TripQuery()))
          .trips
          .map((Trip t) => t.id)
          .toList();
      expect(ids, hasLength(30));
      expect(ids.toSet(), hasLength(30));
    });

    testWidgets('a capped sort says so', (WidgetTester tester) async {
      final SampleTripRepository repo = SampleTripRepository(
        clock: () => kTestNow,
        trips: <Trip>[
          for (int i = 0; i < 120; i++)
            buildTrip(now: kTestNow, id: 't$i', departsInHours: i % 60),
        ],
      );
      await pumpBilmarraApp(tester, repository: repo);
      await passSplash(tester);
      await go(tester, '/trips?sort=lowestFee');
      expect(
        find.textContaining('Sorted from the first 100 trips'),
        findsOneWidget,
      );
    });

    testWidgets('error state with retry', (WidgetTester tester) async {
      final SampleTripRepository repo = SampleTripRepository(
        clock: () => kTestNow,
      );
      await pumpBilmarraApp(tester, repository: repo);
      await passSplash(tester);
      repo.failNext = StateError('offline');
      await go(tester, '/trips?category=malls');
      expect(find.text('Something went wrong.'), findsOneWidget);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.byType(TripCard), findsWidgets);
    });
  });

  group('map', () {
    testWidgets('pins are public places with trip counts', (
      WidgetTester tester,
    ) async {
      await pumpBilmarraApp(tester);
      await passSplash(tester);
      await openTrips(tester);
      await tester.tap(find.byTooltip('Map'));
      await tester.pumpAndSettle();
      expect(find.byType(TripMapView), findsOneWidget);
      expect(find.textContaining('not people'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('Villaggio Mall, 1 trip')),
        findsOneWidget,
      );

      await tester.tap(find.bySemanticsLabel(RegExp('Villaggio Mall')));
      await tester.pumpAndSettle();
      expect(find.byType(TripCard), findsOneWidget);
      await tester.tap(find.byType(TripCard));
      await tester.pumpAndSettle();
      expect(find.byType(TripDetailsScreen), findsOneWidget);
    });

    testWidgets('map in Arabic has no errors', (WidgetTester tester) async {
      await pumpBilmarraApp(tester, localeCode: 'ar');
      await passSplash(tester);
      await go(tester, '/trips?view=map');
      expect(find.byType(TripMapView), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('map panel in Arabic at 2x text: pin selected, no overflow', (
      WidgetTester tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpBilmarraApp(tester, localeCode: 'ar');
      await passSplash(tester);
      await go(tester, '/trips?view=map');
      await tester.tap(find.bySemanticsLabel(RegExp('فيلاجيو')).first);
      await tester.pumpAndSettle();
      expect(find.byType(TripCard), findsWidgets);
      expect(tester.takeException(), isNull);
      expect(
        Directionality.of(tester.element(find.byType(TripMapView))),
        TextDirection.rtl,
      );
    });
  });

  group('sign in from a trip comes back to it', () {
    Future<String> openTripAsGuest(WidgetTester tester) async {
      await go(tester, '/trips?view=map');
      await go(tester, '/trips');
      await tester.tap(find.byType(TripCard).first);
      await tester.pumpAndSettle();
      expect(find.byType(TripDetailsScreen), findsOneWidget);
      return tester
          .widget<TripDetailsScreen>(find.byType(TripDetailsScreen))
          .tripId;
    }

    String location(WidgetTester tester) =>
        GoRouter.of(tester.element(find.byType(Scaffold).last))
            .routeInformationProvider
            .value
            .uri
            .toString();

    testWidgets('existing account: back on the same trip', (
      WidgetTester tester,
    ) async {
      final ({FakeAuthRepository auth, FakeProfileRepository profiles}) f =
          signedInFakes();
      f.auth.emit(null);
      await pumpBilmarraApp(tester, auth: f.auth, profiles: f.profiles);
      await passSplash(tester);
      final String id = await openTripAsGuest(tester);
      await tester.tap(find.text('Follow'));
      await tester.pumpAndSettle();
      expect(find.byType(SignInScreen), findsOneWidget);
      f.auth.emit(kTestUser);
      await tester.pumpAndSettle();
      expect(find.byType(SignInScreen), findsNothing);
      expect(find.byType(TripDetailsScreen), findsOneWidget);
      expect(location(tester), '/trips/$id');
    });

    testWidgets('new account: profile setup keeps the way back to the trip', (
      WidgetTester tester,
    ) async {
      final FakeAuthRepository auth = FakeAuthRepository();
      await pumpBilmarraApp(tester, auth: auth);
      await passSplash(tester);
      final String id = await openTripAsGuest(tester);
      await tester.tap(find.text('Follow'));
      await tester.pumpAndSettle();
      auth.emit(kTestUser); // signed in, no profile yet
      await tester.pumpAndSettle();
      expect(Uri.parse(location(tester)).queryParameters['from'], '/trips/$id');
    });
  });

  group('trip details', () {
    testWidgets('a guest sees rounded times and signs in to ask', (
      WidgetTester tester,
    ) async {
      await pumpBilmarraApp(tester);
      await passSplash(tester);
      await tester.tap(find.byType(TripCard).first);
      await tester.pumpAndSettle();
      expect(find.byType(TripDetailsScreen), findsOneWidget);
      expect(find.textContaining('about'), findsWidgets);
      expect(find.textContaining('rounded to the hour'), findsOneWidget);
      expect(
        find.textContaining('exact location is never shared'),
        findsOneWidget,
      );
      await scrollTo(tester, find.textContaining('does not handle money'));
      expect(find.textContaining('does not handle money'), findsOneWidget);

      await tester.tap(find.text('Ask Them to Bring It'));
      await tester.pumpAndSettle();
      expect(find.byType(SignInScreen), findsOneWidget);
      // Comes back to this trip after signing in.
      expect(
        tester.widget<SignInScreen>(find.byType(SignInScreen)).from,
        startsWith('/trips/'),
      );
    });

    testWidgets(
      'signed in without a phone: rounded times; Ask wants the phone first',
      (WidgetTester tester) async {
        await pumpBilmarraApp(tester, signedIn: true);
        await passSplash(tester);
        await go(tester, '/trips/sample_trip_1');
        // Exact times need a confirmed phone (Phase 10, D4).
        expect(find.textContaining('rounded to the hour'), findsOneWidget);
        await tester.tap(find.text('Ask Them to Bring It'));
        await tester.pumpAndSettle();
        // No phone on this account yet (Phase 2 decision D3).
        expect(find.text('Add your phone number first'), findsOneWidget);
        expect(find.textContaining('To send a request'), findsOneWidget);
      },
    );

    testWidgets('a full trip cannot be asked', (WidgetTester tester) async {
      await pumpBilmarraApp(tester, signedIn: true);
      await passSplash(tester);
      await go(tester, '/trips/sample_trip_6');
      expect(find.text('This trip is full'), findsOneWidget);
      final FilledButton b = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'This trip is full'),
      );
      expect(b.onPressed, isNull);
    });

    testWidgets('an unknown trip shows "not available"', (
      WidgetTester tester,
    ) async {
      await pumpBilmarraApp(tester);
      await passSplash(tester);
      await go(tester, '/trips/does_not_exist');
      expect(find.text('This trip is not available.'), findsOneWidget);
    });

    // All text on screen, including rich text and semantics-free spans.
    List<String> allText(WidgetTester tester) => <String>[
      for (final Text t in tester.widgetList<Text>(find.byType(Text)))
        t.data ?? t.textSpan?.toPlainText() ?? '',
      for (final RichText r in tester.widgetList<RichText>(
        find.byType(RichText),
      ))
        r.text.toPlainText(),
    ];

    void expectNoContactDetails(WidgetTester tester) {
      for (final String t in allText(tester)) {
        final String digits = t.replaceAll(RegExp(r'[\s\-+()]'), '');
        expect(RegExp(r'[0-9٠-٩]{8,}').hasMatch(digits), isFalse, reason: t);
        expect(t.contains('@'), isFalse, reason: t);
        // No coordinates (lat, lng) either.
        expect(
          RegExp(r'[0-9٠-٩]{2}[.٫][0-9٠-٩]{3,}').hasMatch(t),
          isFalse,
          reason: t,
        );
      }
    }

    for (final (bool signedIn, String lang) in <(bool, String)>[
      (false, 'en'),
      (true, 'en'),
      (false, 'ar'),
      (true, 'ar'),
    ]) {
      testWidgets('no phone, email or coordinates on details '
          '(${signedIn ? 'signed in' : 'guest'}, $lang)', (
        WidgetTester tester,
      ) async {
        await pumpBilmarraApp(tester, signedIn: signedIn, localeCode: lang);
        await passSplash(tester);
        await go(tester, '/trips/sample_trip_1');
        expectNoContactDetails(tester);
        await tester.drag(find.byType(Scrollable).last, const Offset(0, -3000));
        await tester.pumpAndSettle();
        expectNoContactDetails(tester);
      });
    }

    testWidgets('distance names the area it is measured from', (
      WidgetTester tester,
    ) async {
      // Owner phone check 2026-12-21: "100 km away" under "From Doha" read
      // as if from Doha. It is from the Home area (here Al Shamal).
      await pumpBilmarraApp(
        tester,
        repository: villaggioOnly(),
        prefs: const <String, Object>{'home_area': 'al_shamal'},
      );
      await passSplash(tester);
      await go(tester, '/trips/vil');
      expect(
        find.text('About 100 km from your area (Al Shamal)'),
        findsOneWidget,
      );
      expect(find.textContaining('km away'), findsNothing);
    });

    testWidgets('distance label in Arabic names the area', (
      WidgetTester tester,
    ) async {
      await pumpBilmarraApp(
        tester,
        localeCode: 'ar',
        repository: villaggioOnly(),
        prefs: const <String, Object>{'home_area': 'doha'},
      );
      await passSplash(tester);
      await go(tester, '/trips/vil');
      expect(find.textContaining('عن منطقتك (الدوحة)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('trip card says "your area", in Arabic at 2x text', (
      WidgetTester tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpBilmarraApp(
        tester,
        localeCode: 'ar',
        repository: villaggioOnly(),
        prefs: const <String, Object>{'home_area': 'al_shamal'},
      );
      await passSplash(tester);
      await go(tester, '/trips');
      expect(find.byType(TripCard), findsOneWidget);
      expect(find.text('يبعد حوالي 100 كم عن منطقتك'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('trip card distance in English', (WidgetTester tester) async {
      await pumpBilmarraApp(
        tester,
        repository: villaggioOnly(),
        prefs: const <String, Object>{'home_area': 'al_shamal'},
      );
      await passSplash(tester);
      await go(tester, '/trips');
      expect(find.text('About 100 km from your area'), findsOneWidget);
    });

    testWidgets('guests see the hour, signed-in users the exact minutes', (
      WidgetTester tester,
    ) async {
      // Leaves at 12:40 -> guests see "about 1:00 PM".
      final SampleTripRepository repo = SampleTripRepository(
        clock: () => kTestNow,
        trips: <Trip>[
          buildTrip(
            now: kTestNow,
            id: 'odd',
            departsIn: const Duration(hours: 2, minutes: 40),
          ),
        ],
      );
      await pumpBilmarraApp(tester, repository: repo);
      await passSplash(tester);
      await go(tester, '/trips/odd');
      expect(find.textContaining('12:40'), findsNothing);
      expect(find.textContaining(RegExp(r'about .*1:00')), findsWidgets);
    });

    testWidgets('people with a confirmed phone see the exact minutes', (
      WidgetTester tester,
    ) async {
      final SampleTripRepository repo = SampleTripRepository(
        clock: () => kTestNow,
        trips: <Trip>[
          buildTrip(
            now: kTestNow,
            id: 'odd',
            departsIn: const Duration(hours: 2, minutes: 40),
          ),
        ],
      );
      await pumpBilmarraApp(
        tester,
        repository: repo,
        signedIn: true,
        withPhone: true,
      );
      await passSplash(tester);
      await go(tester, '/trips/odd');
      expect(find.textContaining('12:40'), findsWidgets);
      expect(find.textContaining(RegExp(r'about .*1:00')), findsNothing);
    });

    testWidgets(
      'save a place and follow the traveler; they show in favorites',
      (WidgetTester tester) async {
        final FakeFavoritesRepository favorites = FakeFavoritesRepository();
        await pumpBilmarraApp(tester, signedIn: true, favorites: favorites);
        await passSplash(tester);
        await go(tester, '/trips/sample_trip_1');
        await tester.tap(find.byTooltip('Save place'));
        await tester.pumpAndSettle();
        await scrollTo(tester, find.text('Follow'));
        await tester.tap(find.text('Follow'));
        await tester.pumpAndSettle();
        expect(favorites.calls, <String>[
          'destination:villaggio:true',
          'traveler:sample_traveler_1:true',
        ]);
        expect(find.text('Following'), findsOneWidget);

        await go(tester, '/profile/favorites');
        expect(find.byType(FavoritesScreen), findsOneWidget);
        await tester.tap(find.text('Places'));
        await tester.pumpAndSettle();
        expect(find.text('Villaggio Mall'), findsOneWidget);
      },
    );

    testWidgets('a guest who taps Save place is sent to sign in', (
      WidgetTester tester,
    ) async {
      final FakeFavoritesRepository favorites = FakeFavoritesRepository();
      await pumpBilmarraApp(tester, favorites: favorites);
      await passSplash(tester);
      await go(tester, '/trips/sample_trip_1');
      await tester.tap(find.byTooltip('Save place'));
      await tester.pumpAndSettle();
      expect(find.byType(SignInScreen), findsOneWidget);
      expect(favorites.calls, isEmpty);
    });

    testWidgets('report a trip: reason needed, then sent once', (
      WidgetTester tester,
    ) async {
      final FakeReportRepository reports = FakeReportRepository();
      await pumpBilmarraApp(tester, signedIn: true, reports: reports);
      await passSplash(tester);
      await go(tester, '/trips/sample_trip_1');
      await tester.tap(find.byTooltip('More options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Report trip'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send report'));
      await tester.pumpAndSettle();
      expect(find.text('Choose a reason.'), findsOneWidget);
      await tester.tap(find.text('Looks like a scam'));
      await tester.enterText(
        find.byType(TextField).last,
        'Asked for money first',
      );
      await tester.tap(find.text('Send report'));
      await tester.pumpAndSettle();
      expect(reports.reports, <String>[
        'sample_trip_1:scam:Asked for money first',
      ]);
      expect(find.textContaining('Report sent'), findsOneWidget);
    });

    testWidgets('a second report says it was already sent', (
      WidgetTester tester,
    ) async {
      final FakeReportRepository reports = FakeReportRepository()
        ..failNext = const ReportException(ReportFailure.alreadyReported);
      await pumpBilmarraApp(tester, signedIn: true, reports: reports);
      await passSplash(tester);
      await go(tester, '/trips/sample_trip_1');
      await tester.tap(find.byTooltip('More options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Report trip'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Offensive or abusive'));
      await tester.tap(find.text('Send report'));
      await tester.pumpAndSettle();
      expect(find.textContaining('already reported'), findsOneWidget);
    });

    testWidgets('details in Arabic with large text: RTL, no overflow', (
      WidgetTester tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpBilmarraApp(tester, localeCode: 'ar', signedIn: true);
      await passSplash(tester);
      await go(tester, '/trips/sample_trip_3');
      expect(find.text('تفاصيل الرحلة'), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.byType(TripDetailsScreen))),
        TextDirection.rtl,
      );
      expect(find.text('اطلب توصيل غرضك'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('results toolbar in Arabic with large text: no overflow', (
    WidgetTester tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpBilmarraApp(tester, localeCode: 'ar');
    await passSplash(tester);
    await go(tester, '/trips?category=malls&day=today&verified=1&sort=nearest');
    expect(tester.takeException(), isNull);
  });

  group('traveler profile', () {
    testWidgets('a guest is asked to sign in first', (
      WidgetTester tester,
    ) async {
      await pumpBilmarraApp(tester);
      await passSplash(tester);
      await go(tester, '/travelers/sample_traveler_1');
      expect(find.byType(SignInScreen), findsOneWidget);
    });

    testWidgets('shows public info and upcoming trips, never contacts', (
      WidgetTester tester,
    ) async {
      final ({FakeAuthRepository auth, FakeProfileRepository profiles}) f =
          signedInFakes();
      f.profiles.addPublic(
        uid: SampleTravelers.khalid.id,
        displayName: SampleTravelers.khalid.displayName,
        ratingAvg: 4.7,
        ratingCount: 21,
        level: 2,
      );
      await pumpBilmarraApp(tester, auth: f.auth, profiles: f.profiles);
      await passSplash(tester);
      await go(tester, '/travelers/${SampleTravelers.khalid.id}');
      expect(find.byType(TravelerProfileScreen), findsOneWidget);
      expect(find.text('Khalid Al-Kuwari'), findsWidgets);
      expect(find.textContaining('from 21 people'), findsOneWidget);
      expect(find.text('Upcoming trips'), findsOneWidget);
      expect(find.byType(TripCard), findsWidgets);
      expect(find.textContaining('@'), findsNothing);
      expect(find.textContaining(RegExp(r'[0-9]{8,}')), findsNothing);
    });
  });

  for (final (String locale, int count, String text) in <(String, int, String)>[
    ('en', 0, 'No completed orders yet'),
    ('en', 1, '1 completed order'),
    ('en', 3, '3 completed orders'),
    ('ar', 0, 'ما في طلبات مكتملة للحين'),
    ('ar', 3, '3 طلبات مكتملة'),
  ]) {
    testWidgets('traveler profile: $count completed orders, $locale', (
      WidgetTester tester,
    ) async {
      final ({FakeAuthRepository auth, FakeProfileRepository profiles}) f =
          signedInFakes();
      f.profiles.addPublic(
        uid: SampleTravelers.khalid.id,
        displayName: 'Khalid',
        completedOrders: count,
      );
      await pumpBilmarraApp(
        tester,
        localeCode: locale,
        auth: f.auth,
        profiles: f.profiles,
      );
      await passSplash(tester);
      await go(tester, '/travelers/${SampleTravelers.khalid.id}');
      expect(find.text(text), findsOneWidget);
    });
  }

  testWidgets('sign-out clears recent searches', (WidgetTester tester) async {
    await pumpBilmarraApp(
      tester,
      signedIn: true,
      prefs: <String, Object>{
        'recent_searches': <String>['|Villaggio'],
      },
    );
    await passSplash(tester);
    final ProviderContainer c = ProviderScope.containerOf(
      tester.element(find.byType(Scaffold).first),
    );
    await go(tester, '/search');
    expect(find.text('Villaggio'), findsOneWidget);
    await c.read(authRepositoryProvider).signOut();
    await tester.pumpAndSettle();
    await go(tester, '/search');
    expect(find.text('Recent searches'), findsNothing);
  });
}
