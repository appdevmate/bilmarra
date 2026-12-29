import 'dart:convert';
import 'dart:io';

import 'package:bilmarra/features/admin/domain/admin_command.dart';
import 'package:bilmarra/features/admin/domain/admin_data.dart';
import 'package:bilmarra/features/admin/domain/admin_failure.dart';
import 'package:bilmarra/features/admin/domain/admin_query.dart';
import 'package:bilmarra/features/admin/presentation/new_users_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:bilmarra/features/admin/application/admin_providers.dart';
import 'package:bilmarra/features/admin/data/admin_repository.dart';
import 'package:bilmarra/features/admin/presentation/admin_routes.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_admin.dart';

/// The words of a constant list in a TypeScript file.
List<String> list(String source, String name) {
  final RegExpMatch m = RegExp('$name(?:: [^=]*)? ?[=:] \\[([^\\]]*)\\]')
      .firstMatch(source)!;
  return RegExp('"([a-z_]+)"')
      .allMatches(m.group(1)!)
      .map((RegExpMatch q) => q.group(1)!)
      .toList();
}

void main() {
  test('AdminData reads wrong or missing fields as empty', () {
    final AdminData d = AdminData.from(<Object?, Object?>{
      'name': 5,
      'empty': '',
      'n': '7',
      'at': 1000,
      'rows': <Object?>[
        <Object?, Object?>{'id': 'a'},
        'x',
      ],
    });
    expect(d.text('name'), isNull);
    expect(d.text('empty'), isNull);
    expect(d.count('n'), 0);
    expect(d.number('missing'), isNull);
    expect(d.time('at'), DateTime.utc(1970, 1, 1, 3, 0, 1));
    expect(d.time('name'), DateTime.utc(1970, 1, 1, 3, 0, 0, 5));
    expect(d.list('rows').first.text('id'), 'a');
    expect(d.list('rows').last.text('id'), isNull);
    expect(d.child('rows'), isNull);
    expect(AdminData.from(null).flag('x'), false);
  });

  test('every error of the functions has its group', () {
    AdminFailureCode code(String c, String m) => mapAdminError(c, m).code;
    expect(code('permission-denied', 'own-content'), AdminFailureCode.own);
    expect(code('permission-denied', 'admin-only'), AdminFailureCode.noAccess);
    expect(
      code('unauthenticated', 'sign-in-again'),
      AdminFailureCode.sessionEnded,
    );
    expect(
      code('failed-precondition', 'already-decided'),
      AdminFailureCode.decided,
    );
    expect(
      code('failed-precondition', 'has-purchased-orders'),
      AdminFailureCode.purchased,
    );
    expect(code('not-found', 'trip-not-found'), AdminFailureCode.gone);
    // The callable itself is missing: not "this does not exist any more".
    expect(code('not-found', 'NOT_FOUND'), AdminFailureCode.unknown);
    expect(code('unavailable', ''), AdminFailureCode.network);
    expect(code('internal', 'INTERNAL'), AdminFailureCode.unknown);
    // The browser has no connection.
    expect(code('internal', 'internal'), AdminFailureCode.network);
    // The Firebase SDK in a browser adds the HTTP status.
    expect(code('internal', 'internal [0]'), AdminFailureCode.network);
    expect(code('internal', 'INTERNAL [500]'), AdminFailureCode.unknown);
    expect(
      code('permission-denied', 'own-content [403]'),
      AdminFailureCode.own,
    );
    expect(code('not-found', 'trip-not-found [404]'), AdminFailureCode.gone);
  });

  test('blocked words: trimmed, once, with limits', () {
    expect(AdminRules.parseWords(' drugs \n\ndrugs\nمخدرات'), <String>[
      'drugs',
      'مخدرات',
    ]);
    expect(AdminRules.parseWords(''), isEmpty);
    expect(AdminRules.parseWords('a'), isNull);
    expect(AdminRules.badWordLine('drugs\n\n5\nx'), 3);
    expect(AdminRules.badWordLine('drugs\n'), isNull);
    expect(AdminRules.parseWords('1234'), isNull);
    expect(AdminRules.parseWords('x' * 41), isNull);
    expect(
      AdminRules.parseWords(
        List<String>.generate(501, (int i) => 'w$i').join('\n'),
      ),
      isNull,
    );
  });

  test('the top of the chart is round and even', () {
    expect(axisTop(0), 2);
    expect(axisTop(2), 2);
    expect(axisTop(3), 4);
    expect(axisTop(9), 10);
    expect(axisTop(11), 20);
    expect(axisTop(41), 60);
    expect(axisTop(250), 400);
    for (int i = 0; i < 2000; i++) {
      expect(axisTop(i), greaterThanOrEqualTo(i));
      expect(axisTop(i).isEven, true);
    }
  });

  // The lists here must be the ones of the functions: a value that the
  // server does not know is refused there.
  test('reasons, statuses and limits are the ones of the functions', () {
    final String config = File('functions/src/config.ts').readAsStringSync();
    final String read = File('functions/src/admin_read.ts').readAsStringSync();
    expect(AdminRules.suspendReasons, list(config, 'SUSPEND_REASONS'));
    expect(AdminRules.removalReasons, list(config, 'REMOVAL_REASONS'));
    expect(AdminRules.identityReasons, list(config, 'IDENTITY_REJECT_REASONS'));
    expect(<String>{
      ...AdminRules.hideReviewReasons,
      ...AdminRules.showReviewReasons,
    }, list(config, 'REVIEW_MODERATION_REASONS').toSet());
    expect(
      AdminListKind.requests.statuses.toSet(),
      containsAll(<String>[
        ...list(config, 'OPEN_REQUEST_STATUSES'),
        ...list(read, 'ORDER_FILTERS'),
      ]),
    );
    // Each list of the server, in the order of LISTS there.
    for (final AdminListKind k in AdminListKind.values) {
      if (k == AdminListKind.users || k == AdminListKind.requests) continue;
      final String spec = read.substring(read.indexOf('\n  ${k.name}: {'));
      final String statuses = RegExp(r'statuses: \[([^\]]*)\]')
          .firstMatch(spec)![1]!;
      expect(k.statuses, <String>[
        for (final RegExpMatch m in RegExp('"(\\w+)"').allMatches(statuses))
          m[1]!,
      ], reason: k.name);
    }
    expect(config, contains('maxWords: 500, min: 2, max: 40'));
  });

  test('every status, reason and action has a text in both languages', () {
    final String config = File('functions/src/config.ts').readAsStringSync();
    final String functions = Directory('functions/src')
        .listSync(recursive: true)
        .whereType<File>()
        .map((File f) => f.readAsStringSync())
        .join();
    for (final String lang in <String>['en', 'ar']) {
      final Map<String, Object?> arb = jsonDecode(
        File('lib/features/admin/l10n/arb/admin_$lang.arb').readAsStringSync(),
      ) as Map<String, Object?>;
      void has(String key, Iterable<String> values) {
        for (final String v in values) {
          expect(arb[key], contains(' $v{'), reason: '$lang $key $v');
        }
      }

      has('statusName', <String>{
        for (final AdminListKind k in AdminListKind.values) ...k.statuses,
        'admin_completed',
        'admin_cancelled',
        'withdrawn',
        'accepted',
        'replaced',
        'countered',
        'declined',
        'hidden',
      });
      has('tripStatusName', AdminListKind.trips.statuses);
      has('policyName', list(config, 'POLICY_TYPES'));
      has('reasonName', <String>{
        ...AdminRules.suspendReasons,
        ...AdminRules.removalReasons,
        ...AdminRules.hideReviewReasons,
        ...AdminRules.showReviewReasons,
        ...AdminRules.identityReasons,
        ...list(config, 'DISPUTE_REASONS'),
        // Why a request or order closed (requests, order_writes, orders).
        'on_hold',
        'trip_full',
        'trip_cancelled',
        'trip_closed',
        'offer_expired',
        'order_expired',
        'declined',
        'closed',
        'account_deleted',
        'admin_decision',
        'by_customer',
        'by_traveler',
      });
      has(
        'actionName',
        RegExp(r'action: "([a-z_]+)"')
            .allMatches(
              File('functions/src/admin_actions.ts').readAsStringSync(),
            )
            .map((RegExpMatch m) => m.group(1)!),
      );
      has('actionName', <String>[
        'resolve_dispute',
        'hide_review',
        'show_review',
        'answer_support',
        'close_support',
        'identity_approve',
        'identity_reject',
        'identity_revoke',
        for (final AdminPageKind k in <AdminPageKind>[
          AdminPageKind.report,
          AdminPageKind.problem,
          AdminPageKind.request,
          AdminPageKind.support,
          AdminPageKind.identity,
        ])
          'view_${k.name}',
      ]);
    }
    // Every callable the dashboard uses exists.
    for (final String f in <String>[
      'decideReport',
      'resolveDispute',
      'moderateReview',
      'setSuspension',
      'clearProfileContent',
      'adminCancelTrip',
      'adminCancelRequest',
      'decideIdentityCheck',
      'answerSupport',
      'closeSupport',
      'updateBlockedWords',
      'updateSettings',
      'adminOverview',
      'adminList',
      'adminGet',
      'adminGetPhoto',
      'adminRevealContact',
    ]) {
      expect(functions, contains(f));
    }
  });

  test('Qatar days, on every PC', () {
    final int late = DateTime.utc(2026, 12, 14, 21, 30).millisecondsSinceEpoch;
    expect(QatarTime.at(late), DateTime.utc(2026, 12, 15, 0, 30));
    final int start = QatarTime.startOf(DateTime(2026, 12, 31), plusDays: 1);
    expect(start, DateTime.utc(2026, 12, 31, 21).millisecondsSinceEpoch);
  });

  test('dates in the address: only real days in the right order', () {
    DateTimeRange? read(String from, String to) =>
        AdminRoutes.dates(<String, String>{'from': from, 'to': to});
    expect(read('2026-12-01', '2026-12-05')!.end, DateTime(2026, 12, 5));
    expect(read('2026-12-05', '2026-12-01'), isNull);
    expect(read('today', '2026-12-01'), isNull);
    expect(AdminRoutes.dates(<String, String>{}), isNull);
    expect(
      AdminRoutes.list(
        AdminListKind.trips,
        dates: read('2026-12-01', '2026-12-05'),
      ),
      '/trips?from=2026-12-01&to=2026-12-05',
    );
  });

  test('Back: one step at a time, and only 50 are kept', () {
    final ProviderContainer container = ProviderContainer.test(
      overrides: [
        adminAuthRepositoryProvider.overrideWithValue(FakeAdminAuth()),
      ],
    );
    final AdminHistory history = container.read(adminHistoryProvider.notifier);
    <String>['/a', '/a', '/b', '/c'].forEach(history.visited);
    expect(history.before('/c'), '/b');
    history.visited('/b');
    expect(container.read(adminHistoryProvider), <String>['/a', '/b']);
    expect(history.before('/a'), isNull);
    expect(history.before('/unknown'), isNull);
    for (int i = 0; i < 80; i++) {
      history.visited('/$i');
    }
    expect(container.read(adminHistoryProvider).length, 50);
  });

  test('only an ended session signs out, and only once', () async {
    final _Functions functions = _Functions();
    final List<AdminFailureCode> ended = <AdminFailureCode>[];
    final FirebaseAdminRepository repository = FirebaseAdminRepository(
      functions,
      onSessionEnded: ended.add,
    );
    for (final (String code, String message, AdminFailureCode expected)
        in <(String, String, AdminFailureCode)>[
          ('permission-denied', 'own-content', AdminFailureCode.own),
          ('internal', 'INTERNAL', AdminFailureCode.unknown),
          ('unauthenticated', 'sign-in-again', AdminFailureCode.sessionEnded),
          ('permission-denied', 'admin-only', AdminFailureCode.noAccess),
        ]) {
      functions.error = FirebaseFunctionsException(
        code: code,
        message: message,
      );
      await expectLater(
        repository.contact('u'),
        throwsA(
          isA<AdminFailure>().having(
            (AdminFailure f) => f.code,
            'code',
            expected,
          ),
        ),
      );
    }
    expect(ended, <AdminFailureCode>[
      AdminFailureCode.sessionEnded,
      AdminFailureCode.noAccess,
    ]);
  });

  /// The file is written by the backend tests from real answers
  /// (functions/test/phase9.test.ts, "field names").
  group('the same field names as the server', () {
    final Map<String, Set<String>> contract = <String, Set<String>>{
      for (final MapEntry<String, Object?> e in (jsonDecode(
        File('test/fixtures/admin_contract.json').readAsStringSync(),
      ) as Map<String, Object?>).entries)
        e.key: <String>{...(e.value! as List<Object?>).cast<String>()},
    };

    Set<String> paths(Object? value, [String at = '']) => <String>{
      if (value is List)
        for (final Object? v in value) ...paths(v, '$at[]'),
      if (value is Map)
        for (final MapEntry<Object?, Object?> e in value.entries) ...<String>{
          if (RegExp(r'(^|\.)(names|policyVersions)$').hasMatch(at))
            '$at.*'
          else
            '$at.${e.key}',
          ...paths(
            e.value,
            RegExp(r'(^|\.)(names|policyVersions)$').hasMatch(at)
                ? '$at.*'
                : '$at.${e.key}',
          ),
        },
    };

    test('the test data of the dashboard', () async {
      final FakeAdmin fake = FakeAdmin();
      expect(
        paths((await fake.overview(7)).json).difference(contract['overview']!),
        isEmpty,
      );
      for (final AdminListKind k in AdminListKind.values) {
        final AdminData list = await fake.list((
          kind: k,
          status: null,
          userId: null,
          from: null,
          to: null,
          search: null,
        ));
        expect(
          paths(list.json).difference(contract['list/${k.name}']!),
          isEmpty,
          reason: k.name,
        );
      }
      for (final AdminPageKind k in AdminPageKind.values) {
        final AdminData page = await fake.page((kind: k, id: 'x'));
        expect(
          paths(page.json).difference(contract['page/${k.name}']!),
          isEmpty,
          reason: k.name,
        );
      }
    });

    test('every name that a page reads', () {
      final Set<String> known = <String>{
        for (final Set<String> all in contract.values)
          for (final String path in all) path.split('.').last,
        // adminRevealContact.
        'email',
        'phone',
      };
      final Set<String> read = <String>{
        for (final FileSystemEntity f in Directory(
          'lib/features/admin/presentation',
        ).listSync())
          for (final RegExpMatch m in RegExp(
            r"\.(?:text|count|number|flag|time|child|list|strings|localized)\(\s*'(\w+)'",
          ).allMatches((f as File).readAsStringSync()))
            m[1]!,
      };
      expect(read.length, greaterThan(60));
      expect(read.difference(known), isEmpty);
    });
  });
}

/// Answers every callable with [error].
class _Functions extends Fake implements FirebaseFunctions {
  late FirebaseFunctionsException error;

  @override
  HttpsCallable httpsCallable(String name, {HttpsCallableOptions? options}) =>
      _Callable(error);
}

class _Callable extends Fake implements HttpsCallable {
  _Callable(this.error);

  final FirebaseFunctionsException error;

  @override
  Future<HttpsCallableResult<T>> call<T>([Object? parameters]) =>
      Future<HttpsCallableResult<T>>.error(error);
}
