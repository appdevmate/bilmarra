import 'dart:async';

import '../helpers/sample_trip_repository.dart';

import 'package:bilmarra/core/push/push_service.dart';
import 'package:bilmarra/features/trips/data/trip_draft_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bilmarra/features/trips/domain/place.dart';
import 'package:bilmarra/features/trips/domain/trip.dart';
import 'package:bilmarra/features/trips/domain/trip_action_failure.dart';
import 'package:bilmarra/features/trips/domain/trip_draft.dart';
import 'package:bilmarra/features/trips/presentation/details/trip_details_screen.dart';
import 'package:bilmarra/features/trips/presentation/post_trip_screen.dart';
import 'package:bilmarra/features/trips/presentation/wizard/trip_wizard_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_phase8.dart';
import '../helpers/fakes.dart';
import '../helpers/test_app.dart';
import 'trip_wizard_test.dart' show openWizard, tapNext, walkToFeeStep;

/// My trips that fail to load once, then work (retry). Test code.
class _FlakyMyTrips extends SampleMyTripsRepository {
  _FlakyMyTrips(super.trips, {required super.clock});

  bool failed = false;

  @override
  Stream<List<Trip>> watchMyTrips(String uid) {
    if (!failed) {
      failed = true;
      return Stream<List<Trip>>.error(StateError('offline'));
    }
    return super.watchMyTrips(uid);
  }
}

/// Places that fail once (no connection), then load. Test code.
class _OfflinePlaces extends SampleTripRepository {
  _OfflinePlaces({required super.clock});

  bool failed = false;

  @override
  Future<List<Place>> fetchPlaces() {
    if (!failed) {
      failed = true;
      return Future<List<Place>>.error(StateError('places-offline'));
    }
    return super.fetchPlaces();
  }
}

/// Publishing that never answers until the test says so. Test code.
class _SlowMyTrips extends SampleMyTripsRepository {
  _SlowMyTrips(super.trips, {required super.clock});

  final Completer<void> gate = Completer<void>();
  int calls = 0;

  @override
  Future<String> publish(TripDraft draft) async {
    calls++;
    await gate.future;
    return super.publish(draft);
  }
}

Future<void> walkToReview(WidgetTester tester, {String notes = ''}) async {
  await walkToFeeStep(tester);
  await tester.enterText(find.byType(TextField), '15');
  await tapNext(tester); // to notes
  if (notes.isNotEmpty) await tester.enterText(find.byType(TextField), notes);
  await tapNext(tester); // to review
  expect(find.text('Step 10 of 10'), findsOneWidget);
}

