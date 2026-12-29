import 'dart:async';

import 'package:bilmarra/features/requests/domain/item_request.dart';
import 'package:bilmarra/features/orders/domain/order.dart';
import 'package:bilmarra/features/support/domain/support_request.dart';
import 'package:bilmarra/features/support/presentation/help_screen.dart';
import 'package:bilmarra/features/support/presentation/new_question_screen.dart';
import 'package:bilmarra/features/support/presentation/question_screen.dart';
import 'package:bilmarra/features/travelers/presentation/traveler_profile_screen.dart';
import 'package:bilmarra/features/trips/domain/trip_report.dart';
import 'package:bilmarra/features/verification/domain/identity_check.dart';
import 'package:bilmarra/features/authentication/presentation/sign_in_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_orders.dart';
import '../helpers/fake_phase9.dart';
import '../helpers/fake_requests.dart';
import '../helpers/fakes.dart';
import '../helpers/test_app.dart';

/// Phase 9 in the phone app: Help, the suspended banner, reporting a person
/// and the test identity check. English, Arabic, large text and loaders.
void main() {
  Future<FakeProfileRepository> open(
    WidgetTester tester,
    String location, {
    bool guest = false,
    int level = 0,
    String? suspended,
    FakeSupport? support,
    FakeIdentity? identity,
    FakeReportRepository? reports,
    String localeCode = 'en',
    double textScale = 1,
  }) async {
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final fakes = signedInFakes(withPhone: true, level: level);
    fakes.profiles.addPublic(uid: 'mariam', displayName: 'Mariam H.');
    if (suspended != null) fakes.profiles.suspend('test-user', suspended);
    await pumpBilmarraApp(
      tester,
      auth: guest ? null : fakes.auth,
      profiles: fakes.profiles,
      support: support,
      identity: identity,
      reports: reports,
      requests: FakeRequestsRepository(
        requests: <ItemRequest>[
          testRequest(status: RequestStatus.quoteAccepted),
        ],
      ),
      orders: FakeOrders(orders: <Order>[testOrder()]),
      localeCode: localeCode,
    );
    await passSplash(tester);
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(location);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    return fakes.profiles;
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        finder,
        200,
        scrollable: find.byType(Scrollable).last,
      );
    }
    await Scrollable.ensureVisible(tester.element(finder.last), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(finder.last);
    await tester.pumpAndSettle();
  }

  group('help', () {
    testWidgets('a guest reads the answers and signs in to write', (
      WidgetTester tester,
    ) async {
      await open(tester, '/profile/help', guest: true);
      expect(find.byType(HelpScreen), findsOneWidget);
      await tap(tester, find.text('How do we pay?'));
      expect(find.textContaining('Not in the app.'), findsOneWidget);
      expect(find.text('My questions'), findsNothing);
      await tap(tester, find.text('Sign in to write to us'));
      expect(find.byType(SignInScreen), findsOneWidget);
    });

    testWidgets('a new question: checks, a loader, then its page', (
      WidgetTester tester,
    ) async {
      final FakeSupport support = FakeSupport();
      await open(tester, '/profile/help', support: support);
      expect(find.text('No questions yet'), findsNothing);
      await tap(tester, find.text('New question'));
      await tap(tester, find.text('Send'));
      expect(find.text('Choose what it is about.'), findsOneWidget);
      expect(find.text('Write 10 to 1000 characters.'), findsOneWidget);
      expect(support.sent, isEmpty);

      await tap(tester, find.byType(DropdownButtonFormField<SupportTopic>));
      await tester.tap(find.text('A trip').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextFormField),
        '  How do I change my trip?  ',
      );
      support.gate = Completer<void>();
      await tester.ensureVisible(find.text('Send'));
      await tester.tap(find.text('Send'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      support.gate!.complete();
      support.gate = null;
      await tester.pumpAndSettle();
      expect(support.sent.single, startsWith('trip|'));
      expect(find.byType(QuestionScreen), findsOneWidget);
      expect(find.byType(NewQuestionScreen), findsNothing);
      expect(find.text('Waiting for our answer'), findsOneWidget);
    });

    testWidgets('a refused question keeps the text and says why', (
      WidgetTester tester,
    ) async {
      final FakeSupport support = FakeSupport()
        ..failNext = const SupportFailure(SupportFailureCode.openLimit);
      await open(tester, '/profile/help/new?topic=safety', support: support);
      await tester.enterText(find.byType(TextFormField), 'A long question');
      await tap(tester, find.text('Send'));
      expect(find.textContaining('3 open questions'), findsOneWidget);
      expect(find.text('A long question'), findsOneWidget);
    });

    testWidgets('from an order: the question names the item', (
      WidgetTester tester,
    ) async {
      final FakeSupport support = FakeSupport();
      await open(tester, '/orders/requests/r1', support: support);
      await tap(tester, find.text('Get help with this order'));
      expect(find.textContaining('About this order:'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField), 'Where is my item?');
      await tap(tester, find.text('Send'));
      expect(support.sent.single, 'order|Where is my item?|r1');
    });

    testWidgets('the answer, a reply, and a closed question', (
      WidgetTester tester,
    ) async {
      final FakeSupport support =
          FakeSupport(<SupportRequest>[
              testQuestion(),
              testQuestion(id: 's2', status: SupportStatus.closed),
              testQuestion(id: 's3', messages: 20),
            ])
            ..messages.add(
              SupportMessage(
                id: 'a',
                fromTeam: true,
                text: 'Open your profile.',
                createdAt: DateTime(2026, 12, 14, 9),
              ),
            );
      await open(tester, '/profile/help/requests/s1', support: support);
      expect(find.text('Bilmarra support'), findsOneWidget);
      expect(find.text('Open your profile.'), findsOneWidget);
      await tap(tester, find.text('Send'));
      expect(find.text('Required'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Thanks');
      await tap(tester, find.text('Send'));
      expect(support.sent, <String>['s1|Thanks']);
      expect(find.text('Thanks'), findsOneWidget);
      GoRouter.of(tester.element(find.byType(QuestionScreen)))
          .go('/profile/help/requests/s2');
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);
      expect(find.textContaining('This question is closed'), findsOneWidget);
      GoRouter.of(tester.element(find.byType(QuestionScreen)))
          .go('/profile/help/requests/s3');
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);
      GoRouter.of(tester.element(find.byType(QuestionScreen)))
          .go('/profile/help/requests/missing');
      await tester.pumpAndSettle();
      expect(find.text('This question is not available.'), findsOneWidget);
    });

    testWidgets('a failed read can be tried again', (
      WidgetTester tester,
    ) async {
      final FakeSupport support = FakeSupport(<SupportRequest>[testQuestion()])
        ..streamErrors = 20;
      await open(tester, '/profile/help/requests/s1', support: support);
      expect(find.text('Try again'), findsOneWidget);
      support.streamErrors = 0;
      await tap(tester, find.text('Try again'));
      expect(find.text('Answered'), findsOneWidget);
    });
  });

  group('suspended', () {
    testWidgets('the banner says why and opens the form; it goes when lifted', (
      WidgetTester tester,
    ) async {
      final FakeProfileRepository profiles = await open(
        tester,
        '/profile',
        suspended: 'scam',
      );
      expect(find.text('Your account is suspended'), findsWidgets);
      expect(find.text('Reason: it looked like a scam.'), findsWidgets);
      await tap(tester, find.text('Write to us'));
      expect(find.byType(NewQuestionScreen), findsOneWidget);
      expect(find.text('My suspension'), findsOneWidget);
      GoRouter.of(tester.element(find.byType(NewQuestionScreen)))
          .go('/profile');
      profiles.suspend('test-user', null);
      await tester.pumpAndSettle();
      expect(find.text('Your account is suspended'), findsNothing);
    });
  });

  group('report a person', () {
    testWidgets('from the profile; the second time says so', (
      WidgetTester tester,
    ) async {
      final FakeReportRepository reports = FakeReportRepository();
      await open(tester, '/travelers/mariam', reports: reports);
      await tap(tester, find.text('Report this person'));
      await tap(tester, find.text('Offensive or abusive'));
      await tap(tester, find.text('Send report'));
      expect(reports.reports, <String>['user/mariam:offensive:']);
      expect(find.textContaining('Report sent'), findsOneWidget);
      reports.failNext = const ReportException(ReportFailure.alreadyReported);
      await tap(tester, find.text('Report this person'));
      await tap(tester, find.text('Something else'));
      await tap(tester, find.text('Send report'));
      expect(find.textContaining('You already reported this.'), findsOneWidget);
    });

    testWidgets('not on your own profile; a closed profile says so', (
      WidgetTester tester,
    ) async {
      await open(tester, '/travelers/test-user');
      expect(find.text('Report this person'), findsNothing);
      GoRouter.of(tester.element(find.byType(TravelerProfileScreen)))
          .go('/travelers/suspended');
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.person_off_outlined), findsOneWidget);
    });
  });

  group('identity check (test version)', () {
    testWidgets('asks, waits, and shows a refusal', (
      WidgetTester tester,
    ) async {
      final FakeIdentity identity = FakeIdentity(
        const IdentityCheck(status: IdentityStatus.rejected, reason: 'unclear'),
      );
      await open(tester, '/profile/account', level: 1, identity: identity);
      expect(find.textContaining('Test version'), findsOneWidget);
      expect(find.textContaining('it was not clear'), findsOneWidget);
      identity.fail = true;
      await tap(tester, find.text('Ask for a check'));
      expect(find.text('Ask for a check'), findsOneWidget);
      identity.fail = false;
      await tap(tester, find.text('Ask for a check'));
      expect(find.textContaining('waiting for our team'), findsOneWidget);
      expect(find.text('Ask for a check'), findsNothing);
    });

    testWidgets('hidden without the test servers and before Level 1', (
      WidgetTester tester,
    ) async {
      await open(tester, '/profile/account', level: 1);
      expect(find.textContaining('Test version'), findsNothing);
    });

    testWidgets('hidden at Level 0', (WidgetTester tester) async {
      await open(tester, '/profile/account', identity: FakeIdentity());
      expect(find.textContaining('Test version'), findsNothing);
    });
  });

  for (final String path in <String>[
    '/profile',
    '/profile/help',
    '/profile/help/new?order=r1',
    '/profile/help/requests/s1',
    '/profile/account',
    '/travelers/mariam',
    '/home',
  ]) {
    testWidgets('$path in Arabic with 200 % text', (WidgetTester tester) async {
      await open(
        tester,
        path,
        localeCode: 'ar',
        textScale: 2,
        level: 1,
        suspended: 'prohibited_items',
        identity: FakeIdentity(
          const IdentityCheck(status: IdentityStatus.revoked),
        ),
        support: FakeSupport(<SupportRequest>[testQuestion()])
          ..messages.add(
            SupportMessage(
              id: 'a',
              fromTeam: true,
              text: 'افتح ملفك الشخصي.',
              createdAt: DateTime(2026, 12, 14, 9),
            ),
          ),
      );
      final Finder list = find.byType(Scrollable).last;
      for (int i = 0; i < 6; i++) {
        await tester.drag(list, const Offset(0, -500), warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      expect(
        Directionality.of(tester.element(find.byType(Scaffold).last)),
        TextDirection.rtl,
      );
    });
  }
}
