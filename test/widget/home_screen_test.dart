import '../helpers/sample_trip_repository.dart';

import 'package:bilmarra/core/theme/app_theme.dart';
import 'package:bilmarra/features/trips/domain/trip_query.dart';
import 'package:bilmarra/features/trips/presentation/search/search_screen.dart';
import 'package:bilmarra/features/trips/presentation/trips_screen.dart';
import 'package:bilmarra/features/trips/presentation/widgets/trip_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/test_app.dart';

void main() {
  testWidgets('home in English shows welcome, sections and trip cards', (
    WidgetTester tester,
  ) async {
    await pumpBilmarraApp(tester);
    await passSplash(tester);

    expect(find.text('Where are you going today?'), findsOneWidget);
    expect(find.text('Doha'), findsOneWidget);
    expect(find.text('Trips Near You'), findsOneWidget);
    expect(find.textContaining('Sample data'), findsOneWidget);
    expect(find.byType(TripCard), findsWidgets);
    expect(find.text("I'm Going"), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('Doha'))),
      TextDirection.ltr,
    );
    await tester.scrollUntilVisible(
      find.text('Happening Today'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Happening Today'), findsOneWidget);
    // The "I'm Going" button shrinks to an icon while scrolling down.
    expect(find.byType(FloatingActionButton), findsOneWidget);
    expect(find.text("I'm Going"), findsNothing);
  });

  testWidgets('home in Arabic is right-to-left with Arabic text', (
    WidgetTester tester,
  ) async {
    await pumpBilmarraApp(tester, localeCode: 'ar');
    await passSplash(tester);

    expect(find.text('وين رايح اليوم؟'), findsOneWidget);
    expect(find.text('الدوحة'), findsOneWidget);
    expect(find.text('أنا رايح'), findsOneWidget);
    expect(find.text('الرئيسية'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('الدوحة'))),
      TextDirection.rtl,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('category names follow a change to dark mode', (
    WidgetTester tester,
  ) async {
    await pumpBilmarraApp(tester);
    await passSplash(tester);
    Color? nameColor() => tester
        .widget<RichText>(
          find.descendant(
            of: find.text('Malls'),
            matching: find.byType(RichText),
          ),
        )
        .text
        .style
        ?.color;
    expect(nameColor(), AppTheme.light().colorScheme.onSurface);
    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Dark'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(find.text('Dark'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home').last);
    await tester.pumpAndSettle();
    expect(nameColor(), AppTheme.dark().colorScheme.onSurface);
  });

  testWidgets('international section stays hidden while the flag is off', (
    WidgetTester tester,
  ) async {
    await pumpBilmarraApp(tester);
    await passSplash(tester);
    expect(find.text('International Travelers'), findsNothing);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(find.text('International Travelers'), findsNothing);
  });

  testWidgets('the area chooser changes "near you" (no GPS)', (
    WidgetTester tester,
  ) async {
    await pumpBilmarraApp(tester);
    await passSplash(tester);
    await tester.tap(find.text('Doha'));
    await tester.pumpAndSettle();
    expect(find.textContaining('do not use your GPS'), findsOneWidget);
    await tester.tap(find.text('Al Wakrah'));
    await tester.pumpAndSettle();
    expect(find.text('Al Wakrah'), findsOneWidget);
  });

  testWidgets('the search bar opens search; a place opens its trips', (
    WidgetTester tester,
  ) async {
    await pumpBilmarraApp(tester);
    await passSplash(tester);
    await tester.tap(find.text('Search places, malls or shops'));
    await tester.pumpAndSettle();
    expect(find.byType(SearchScreen), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'villa');
    await tester.pumpAndSettle();
    expect(find.text('Villaggio Mall'), findsOneWidget);
    await tester.tap(find.text('Villaggio Mall'));
    await tester.pumpAndSettle();

    expect(find.byType(TripsScreen), findsOneWidget);
    expect(
      tester.widget<TripsScreen>(find.byType(TripsScreen)).query,
      const TripQuery(text: 'Villaggio Mall'),
    );
    expect(find.text('Results for "Villaggio Mall"'), findsOneWidget);
    expect(find.byType(TripCard), findsOneWidget);

    await tester.tap(find.text('Clear all'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Results for'), findsNothing);
    expect(find.byType(TripCard), findsWidgets);
  });

  for (final bool signedIn in <bool>[false, true]) {
    testWidgets('home has no layout overflow at 200% text in Arabic '
        '(${signedIn ? 'signed in' : 'guest'})', (WidgetTester tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpBilmarraApp(tester, localeCode: 'ar', signedIn: signedIn);
      await passSplash(tester);
      expect(find.text('وين رايح اليوم؟'), findsOneWidget);
      // Scroll through every section; any overflow throws.
      for (int i = 0; i < 8; i++) {
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -600));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    });
  }

  testWidgets('home shows the empty state when there are no trips', (
    WidgetTester tester,
  ) async {
    await pumpBilmarraApp(
      tester,
      repository: SampleTripRepository(clock: () => kTestNow, trips: []),
    );
    await passSplash(tester);
    expect(find.text('No trips yet.'), findsOneWidget);
    expect(find.byType(TripCard), findsNothing);
  });

  testWidgets('home shows the error state, and retry recovers', (
    WidgetTester tester,
  ) async {
    final SampleTripRepository repo = SampleTripRepository(
      clock: () => kTestNow,
    )..failNext = StateError('test failure');
    await pumpBilmarraApp(tester, repository: repo);
    await passSplash(tester);
    expect(find.text('Something went wrong.'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.byType(TripCard), findsWidgets);
  });

  testWidgets('Arabic trips list shows QAR fee in Arabic, right-to-left', (
    WidgetTester tester,
  ) async {
    await pumpBilmarraApp(tester, localeCode: 'ar');
    await passSplash(tester);
    await tester.tap(find.text('الرحلات'));
    await tester.pumpAndSettle();
    expect(find.byType(TripsScreen), findsOneWidget);
    expect(find.textContaining('ر.ق'), findsWidgets);
    expect(
      Directionality.of(tester.element(find.byType(TripCard).first)),
      TextDirection.rtl,
    );
  });
}
