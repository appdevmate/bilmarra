import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:bilmarra/features/admin/domain/admin_command.dart';
import 'package:bilmarra/features/admin/domain/admin_failure.dart';
import 'package:bilmarra/features/admin/domain/admin_query.dart';
import 'package:bilmarra/features/admin/presentation/admin_widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_admin.dart';

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// The confirm button of the open dialog.
Finder confirm(String label) => find.descendant(
  of: find.byType(AlertDialog),
  matching: find.widgetWithText(FilledButton, label),
);
Finder action(String label) => find.widgetWithText(ActionButton, label);
Finder get noteField => find.descendant(
  of: find.byType(AlertDialog),
  matching: find.byType(TextFormField),
);

Future<void> choose(WidgetTester tester, String reason) async {
  await tap(tester, find.byType(DropdownButtonFormField<String>));
  await tap(tester, find.text(reason).last);
}

/// Page titles in the ARB files.
final Map<String, Map<String, String>> titles = <String, Map<String, String>>{
  for (final (String path, String key) in <(String, String)>[
    ('overview', 'navOverview'),
    ('settings', 'navSettings'),
    for (final AdminListKind k in AdminListKind.values)
      (k.name, 'nav${k.name[0].toUpperCase()}${k.name.substring(1)}'),
  ])
    path: <String, String>{
      for (final String lang in <String>['ar', 'en'])
        lang:
            (jsonDecode(
                  File('lib/features/admin/l10n/arb/admin_$lang.arb')
                      .readAsStringSync(),
                ) as Map<String, Object?>)[key]!
                as String,
    },
};

