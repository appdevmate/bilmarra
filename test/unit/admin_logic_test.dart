import 'dart:convert';
import 'dart:io';

import 'package:bilmarra/features/admin/domain/admin_command.dart';
import 'package:bilmarra/features/admin/domain/admin_data.dart';
import 'package:bilmarra/features/admin/domain/admin_failure.dart';
import 'package:bilmarra/features/admin/domain/admin_query.dart';
import 'package:bilmarra/features/admin/presentation/new_users_chart.dart';
import 'package:flutter_test/flutter_test.dart';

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
    expect(d.time('at'), DateTime.fromMillisecondsSinceEpoch(1000));
    expect(d.time('name'), DateTime.fromMillisecondsSinceEpoch(5));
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
  });

  test('blocked words: trimmed, once, with limits', () {
    expect(AdminRules.parseWords(' drugs \n\ndrugs\nمخدرات'), <String>[
      'drugs',
      'مخدرات',
    ]);
    expect(AdminRules.parseWords(''), isEmpty);
    expect(AdminRules.parseWords('a'), isNull);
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
    List<String> list(String source, String name) {
      final RegExpMatch m = RegExp('$name(?:: [^=]*)? ?[=:] \\[([^\\]]*)\\]')
          .firstMatch(source)!;
      return RegExp('"([a-z_]+)"')
          .allMatches(m.group(1)!)
          .map((RegExpMatch q) => q.group(1)!)
          .toList();
    }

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
    expect(config, contains('maxWords: 500, min: 2, max: 40'));
  });

  test('every status, reason and action has a text in both languages', () {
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
      });
      has('reasonName', <String>{
        ...AdminRules.suspendReasons,
        ...AdminRules.removalReasons,
        ...AdminRules.hideReviewReasons,
        ...AdminRules.showReviewReasons,
        ...AdminRules.identityReasons,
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
}
