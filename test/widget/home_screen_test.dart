import 'package:bilmarra/features/trips/data/sample_trip_repository.dart';
import 'package:bilmarra/features/trips/domain/trip.dart';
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
    expect(find.text("I'm Going"), findsOneWidget);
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

  testWidgets('international section is off with a notice', (
    WidgetTester tester,
  ) async {
    await pumpBilmarraApp(tester);
    await passSplash(tester);
    await tester.scrollUntilVisible(
      find.textContaining('International trips come later'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.textContaining('International trips come later'),
      findsOneWidget,
    );
  });

  testWidgets('search sends the user to filtered trips', (
    WidgetTester tester,
  ) async {
    await pumpBilmarraApp(tester);
    await passSplash(tester);
    await tester.enterText(find.byType(TextField), 'Villaggio');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(find.byType(TripsScreen), findsOneWidget);
    expect(find.text('Results for "Villaggio"'), findsOneWidget);
    expect(find.byType(TripCard), findsOneWidget);

    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Results for'), findsNothing);
    expect(find.byType(TripCard), findsWidgets);
  });

  testWidgets('home has no layout overflow with large text in Arabic', (
    WidgetTester tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpBilmarraApp(tester, localeCode: 'ar');
    await passSplash(tester);
    expect(find.text('وين رايح اليوم؟'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home shows the empty state when there are no trips', (
    WidgetTester tester,
  ) async {
    await pumpBilmarraApp(tester, repository: _EmptyRepository());
    await passSplash(tester);
    expect(find.text('No trips yet.'), findsOneWidget);
    expect(find.byType(TripCard), findsNothing);
  });

  testWidgets('home shows the error state with a retry button', (
    WidgetTester tester,
  ) async {
    await pumpBilmarraApp(tester, repository: _FailingRepository());
    await passSplash(tester);
    expect(find.text('Something went wrong.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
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

class _EmptyRepository extends SampleTripRepository {
  _EmptyRepository() : super(clock: () => kTestNow);

  @override
  Future<List<Trip>> fetchTrips() async => const <Trip>[];
}

class _FailingRepository extends SampleTripRepository {
  _FailingRepository() : super(clock: () => kTestNow);

  @override
  Future<List<Trip>> fetchTrips() async => throw StateError('test failure');
}