void main() {
  group('sign-in', () {
    testWidgets('a guest sees only the sign-in page, then the page asked for', (
      WidgetTester tester,
    ) async {
      final FakeAdmin admin = FakeAdmin();
      final GoRouter router = await pumpAdmin(
        tester,
        admin: admin,
        auth: FakeAdminAuth(admin: null),
        location: '/users/t1',
      );
      expect(find.text('Sign in to the dashboard'), findsOneWidget);
      expect(admin.pages, isEmpty);
      expect(admin.queries, isEmpty);

      await tap(tester, find.text('Sign in'));
      expect(find.text('Required'), findsNWidgets(2));
      await tester.enterText(find.byType(TextFormField).first, 'a@b.qa');
      await tester.enterText(find.byType(TextFormField).last, 'secret');
      await tap(tester, find.text('Sign in'));
      expect(router.state.uri.path, '/users/t1');
      expect(find.text('Khalid'), findsOneWidget);
    });

    testWidgets('no admin right, wrong password, too many tries', (
      WidgetTester tester,
    ) async {
      final FakeAdminAuth auth = FakeAdminAuth(admin: null);
      await pumpAdmin(tester, auth: auth);
      await tester.enterText(find.byType(TextFormField).first, 'a@b.qa');
      await tester.enterText(find.byType(TextFormField).last, 'secret');
      for (final (AdminFailureCode code, String text)
          in <(AdminFailureCode, String)>[
            (
              AdminFailureCode.noAccess,
              'This account cannot use the dashboard.',
            ),
            (AdminFailureCode.wrongPassword, 'The email or password is wrong.'),
            (
              AdminFailureCode.tooManyTries,
              'Too many tries. Please wait and try again.',
            ),
          ]) {
        auth.failure = AdminFailure(code);
        await tap(tester, find.text('Sign in'));
        expect(find.text(text), findsOneWidget);
      }
    });

    testWidgets('signing out closes every page', (WidgetTester tester) async {
      await pumpAdmin(tester, location: '/users/t1');
      await tap(tester, find.text('Sign out'));
      expect(find.text('Sign in to the dashboard'), findsOneWidget);
      expect(find.text('Khalid'), findsNothing);
    });

    testWidgets('an outside address is never opened after sign-in', (
      WidgetTester tester,
    ) async {
      final GoRouter router = await pumpAdmin(tester);
      router.go('/sign-in?from=//evil.example');
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/overview');
    });
  });

  group('overview', () {
    testWidgets('shows what waits and the numbers, and opens a queue', (
      WidgetTester tester,
    ) async {
      final FakeAdmin admin = FakeAdmin();
      final GoRouter router = await pumpAdmin(tester, admin: admin);
      expect(find.text('1,234'), findsOneWidget);
      expect(find.text('Nothing is waiting'), findsNWidgets(2));
      expect(find.text('21 in total'), findsOneWidget);
      await tap(tester, find.text('Show as a table'));
      expect(find.text('Dec 21, 2026'), findsOneWidget);
      await tap(tester, find.text('Problems').last);
      expect(router.state.uri.path, '/problems');
      expect(admin.queries.last.status, 'open');
    });

    testWidgets('90 days shows weeks', (WidgetTester tester) async {
      await pumpAdmin(tester);
      expect(find.text('New users per day'), findsOneWidget);
      await tap(tester, find.text('90 days'));
      expect(find.text('New users per week'), findsOneWidget);
    });

    testWidgets('an error has "Try again"', (WidgetTester tester) async {
      final FakeAdmin admin = FakeAdmin()
        ..readFailure = const AdminFailure(AdminFailureCode.network);
      await pumpAdmin(tester, admin: admin);
      expect(find.text('No connection to the servers.'), findsOneWidget);
      admin.readFailure = null;
      await tap(tester, find.text('Try again'));
      expect(find.text('1,234'), findsOneWidget);
    });
  });

  // Every page in both languages, on a PC and on a narrow tablet. A layout
  // that overflows fails the test by itself.
  const List<String> all = <String>[
    '/overview',
    '/signals',
    '/reports',
    '/reports/r1',
    '/problems',
    '/problems/p1',
    '/users',
    '/users/t1',
    '/trips',
    '/trips/trip1',
    '/requests',
    '/requests/o1',
    '/support',
    '/support/s1',
    '/identity',
    '/identity/c1',
    '/settings',
    '/log',
  ];
  for (final (String locale, Size size, bool dark) in <(String, Size, bool)>[
    ('en', const Size(1360, 2400), false),
    ('ar', const Size(1360, 2400), true),
    ('en', const Size(600, 900), true),
    ('ar', const Size(600, 900), false),
  ]) {
    testWidgets('every page: $locale, ${size.width.toInt()} wide', (
      WidgetTester tester,
    ) async {
      final GoRouter router = await pumpAdmin(
        tester,
        locale: locale,
        size: size,
        dark: dark,
      );
      for (final String page in all) {
        router.go(page);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: page);
        expect(find.byIcon(Icons.error_outline), findsNothing, reason: page);
        expect(find.byIcon(Icons.refresh), findsOneWidget, reason: page);
        expect(
          Directionality.of(tester.element(find.byIcon(Icons.refresh))),
          locale == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        );
        final Finder title = find.descendant(
          of: find.byType(ListView).last,
          matching: find.text(titles[page.split('/')[1]]![locale]!),
        );
        if (page.split('/').length == 2) expect(title, findsWidgets);
      }
    });
  }

  testWidgets('a narrow page keeps the menu in a drawer', (
    WidgetTester tester,
  ) async {
    final GoRouter router = await pumpAdmin(tester, size: const Size(800, 900));
    expect(find.text('Activity log'), findsNothing);
    await tap(tester, find.byIcon(Icons.menu));
    await tap(tester, find.text('Activity log'));
    expect(router.state.uri.path, '/log');
    expect(find.byType(Drawer), findsNothing);
    // The person of this entry has no account any more.
    expect(find.textContaining('Deleted account'), findsOneWidget);
    expect(find.textContaining('Note: \u2068Two reports'), findsOneWidget);
  });

  testWidgets('an unknown address has a way back', (WidgetTester tester) async {
    final GoRouter router = await pumpAdmin(tester, location: '/nothing');
    expect(find.text('This page does not exist.'), findsOneWidget);
    await tap(tester, find.text('Overview'));
    expect(router.state.uri.path, '/overview');
  });

  group('To check (Phase 10, D2)', () {
    testWidgets('says why, opens the person, and Looked at needs a note', (
      WidgetTester tester,
    ) async {
      final FakeAdmin admin = FakeAdmin();
      final GoRouter router = await pumpAdmin(tester, admin: admin);
      await tap(tester, find.text('To check').last);
      expect(router.state.uri.path, '/signals');
      expect(admin.queries.last.status, 'open');
      expect(find.textContaining('Facts, not proof.'), findsOneWidget);
      expect(
        find.textContaining('3 different people reported this person'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Cancelled 5 of 6 ended orders'),
        findsOneWidget,
      );
      await tap(tester, find.text('Khalid'));
      expect(router.state.uri.path, '/users/t1');
      await tap(tester, action('Looked at'));
      await tap(tester, confirm('Looked at'));
      expect(admin.commands, isEmpty);
      await tester.enterText(noteField, 'They know each other');
      await tap(tester, confirm('Looked at'));
      expect(admin.commands.single.function, 'lookedAtSignal');
      expect(admin.commands.single.data, <String, Object?>{
        'uid': 't1',
        'note': 'They know each other',
      });
    });

    testWidgets('after Looked at: the date, and no button', (
      WidgetTester tester,
    ) async {
      final int at = DateTime.utc(2027, 1, 5, 9).millisecondsSinceEpoch;
      final FakeAdmin admin = FakeAdmin()
        ..change = <String, Object?>{'signalStatus': 'looked', 'lookedAt': at};
      await pumpAdmin(tester, admin: admin, location: '/users/t1');
      expect(find.textContaining('Looked at on'), findsOneWidget);
      expect(action('Looked at'), findsNothing);
      expect(find.textContaining('since you last looked'), findsNothing);
    });

    testWidgets('open again: counted since the last look', (
      WidgetTester tester,
    ) async {
      final int at = DateTime.utc(2027, 1, 5, 9).millisecondsSinceEpoch;
      await pumpAdmin(
        tester,
        admin: FakeAdmin()..change = <String, Object?>{'lookedAt': at},
        location: '/users/t1',
      );
      expect(find.textContaining('since you last looked'), findsOneWidget);
      expect(action('Looked at'), findsOneWidget);
    });

    testWidgets('a person without signals has no such section', (
      WidgetTester tester,
    ) async {
      await pumpAdmin(
        tester,
        admin: FakeAdmin()..change = <String, Object?>{'signals': <Object?>[]},
        location: '/users/t1',
      );
      expect(action('Looked at'), findsNothing);
      expect(find.text('Khalid'), findsOneWidget);
    });

    testWidgets('a report that waits too long is marked', (
      WidgetTester tester,
    ) async {
      await pumpAdmin(
        tester,
        admin: FakeAdmin()..changeRow = <String, Object?>{'late': true},
        location: '/reports',
      );
      expect(find.textContaining('Open for more than 90 days'), findsOneWidget);
    });
  });

  group('lists', () {
    testWidgets('filter by status; empty; load more', (
      WidgetTester tester,
    ) async {
      final FakeAdmin admin = FakeAdmin()..secondPage = true;
      await pumpAdmin(tester, admin: admin, location: '/requests');
      expect(find.text('Coffee'), findsOneWidget);
      await tap(tester, find.text('Load more'));
      expect(find.text('Tea'), findsOneWidget);
      expect(find.text('Load more'), findsNothing);

      await tap(tester, find.byType(DropdownMenu<String?>));
      await tap(tester, find.text('Cancelled').last);
      expect(admin.queries.last.status, 'cancelled');
      expect(find.text('Nothing here'), findsOneWidget);
    });

    testWidgets('loaded pages are still there after another page', (
      WidgetTester tester,
    ) async {
      final FakeAdmin admin = FakeAdmin()..secondPage = true;
      final GoRouter router = await pumpAdmin(
        tester,
        admin: admin,
        location: '/requests',
      );
      await tap(tester, find.text('Load more'));
      router.go('/users');
      await tester.pumpAndSettle();
      expect(find.text('Tea'), findsNothing);
      router.go('/requests');
      await tester.pumpAndSettle();
      expect(find.text('Tea'), findsOneWidget);
      expect(find.text('Load more'), findsNothing);
    });

    testWidgets('a search is not in the address', (WidgetTester tester) async {
      final FakeAdmin admin = FakeAdmin();
      final GoRouter router = await pumpAdmin(
        tester,
        admin: admin,
        location: '/users',
      );
      await tester.enterText(find.byType(TextField), 'khalid@example.com');
      await tap(tester, find.byIcon(Icons.search));
      expect(admin.queries.last.search, 'khalid@example.com');
      expect('${router.state.uri}', '/users');
      await tap(tester, find.byIcon(Icons.close));
      expect(admin.queries.last.search, isNull);
    });

    testWidgets('one person: requests as traveler, then the filter goes', (
      WidgetTester tester,
    ) async {
      final FakeAdmin admin = FakeAdmin();
      await pumpAdmin(tester, admin: admin, location: '/users/t1');
      await tap(tester, find.widgetWithText(TextButton, 'As traveler'));
      expect(admin.queries.last.kind, AdminListKind.requests);
      expect(admin.queries.last.userId, 't1');
      expect(admin.queries.last.status, 'travelerId');
      expect(find.text('Only about: \u2068Khalid\u2069'), findsOneWidget);
      await tap(tester, find.byTooltip('Remove filter'));
      expect(admin.queries.last.userId, isNull);
      expect(admin.queries.last.status, isNull);
    });
  });

  group('the way back', () {
    testWidgets('filters stay in the address and after a page', (
      WidgetTester tester,
    ) async {
      final FakeAdmin admin = FakeAdmin();
      final GoRouter router = await pumpAdmin(
        tester,
        admin: admin,
        location: '/reports?from=2026-12-01&to=2026-12-05',
      );
      expect(admin.queries.last.status, 'open');
      // Midnight in Qatar is 21:00 UTC. The last day is included.
      expect(
        admin.queries.last.from,
        DateTime.utc(2026, 11, 30, 21).millisecondsSinceEpoch,
      );
      expect(
        admin.queries.last.to,
        DateTime.utc(2026, 12, 5, 21).millisecondsSinceEpoch,
      );
      await tap(tester, find.byType(DropdownMenu<String?>));
      await tap(tester, find.text('All').last);
      expect(admin.queries.last.status, isNull);
      expect(admin.queries.last.from, isNotNull);

      await tap(tester, find.text('Person · Scam'));
      expect(router.state.uri.path, '/reports/r1');
      final int asked = admin.queries.length;
      await tap(tester, find.byTooltip('Back'));
      expect(router.state.uri.queryParameters, <String, String>{
        'status': 'all',
        'from': '2026-12-01',
        'to': '2026-12-05',
      });
      expect(admin.queries.length, asked + 1);
      expect(admin.queries.last.status, isNull);
      await tap(tester, find.byTooltip('Clear dates'));
      expect(admin.queries.last.from, isNull);
    });

    testWidgets('a search is not asked again; the menu starts fresh', (
      WidgetTester tester,
    ) async {
      final FakeAdmin admin = FakeAdmin();
      final GoRouter router = await pumpAdmin(
        tester,
        admin: admin,
        location: '/users',
      );
      await tester.enterText(find.byType(TextField), 'khalid@example.com');
      await tap(tester, find.byIcon(Icons.search));
      final int asked = admin.queries.length;
      await tap(tester, find.text('Khalid'));
      await tap(tester, find.byTooltip('Back'));
      expect('${router.state.uri}', '/users');
      expect(find.text('khalid@example.com'), findsOneWidget);
      expect(admin.queries.length, asked);
      await tap(tester, find.text('Users').first);
      expect(admin.queries.last.search, isNull);
      expect(find.text('khalid@example.com'), findsNothing);
    });

    testWidgets('page to page, then a direct link', (
      WidgetTester tester,
    ) async {
      final GoRouter router = await pumpAdmin(tester, location: '/problems/p1');
      await tap(tester, action('Open the request'));
      await tap(tester, action('Open the trip'));
      for (final String path in <String>['/requests/o1', '/problems/p1']) {
        await tap(tester, find.byTooltip('Back'));
        expect(router.state.uri.path, path);
      }
      await tap(tester, find.text('Sign out'));
      router.go('/sign-in?from=/trips/trip1');
      await tester.enterText(find.byType(TextFormField).first, 'a@b.qa');
      await tester.enterText(find.byType(TextFormField).last, 'secret');
      await tap(tester, find.text('Sign in'));
      expect(router.state.uri.path, '/trips/trip1');
      await tap(tester, find.byTooltip('Back'));
      expect(router.state.uri.path, '/trips');
    });
  });

  testWidgets('signing out asks the server nothing more', (
    WidgetTester tester,
  ) async {
    final FakeAdmin admin = FakeAdmin();
    final FakeAdminAuth auth = FakeAdminAuth()
      ..onSignOut = () =>
          admin.readFailure = const AdminFailure(AdminFailureCode.sessionEnded);
    await pumpAdmin(tester, admin: admin, auth: auth, location: '/reports');
    final int asked = admin.queries.length;
    await tap(tester, find.text('Sign out'));
    expect(admin.queries.length, asked);
    expect(find.text('Sign in to the dashboard'), findsOneWidget);
    expect(find.text('Please sign in again.'), findsNothing);
    // The sign-in page says too that these are test servers.
    expect(find.textContaining('Test servers'), findsOneWidget);
  });

  group('what the lists and pages show', () {
    testWidgets('a row about the own account opens nothing', (
      WidgetTester tester,
    ) async {
      final FakeAdmin admin = FakeAdmin()
        ..changeRow = <String, Object?>{'id': null, 'own': true};
      for (final String list in <String>['/reports', '/log']) {
        final GoRouter router = await pumpAdmin(
          tester,
          admin: admin,
          location: list,
        );
        await tap(tester, find.textContaining('About your own account'));
        expect(router.state.uri.path, list);
      }
    });

    testWidgets('a log entry says what it is about and opens it', (
      WidgetTester tester,
    ) async {
      final FakeAdmin admin = FakeAdmin()
        ..changeRow = <String, Object?>{
          'action': 'resolve_dispute',
          'target': 'orders/o1',
          'targetUids': <Object?>['c1', 't1'],
          'before': 'disputed',
          'after': 'admin_completed',
          'reason': null,
        };
      final GoRouter router = await pumpAdmin(
        tester,
        admin: admin,
        location: '/log',
      );
      expect(find.textContaining('On: Request'), findsOneWidget);
      expect(
        find.textContaining('\u2068سارة\u2069\n\u2068Khalid\u2069'),
        findsOneWidget,
      );
      expect(
        find.textContaining('On hold → Decided: completed'),
        findsOneWidget,
      );
      await tap(tester, find.text('Problem decided'));
      expect(router.state.uri.path, '/requests/o1');
    });

    testWidgets('log words are in the language of the page', (
      WidgetTester tester,
    ) async {
      final FakeAdmin admin = FakeAdmin()
        ..changeRow = <String, Object?>{
          'before': 'pending, level 1',
          'after': 'refuse: +1 -0',
        };
      await pumpAdmin(tester, admin: admin, location: '/log', locale: 'ar');
      expect(find.textContaining('ينتظر, مستوى 1'), findsOneWidget);
      expect(find.textContaining('قائمة الرفض: +1 -0'), findsOneWidget);
    });

    testWidgets('a report by the word list, about a deleted account', (
      WidgetTester tester,
    ) async {
      final FakeAdmin admin = FakeAdmin()
        ..change = <String, Object?>{
          'source': 'system',
          'words': <Object?>['knife'],
          'reporter': null,
          'reported': person('gone', '', deleted: true),
          'differentReporters': 0,
          'reporterCreatedAt': <Object?>[],
          'evidence': <Object?>[
            <String, Object?>{'text': 'A knife', 'photo': null},
            <String, Object?>{
              'text': null,
              'scores': <String, Object?>{'overall': 1},
            },
          ],
        };
      final GoRouter router = await pumpAdmin(
        tester,
        admin: admin,
        location: '/reports/r1',
      );
      expect(find.textContaining('Words found: knife'), findsOneWidget);
      expect(find.text('Nobody reported them'), findsOneWidget);
      expect(find.text('Reported by'), findsNothing);
      expect(find.text('A knife'), findsOneWidget);
      expect(find.text('Overall: 1'), findsOneWidget);
      await tap(tester, find.text('Deleted account'));
      expect(router.state.uri.path, '/reports/r1');
    });

    testWidgets('the chat kept when an account was deleted', (
      WidgetTester tester,
    ) async {
      final FakeAdmin admin = FakeAdmin()
        ..change = <String, Object?>{
          'evidenceAtDeletion': <Object?>[
            <String, Object?>{'senderId': 'c1', 'text': 'Bye', 'photo': 3},
          ],
        };
      await pumpAdmin(tester, admin: admin, location: '/problems/p1');
      expect(find.text('Chat when the account was deleted'), findsOneWidget);
      expect(find.text('Bye'), findsOneWidget);
      await tap(tester, action('Show photo').at(1));
      expect(admin.privateLooks, <String>['problem_at_deletion/p1/3']);
    });

    testWidgets('all 11 facts of a person', (WidgetTester tester) async {
      await pumpAdmin(tester, location: '/users/t1');
      for (int i = 101; i <= 111; i++) {
        expect(find.text('$i'), findsOneWidget);
      }
    });

    testWidgets('a trip, a review and an account have their own words', (
      WidgetTester tester,
    ) async {
      final GoRouter router = await pumpAdmin(
        tester,
        locale: 'ar',
        location: '/trips/trip1',
      );
      expect(find.text('منشورة'), findsOneWidget);
      router.go('/users/t1');
      await tester.pumpAndSettle();
      expect(find.text('نشط'), findsOneWidget);
    });

    testWidgets('times are Qatar times on every PC', (
      WidgetTester tester,
    ) async {
      await pumpAdmin(tester, location: '/log');
      // 22:30 UTC on 14 Dec.
      expect(find.textContaining('Dec 15, 2026 1:30'), findsOneWidget);
    });
  });

  group('actions', () {
    testWidgets('suspend: needs a reason and a note, shows a loader', (
      WidgetTester tester,
    ) async {
      final FakeAdmin admin = FakeAdmin();
      await pumpAdmin(tester, admin: admin, location: '/users/t1');
      await tap(tester, action('Suspend'));
      await tap(tester, confirm('Suspend'));
      expect(find.text('Choose a reason.'), findsOneWidget);
      expect(find.text('Write 5 to 500 characters.'), findsOneWidget);
      expect(admin.commands, isEmpty);

      await choose(tester, 'Scam');
      await tester.enterText(noteField, '  Two reports ');
      admin.gate = Completer<void>();
      final int loaded = admin.pages.length;
      await tester.tap(confirm('Suspend'));
      await tester.pump();
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );
      admin.gate!.complete();
      await tester.pumpAndSettle();
      expect(admin.commands.single.function, 'setSuspension');
      expect(admin.commands.single.data, <String, Object?>{
        'uid': 't1',
        'suspended': true,
        'reason': 'scam',
        'note': 'Two reports',
      });
      expect(find.text('Done. It is in the log.'), findsOneWidget);
      expect(admin.pages.length, loaded + 1);
    });

    testWidgets('a suspended person can be let in again', (
      WidgetTester tester,
    ) async {
      final FakeAdmin admin = FakeAdmin()
        ..change = <String, Object?>{
          'suspended': true,
          'suspensionReason': 'scam',
          'cleanupDone': false,
        };
      await pumpAdmin(tester, admin: admin, location: '/users/t1');
      expect(find.text('Suspended: Scam'), findsOneWidget);
      expect(find.textContaining('Refresh in a moment'), findsOneWidget);
      expect(action('Suspend'), findsNothing);
      await tap(tester, action('Lift the suspension'));
      await tester.enterText(noteField, 'It was a mistake');
      await tap(tester, confirm('Lift the suspension'));
      expect(admin.commands.single.data['suspended'], false);
    });

    testWidgets('an error stays in the dialog and nothing is lost', (
      WidgetTester tester,
    ) async {
      final FakeAdmin admin = FakeAdmin()
        ..runFailure = const AdminFailure(AdminFailureCode.purchased);
      await pumpAdmin(tester, admin: admin, location: '/trips/trip1');
      await tap(tester, action('Remove this trip'));
      await choose(tester, 'Scam');
      await tap(tester, confirm('Remove this trip'));
      expect(
        find.textContaining('An item was already bought on this trip'),
        findsOneWidget,
      );
      admin.runFailure = null;
      await tap(tester, confirm('Remove this trip'));
      expect(admin.commands.single.function, 'adminCancelTrip');
      expect(admin.commands.single.data['reason'], 'scam');
    });

    testWidgets('a problem: two buttons, or one when the order ended', (
      WidgetTester tester,
    ) async {
      final FakeAdmin admin = FakeAdmin();
      final GoRouter router = await pumpAdmin(
        tester,
        admin: admin,
        location: '/problems/p1',
      );
      expect(find.text('It is tea'), findsOneWidget);
      expect(find.text('Nothing written yet'), findsOneWidget);
      expect(action('Close the problem'), findsNothing);
      await tap(tester, action('Cancel the order'));
      expect(find.textContaining('You cannot change this'), findsWidgets);
      await tester.enterText(noteField, 'Both agree');
      await tap(tester, confirm('Cancel the order'));
      expect(admin.commands.single.data, <String, Object?>{
        'orderId': 'o1',
        'disputeId': 'p1',
        'result': 'cancelled',
        'note': 'Both agree',
      });

      admin.change = <String, Object?>{'orderStatus': 'expired'};
      router.go('/problems/p2');
      await tester.pumpAndSettle();
      expect(action('Finish the order as completed'), findsNothing);
      await tap(tester, action('Close the problem'));
      await tester.enterText(noteField, 'Already ended');
      await tap(tester, confirm('Close the problem'));
      expect(admin.commands.last.data['result'], 'cancelled');
    });

    testWidgets('a decided problem has no buttons', (
      WidgetTester tester,
    ) async {
      await pumpAdmin(
        tester,
        admin: FakeAdmin()
          ..change = <String, Object?>{
            'status': 'resolved',
            'resolution': 'admin_completed',
          },
        location: '/problems/p1',
      );
      expect(find.text('Decided: completed'), findsOneWidget);
      expect(action('Finish the order as completed'), findsNothing);
    });

    testWidgets('a report of a review: hide it, then dismiss the report', (
      WidgetTester tester,
    ) async {
      final FakeAdmin admin = FakeAdmin()
        ..change = <String, Object?>{
          'targetType': 'review',
          'targetId': 'rev1',
          'reviewState': 'published',
        };
      await pumpAdmin(tester, admin: admin, location: '/reports/r1');
      expect(action('Open what was reported'), findsNothing);
      await tap(tester, action('Hide the review'));
      await choose(tester, 'Offensive');
      await tap(tester, confirm('Hide the review'));
      expect(admin.commands.single.data['hide'], true);
      await tap(tester, action('Dismiss'));
      await tester.enterText(noteField, 'Not a problem');
      await tap(tester, confirm('Dismiss'));
      expect(admin.commands.last.data['decision'], 'dismissed');
    });

    testWidgets('an order after purchase cannot be cancelled by hand', (
      WidgetTester tester,
    ) async {
      final FakeAdmin admin = FakeAdmin();
      final GoRouter router = await pumpAdmin(
        tester,
        admin: admin,
        location: '/requests/o1',
      );
      expect(action('Cancel this request'), findsOneWidget);
      admin.change = <String, Object?>{'orderStatus': 'item_purchased'};
      router.go('/requests/o2');
      await tester.pumpAndSettle();
      expect(action('Cancel this request'), findsNothing);
    });

    testWidgets('support: an empty answer is not sent; then answer and close', (
      WidgetTester tester,
    ) async {
      final FakeAdmin admin = FakeAdmin();
      await pumpAdmin(tester, admin: admin, location: '/support/s1');
      await tap(tester, action('Send'));
      expect(find.text('Required'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Open Profile.');
      await tap(tester, action('Send'));
      expect(admin.commands.single.data, <String, Object?>{
        'supportId': 's1',
        'text': 'Open Profile.',
      });
      await tap(tester, action('Close the question'));
      await tap(tester, confirm('Close the question'));
      expect(admin.commands.last.function, 'closeSupport');
    });

    testWidgets('identity check: marked as a test; approve or not', (
      WidgetTester tester,
    ) async {
      final FakeAdmin admin = FakeAdmin();
      await pumpAdmin(tester, admin: admin, location: '/identity/c1');
      expect(find.textContaining('Test version'), findsOneWidget);
      await tap(tester, action('Do not accept'));
      await choose(tester, 'Not clear');
      await tap(tester, confirm('Do not accept'));
      expect(admin.commands.single.data, <String, Object?>{
        'uid': 'c1',
        'decision': 'reject',
        'reason': 'unclear',
        'note': null,
      });
      await tap(tester, action('Approve'));
      await tap(tester, confirm('Approve'));
      expect(admin.commands.last.data.containsKey('reason'), false);
    });

    testWidgets('settings: words and the invite switch', (
      WidgetTester tester,
    ) async {
      final FakeAdmin admin = FakeAdmin();
      await pumpAdmin(tester, admin: admin, location: '/settings');
      await tester.enterText(find.byType(TextField).first, 'drugs\nx');
      await tap(tester, action('Save'));
      expect(find.textContaining('Line 2: write 2 to 40'), findsOneWidget);
      expect(admin.commands, isEmpty);
      await tester.enterText(find.byType(TextField).first, 'drugs\nمخدرات\n');
      await tap(tester, action('Save'));
      expect(admin.commands.single.data, <String, Object?>{
        'refuse': <String>['drugs', 'مخدرات'],
        'check': <String>['alcohol'],
      });
      await tap(tester, find.byType(Switch).first);
      expect(admin.commands.last.data, <String, Object?>{
        'referralEnabled': false,
      });
      expect(find.text('Saved'), findsWidgets);
      expect(find.text('Terms of use'), findsOneWidget);
      expect(find.text('Off'), findsNWidgets(2));
    });

    testWidgets('settings: the block on a phone or email (Phase 10)', (
      WidgetTester tester,
    ) async {
      final FakeAdmin admin = FakeAdmin();
      await pumpAdmin(tester, admin: admin, location: '/settings');
      final Finder contact = find.widgetWithText(
        TextField,
        'Phone number or email',
      );
      await tester.enterText(contact, '123');
      await tap(tester, action('Take the block off'));
      expect(find.textContaining('Write a phone number'), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);

      await tester.enterText(contact, ' 5512 3456 ');
      await tap(tester, action('Take the block off'));
      await tap(tester, confirm('Take the block off'));
      expect(find.text('Write 5 to 500 characters.'), findsOneWidget);
      expect(admin.commands, isEmpty);
      await tester.enterText(noteField, 'The number has a new owner');
      admin.runFailure = const AdminFailure(AdminFailureCode.noBlock);
      await tap(tester, confirm('Take the block off'));
      expect(
        find.text('There is no block for this phone number or email.'),
        findsOneWidget,
      );
      admin.runFailure = null;
      await tap(tester, confirm('Take the block off'));
      expect(admin.commands.last.function, 'removeRejoinBlock');
      expect(admin.commands.last.data, <String, Object?>{
        'contact': '5512 3456',
        'all': false,
        'note': 'The number has a new owner',
      });
      expect(find.byType(AlertDialog), findsNothing);

      // A wrong suspension: everything of this person, and the help says so.
      await tap(tester, find.byType(SwitchListTile).last);
      await tap(tester, action('Take the block off'));
      expect(find.textContaining('Google or Apple account'), findsOneWidget);
      await tester.enterText(noteField, 'The suspension was wrong');
      await tap(tester, confirm('Take the block off'));
      expect(admin.commands.last.data['all'], isTrue);
    });

    testWidgets('a question of someone without a profile (Phase 10)', (
      WidgetTester tester,
    ) async {
      final FakeAdmin admin = FakeAdmin()
        ..change = <String, Object?>{'person': person('c1', '', deleted: true)};
      await pumpAdmin(tester, admin: admin, location: '/support/s1');
      expect(find.textContaining('has no profile'), findsOneWidget);
      expect(admin.privateLooks, isEmpty);
      await tap(tester, action('Show email and phone'));
      expect(admin.privateLooks, <String>['contact/c1']);
    });
  });

  group('private data', () {
    testWidgets('email and photos load only after a tap', (
      WidgetTester tester,
    ) async {
      final FakeAdmin admin = FakeAdmin();
      final GoRouter router = await pumpAdmin(
        tester,
        admin: admin,
        location: '/users/t1',
      );
      expect(admin.privateLooks, isEmpty);
      expect(find.text('khalid@example.com'), findsNothing);
      await tap(tester, action('Show email and phone'));
      expect(find.text('khalid@example.com'), findsOneWidget);
      expect(find.text('Not added'), findsOneWidget);

      router.go('/reports/r1');
      await tester.pumpAndSettle();
      expect(find.text('Shared a phone number (not copied)'), findsOneWidget);
      await tap(tester, action('Show photo'));
      expect(admin.privateLooks, <String>['contact/t1', 'report/r1/1']);
      expect(find.byType(Image), findsOneWidget);
    });

    testWidgets('own content is refused with a clear text', (
      WidgetTester tester,
    ) async {
      await pumpAdmin(
        tester,
        admin: FakeAdmin()
          ..readFailure = const AdminFailure(AdminFailureCode.own),
        location: '/requests/o1',
      );
      expect(find.textContaining('your own account'), findsOneWidget);
    });
  });

  test('the texts of a command never carry an empty reason', () {
    expect(
      AdminCommand.liftSuspension('u', note: 'ok').data.containsKey('reason'),
      false,
    );
  });
}
