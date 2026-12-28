import 'package:bilmarra/features/home/presentation/home_screen.dart';
import 'package:bilmarra/features/trips/data/my_trips_repository.dart';

import '../helpers/sample_trip_repository.dart';

import 'package:bilmarra/features/trips/presentation/details/trip_details_screen.dart';
import 'package:bilmarra/features/trips/presentation/wizard/trip_wizard_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_phase8.dart';
import '../helpers/test_app.dart';

Future<void> openWizard(
  WidgetTester tester, {
  String localeCode = 'en',
  Map<String, Object> prefs = const <String, Object>{},
  SampleTripRepository? repository,
  MyTripsRepository? myTrips,
  double textScale = 1,
  FakePush? push,
}) async {
  await pumpBilmarraApp(
    tester,
    localeCode: localeCode,
    signedIn: true,
    withPhone: true,
    prefs: prefs,
    repository: repository,
    myTrips: myTrips,
    push: push,
  );
  if (textScale != 1) {
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }
  await passSplash(tester);
  await tester.tap(find.byType(FloatingActionButton));
  await tester.pumpAndSettle();
  expect(find.byType(TripWizardScreen), findsOneWidget);
}

Future<void> tapNext(WidgetTester tester) async {
  await tester.tap(find.text('Next'));
  await tester.pumpAndSettle();
}

/// Picks a date with the date dialog. The time defaults to one hour later
/// than now (departure) or one hour after departure (return).
Future<void> pickDefaultDate(WidgetTester tester) async {
  await tester.tap(find.text('Pick date'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

/// Walks steps 1 to 7 with valid answers, ending on the fee step.
Future<void> walkToFeeStep(WidgetTester tester) async {
  await tester.tap(find.text('Villaggio Mall'));
  await tester.pumpAndSettle();
  await tapNext(tester); // to category (pre-filled from the place)
  await tapNext(tester); // to departure
  await pickDefaultDate(tester);
  await tapNext(tester); // to return
  await pickDefaultDate(tester);
  await tapNext(tester); // to start area
  await tester.tap(find.text('West Bay'));
  await tester.pumpAndSettle();
  await tapNext(tester); // to delivery (default: meet in public)
  await tapNext(tester); // to capacity
  await tapNext(tester); // to fee
  expect(find.text('Step 8 of 10'), findsOneWidget);
}

void main() {
  testWidgets('step 1 blocks Next until a destination is chosen', (
    WidgetTester tester,
  ) async {
    await openWizard(tester);
    expect(find.text('Step 1 of 10'), findsOneWidget);

    await tapNext(tester);
    expect(find.text('Choose a destination.'), findsOneWidget);
    expect(find.text('Step 1 of 10'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'mall of');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mall of Qatar'));
    await tester.pumpAndSettle();
    await tapNext(tester);
    expect(find.text('Step 2 of 10'), findsOneWidget);
    expect(find.text('Choose a destination.'), findsNothing);
  });

  testWidgets('departure step blocks Next until a time is picked', (
    WidgetTester tester,
  ) async {
    await openWizard(tester);
    await tester.tap(find.text('Villaggio Mall'));
    await tester.pumpAndSettle();
    await tapNext(tester);
    await tapNext(tester);
    expect(find.text('When do you leave?'), findsOneWidget);
    await tapNext(tester);
    expect(find.text('Choose when you leave.'), findsOneWidget);
  });

  testWidgets('fee step shows the no-payments note and checks input', (
    WidgetTester tester,
  ) async {
    await openWizard(tester);
    await walkToFeeStep(tester);
    expect(
      find.textContaining('The app does not handle money'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextField), '12.5');
    await tapNext(tester);
    expect(find.text('Enter a whole number from 0 to 1000.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '١٥'); // Arabic keyboard
    await tapNext(tester);
    expect(find.text('Step 9 of 10'), findsOneWidget);
  });

  testWidgets('a trip can be published through all 10 steps', (
    WidgetTester tester,
  ) async {
    await openWizard(tester);
    await walkToFeeStep(tester);
    await tester.enterText(find.byType(TextField), '15');
    await tapNext(tester); // to notes
    await tester.enterText(find.byType(TextField), 'Ground floor only');
    await tapNext(tester); // to review
    expect(find.text('Check and publish'), findsOneWidget);
    expect(find.textContaining('meet in public'), findsOneWidget);
    expect(find.text('Ground floor only'), findsOneWidget);

    await tester.tap(find.text('Publish trip'));
    await tester.pumpAndSettle();

    // Phase 4: the new trip's page opens, with the owner's actions.
    expect(find.byType(TripWizardScreen), findsNothing);
    expect(find.byType(TripDetailsScreen), findsOneWidget);
    expect(find.text('Trip published.'), findsOneWidget);
    expect(find.text('Villaggio Mall'), findsWidgets);
    expect(find.text('Edit trip'), findsOneWidget);
    expect(find.text('Cancel trip'), findsOneWidget);
    expect(find.text('Ask Them to Bring It'), findsNothing);
  });

  testWidgets('wizard works in Arabic (RTL)', (WidgetTester tester) async {
    await openWizard(tester, localeCode: 'ar');
    expect(find.text('خطوة 1 من 10'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(TripWizardScreen))),
      TextDirection.rtl,
    );
    await tester.tap(find.text('التالي'));
    await tester.pumpAndSettle();
    expect(find.text('اختر وجهة.'), findsOneWidget);
  });

  testWidgets('close with nothing entered returns to home at once', (
    WidgetTester tester,
  ) async {
    await openWizard(tester);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(TripWizardScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('close after starting asks before discarding', (
    WidgetTester tester,
  ) async {
    await openWizard(tester);
    await tester.tap(find.text('Villaggio Mall'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Discard this trip?'), findsOneWidget);

    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(find.byType(TripWizardScreen), findsOneWidget);

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.byType(TripWizardScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
  });
}