/// Review round 1 (QA, code review): error states, publish failures, a
/// slow publish, sign-out clean-up, Arabic publish at large text.
void main() {
  testWidgets('My trips: load error shows its message, retry recovers', (
    WidgetTester tester,
  ) async {
    final SampleTripRepository repo = SampleTripRepository(
      clock: () => kTestNow,
    );
    await pumpBilmarraApp(
      tester,
      signedIn: true,
      withPhone: true,
      repository: repo,
      myTrips: _FlakyMyTrips(repo, clock: () => kTestNow),
    );
    await passSplash(tester);
    await tester.tap(find.byIcon(Icons.add_circle_outline));
    await tester.pumpAndSettle();
    expect(find.byType(PostTripScreen), findsOneWidget);
    expect(find.text('Could not load your trips.'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Could not load your trips.'), findsNothing);
    expect(find.text('My trips'), findsOneWidget);
  });

  for (final (TripActionFailureCode code, String text)
      in <(TripActionFailureCode, String)>[
        (
          TripActionFailureCode.openTripsLimit,
          'You already have 5 open trips. Cancel or finish one first.',
        ),
        (
          TripActionFailureCode.rateLimited,
          'Too many tries. Please wait a while and try again.',
        ),
        (
          TripActionFailureCode.network,
          'No connection. Check your internet and try again.',
        ),
      ]) {
    testWidgets('publish failure "${code.name}" shows its message and stays', (
      WidgetTester tester,
    ) async {
      final SampleTripRepository repo = SampleTripRepository(
        clock: () => kTestNow,
      );
      final SampleMyTripsRepository mine = SampleMyTripsRepository(
        repo,
        clock: () => kTestNow,
      )..failNext = TripActionFailure(code);
      await openWizard(tester, repository: repo, myTrips: mine);
      await walkToReview(tester);
      await tester.tap(find.text('Publish trip'));
      await tester.pumpAndSettle();
      expect(find.text(text), findsOneWidget);
      expect(find.byType(TripWizardScreen), findsOneWidget);
      expect(find.text('Step 10 of 10'), findsOneWidget);
    });
  }

  testWidgets('contact details refused by the backend open the notes step', (
    WidgetTester tester,
  ) async {
    final SampleTripRepository repo = SampleTripRepository(
      clock: () => kTestNow,
    );
    final SampleMyTripsRepository mine = SampleMyTripsRepository(
      repo,
      clock: () => kTestNow,
    )..failNext = const TripActionFailure(TripActionFailureCode.contactInfo);
    await openWizard(tester, repository: repo, myTrips: mine);
    await walkToReview(tester, notes: 'ask at gate B');
    await tester.tap(find.text('Publish trip'));
    await tester.pumpAndSettle();
    expect(find.text('Step 9 of 10'), findsOneWidget);
    expect(
      find.text(
        'Notes cannot include phone numbers, emails, links or social media names.',
      ),
      findsWidgets,
    );
  });

  testWidgets('asks about phone notifications after a new trip, not an edit', (
    WidgetTester tester,
  ) async {
    await openWizard(tester, push: FakePush());
    await walkToReview(tester);
    await tester.tap(find.text('Publish trip'));
    await tester.pumpAndSettle();
    expect(find.text('Get news on your phone?'), findsOneWidget);
    // Closed without an answer: an edit does not ask.
    ProviderScope.containerOf(tester.element(find.byType(AlertDialog)))
        .listen(pushAskProvider, (_, _) => fail('asked after an edit'));
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    // The "published" message covers the button for a few seconds.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit trip'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(find.text('Trip updated.'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('a slow publish shows progress and cannot be sent twice', (
    WidgetTester tester,
  ) async {
    final SampleTripRepository repo = SampleTripRepository(
      clock: () => kTestNow,
    );
    final _SlowMyTrips mine = _SlowMyTrips(repo, clock: () => kTestNow);
    await openWizard(tester, repository: repo, myTrips: mine);
    await walkToReview(tester);
    await tester.tap(find.text('Publish trip'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsWidgets);
    final Finder primary = find.byKey(const Key('wizard-primary'));
    expect(tester.widget<FilledButton>(primary).onPressed, isNull);
    await tester.tap(primary, warnIfMissed: false);
    await tester.pump();
    mine.gate.complete();
    await tester.pumpAndSettle();
    expect(mine.calls, 1);
    expect(find.byType(TripDetailsScreen), findsOneWidget);
  });

  testWidgets('no connection: the place step shows an error, not "no places"', (
    WidgetTester tester,
  ) async {
    await openWizard(tester, repository: _OfflinePlaces(clock: () => kTestNow));
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('Villaggio Mall'), findsNothing);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Villaggio Mall'), findsOneWidget);
  });

  testWidgets('sign-out removes the saved unfinished trip', (
    WidgetTester tester,
  ) async {
    final ({FakeAuthRepository auth, FakeProfileRepository profiles}) fakes =
        signedInFakes(withPhone: true);
    await pumpBilmarraApp(
      tester,
      auth: fakes.auth,
      profiles: fakes.profiles,
      prefs: <String, Object>{
        TripDraftStore.keyFor(kTestUser.uid): '{"step":2}',
      },
    );
    await passSplash(tester);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey(TripDraftStore.keyFor(kTestUser.uid)), isTrue);
    await fakes.auth.signOut();
    await tester.pumpAndSettle();
    expect(prefs.containsKey(TripDraftStore.keyFor(kTestUser.uid)), isFalse);
  });

  testWidgets('a trip can be published in Arabic at large text', (
    WidgetTester tester,
  ) async {
    await openWizard(tester, localeCode: 'ar', textScale: 2);
    Future<void> next() async {
      await tester.ensureVisible(find.text('التالي'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('التالي'));
      await tester.pumpAndSettle();
    }

    Future<void> pickDate() async {
      await tester.ensureVisible(find.text('اختر التاريخ'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('اختر التاريخ'));
      await tester.pumpAndSettle();
      // The date dialog's confirm button (Material Arabic text).
      await tester.tap(find.byType(TextButton).last);
      await tester.pumpAndSettle();
    }

    await tester.ensureVisible(find.text('فيلاجيو مول').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('فيلاجيو مول').first);
    await tester.pumpAndSettle();
    await next(); // category
    await next(); // departure
    await pickDate();
    await next(); // return
    await pickDate();
    await next(); // start area
    await tester.ensureVisible(find.text('الخليج الغربي').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('الخليج الغربي').first);
    await tester.pumpAndSettle();
    await next(); // delivery
    await next(); // capacity
    await next(); // fee
    await tester.enterText(find.byType(TextField), '١٥');
    await next(); // notes
    await next(); // review
    await tester.ensureVisible(find.text('انشر الرحلة'));
    await tester.tap(find.text('انشر الرحلة'));
    await tester.pumpAndSettle();
    expect(find.byType(TripDetailsScreen), findsOneWidget);
    expect(find.text('تم نشر الرحلة.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
