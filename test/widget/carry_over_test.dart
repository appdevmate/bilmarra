import 'package:bilmarra/features/favorites/domain/favorites.dart';
import 'package:bilmarra/features/trips/domain/trip.dart';
import 'package:bilmarra/features/trips/domain/trip_enums.dart';
import 'package:bilmarra/features/trips/domain/trip_report.dart';
import 'package:bilmarra/features/trips/presentation/details/trip_details_screen.dart';
import 'package:bilmarra/features/trips/presentation/wizard/trip_wizard_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/sample_data.dart';
import '../helpers/sample_trip_repository.dart';
import '../helpers/test_app.dart';
import '../helpers/trip_builders.dart';

/// Carry-over test gaps from Phases 3-4 (board BLM-T-0043, BLM-T-0055):
/// favorites limit and rate-limit messages, report note limit, and the
/// full Arabic edit flow at 2x text.
void main() {
  Future<void> go(WidgetTester tester, String location) async {
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(location);
    await tester.pumpAndSettle();
  }

  group('Favorites messages (BLM-T-0043)', () {
    for (final (FavoriteFailure failure, String message)
        in <(FavoriteFailure, String)>[
          (
            FavoriteFailure.limitReached,
            'You can save up to 100 favorites. Remove one first.',
          ),
          (
            FavoriteFailure.tooManyRequests,
            'Too many tries. Wait a little and try again.',
          ),
        ]) {
      testWidgets('save place refused: ${failure.name} shows its message', (
        WidgetTester tester,
      ) async {
        final FakeFavoritesRepository favorites = FakeFavoritesRepository()
          ..failNext = FavoriteException(failure);
        await pumpBilmarraApp(tester, signedIn: true, favorites: favorites);
        await passSplash(tester);
        await go(tester, '/trips/sample_trip_1');
        await tester.tap(find.byTooltip('Save place'));
        await tester.pumpAndSettle();
        expect(find.text(message), findsOneWidget);
        // Not saved: the button still offers to save.
        expect(find.byTooltip('Save place'), findsOneWidget);
      });
    }
  });

  testWidgets('report note stops at 300 characters (BLM-T-0043)', (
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
    await tester.tap(find.text('Looks like a scam'));
    await tester.enterText(find.byType(TextField).last, 'a' * 400);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send report'));
    await tester.pumpAndSettle();
    expect(reports.reports.single, 'sample_trip_1:scam:${'a' * reportNoteMax}');
  });

  testWidgets('a trip can be edited in Arabic at 2x text (BLM-T-0055)', (
    WidgetTester tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final SampleTripRepository repo = SampleTripRepository(
      clock: () => kTestNow,
      trips: <Trip>[
        buildTrip(
          now: kTestNow,
          id: 'mine_open',
          travelerId: kTestUser.uid,
          place: SamplePlaces.villaggio,
          departsInHours: 3,
        ),
      ],
    );
    await pumpBilmarraApp(
      tester,
      localeCode: 'ar',
      signedIn: true,
      withPhone: true,
      repository: repo,
    );
    await passSplash(tester);
    await go(tester, '/trips/mine_open');
    final Finder edit = find.text('تعديل الرحلة');
    await tester.scrollUntilVisible(
      edit,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(edit);
    await tester.pumpAndSettle();
    expect(find.byType(TripWizardScreen), findsOneWidget);
    expect(find.text('خطوة 10 من 10'), findsOneWidget);
    expect(tester.takeException(), isNull);

    final Finder feeRow = find.text('أقل أجرة');
    await tester.ensureVisible(feeRow);
    await tester.pumpAndSettle();
    await tester.tap(feeRow);
    await tester.pumpAndSettle();
    expect(find.text('خطوة 8 من 10'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '٣٥'); // Arabic digits
    await tester.tap(find.text('التالي'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('التالي'));
    await tester.pumpAndSettle();
    final Finder save = find.text('حفظ التعديلات');
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('تم تحديث الرحلة.'), findsOneWidget);
    expect(find.byType(TripDetailsScreen), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(TripDetailsScreen))),
      TextDirection.rtl,
    );
    expect(tester.takeException(), isNull);
    final Trip saved = repo.byId('mine_open')!;
    expect(saved.minServiceFeeQar, 35);
    expect(saved.status, TripStatus.published);
  });
}
