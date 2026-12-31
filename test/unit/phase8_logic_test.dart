import 'dart:async';
import 'dart:io';

import 'package:bilmarra/core/localization/generated/app_localizations.dart';
import 'package:bilmarra/core/push/push_client.dart';
import 'package:bilmarra/core/push/push_service.dart';
import 'package:bilmarra/core/preferences/preferences_provider.dart';
import 'package:bilmarra/features/invites/data/invites_repository.dart';
import 'package:bilmarra/features/notifications/data/notifications_repository.dart';
import 'package:bilmarra/features/notifications/domain/app_notification.dart';
import 'package:bilmarra/features/requests/domain/item_request.dart'
    show RequestRole;
import 'package:bilmarra/features/reviews/data/reviews_repository.dart';
import 'package:bilmarra/features/reviews/domain/review.dart';
import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_phase8.dart';

/// Phase 8 logic: mapping, notification types and texts, push on this phone.
void main() {
  group('reviews', () {
    final Map<String, dynamic> good = <String, dynamic>{
      'orderId': 'o1',
      'fromUid': 'sara',
      'byRole': 'customer',
      'fromSummary': <String, Object?>{
        'displayName': 'Sara',
        'photoPath': null,
      },
      'scores': <String, Object?>{
        'communication': 5,
        'reliability': 4,
        'timeliness': 3,
        'overall': 4,
      },
      'text': 'Kind',
      'state': 'published',
      'publishedAt': Timestamp.fromDate(DateTime(2026, 12, 14)),
    };

    test('a document becomes a review', () {
      final Review r = reviewFromFirestore('o1_customer', good)!;
      expect(r.overall, 4);
      expect(r.scores[ReviewScore.timeliness], 3);
      expect(r.byRole, RequestRole.customer);
      expect(r.fromName, 'Sara');
      expect(r.publishedAt, DateTime(2026, 12, 14));
    });

    test('a broken one is left out; a deleted writer has no name', () {
      for (final Map<String, Object?> bad in <Map<String, Object?>>[
        <String, Object?>{'state': 'new'},
        <String, Object?>{'byRole': null},
        <String, Object?>{'scores': null},
        <String, Object?>{
          'scores': <String, Object?>{'overall': 9},
        },
      ]) {
        expect(
          reviewFromFirestore('x', <String, dynamic>{...good, ...bad}),
          isNull,
        );
      }
      final Review gone = reviewFromFirestore('x', <String, dynamic>{
        ...good,
        'text': null,
        'fromSummary': <String, Object?>{'displayName': null, 'deleted': true},
      })!;
      expect(gone.fromName, isNull);
      expect(gone.text, isNull);
    });

    test('one broken review in a full page never hides the older ones', () {
      Review? parse(int i) => i == 3 ? null : testReview(id: '$i');
      final List<int> docs = List<int>.generate(20, (int i) => i);
      final ReviewPage full = reviewPage(docs, 20, parse);
      expect(full.items, hasLength(19));
      expect(full.next, 19);
      expect(reviewPage(docs.sublist(0, 19), 20, parse).next, isNull);
      // Even when every one of them is broken.
      expect(reviewPage(docs, 20, (_) => null).next, 19);
    });

    test('every backend answer has its own text', () {
      ReviewFailureCode code(String c, [String? m]) =>
          mapReviewCallableError(c, m).code;
      expect(
        code('failed-precondition', 'review-closed'),
        ReviewFailureCode.closed,
      );
      expect(
        code('failed-precondition', 'not-completed'),
        ReviewFailureCode.notCompleted,
      );
      expect(
        code('failed-precondition', 'other-unavailable'),
        ReviewFailureCode.otherUnavailable,
      );
      expect(code('already-exists'), ReviewFailureCode.alreadyReviewed);
      expect(
        code('invalid-argument', 'contact-info'),
        ReviewFailureCode.contactInfo,
      );
      expect(code('resource-exhausted'), ReviewFailureCode.rateLimited);
      expect(code('unavailable'), ReviewFailureCode.network);
      expect(code('internal'), ReviewFailureCode.unknown);
    });
  });

  group('notifications', () {
    test('the app knows exactly the types of the backend', () {
      final String source = File('functions/src/notify.ts').readAsStringSync();
      final String table = source.substring(
        source.indexOf('NOTIFICATION_TYPES = {'),
        source.indexOf('} as const satisfies'),
      );
      final Set<String> backend = RegExp(
        r'^  (\w+): "',
        multiLine: true,
      ).allMatches(table).map((RegExpMatch m) => m.group(1)!).toSet();
      expect(NotificationType.values.map((t) => t.wire).toSet(), backend);
    });

    for (final String language in <String>['en', 'ar']) {
      test('every type has a title and a text ($language)', () {
        final AppLocalizations l10n = lookupAppLocalizations(Locale(language));
        final String other = l10n.notificationTitle('unknown');
        for (final NotificationType t in NotificationType.values) {
          expect(l10n.notificationTitle(t.name), isNot(other), reason: t.name);
          expect(l10n.notificationBody(t.name), isNotEmpty, reason: t.name);
        }
        for (final ReviewFailureCode c in ReviewFailureCode.values) {
          expect(l10n.reviewFailure(c.name), isNotEmpty);
        }
      });
    }

    test('an unknown type is left out; ids and times are read', () {
      expect(
        notificationFromFirestore('a', <String, dynamic>{'type': 'later'}),
        isNull,
      );
      final AppNotification n = notificationFromFirestore(
        'a',
        <String, dynamic>{
          'type': 'confirm_order',
          'params': <String, Object?>{'requestId': 'r1', 'deadlineAt': 1000},
          'createdAt': Timestamp.fromDate(DateTime(2026)),
          'readAt': null,
        },
      )!;
      expect(n.route, '/orders/requests/r1');
      expect(n.deadlineAt, DateTime.fromMillisecondsSinceEpoch(1000));
      expect(n.isRead, isFalse);
      // "Read" is on its way to the server (offline).
      expect(
        notificationFromFirestore('a', <String, dynamic>{
          'type': 'confirm_order',
          'readAt': null,
        }, pending: true)!.isRead,
        isTrue,
      );
    });

    test('a tap opens the right page', () {
      String? route(NotificationType t, {String? r = 'r1', String? trip}) =>
          testNotification(t, requestId: r, tripId: trip).route;
      expect(route(NotificationType.newReview), '/orders/requests/r1/review');
      expect(route(NotificationType.leaveReview), '/orders/requests/r1/review');
      expect(route(NotificationType.delivered), '/orders/requests/r1');
      expect(route(NotificationType.tripAlert, r: null, trip: 't'), '/trips/t');
      expect(route(NotificationType.friendJoined, r: null), '/profile/invite');
      expect(route(NotificationType.tripStarting, r: null), isNull);
    });

    test('switches: start values, and exactly the four the rules accept', () {
      final NotificationPrefs p = NotificationPrefs.fromJson(<String, Object?>{
        'orders': 'no',
        'messages': false,
      });
      expect(p.toJson(), <String, Object?>{
        'orders': true,
        'messages': false,
        'reviews': true,
        'tripAlerts': false,
      });
    });
  });

  test('invite codes: spaces, dashes and small letters are fine', () {
    expect(cleanInviteCode(' abcd-2345 '), 'ABCD2345');
    expect(cleanInviteCode('ABCD234'), isNull);
    expect(cleanInviteCode('ABCD234O'), isNull);
    expect(cleanInviteCode(''), isNull);
  });

  group('push on this phone', () {
    Future<(PushService, FakePush, ProviderContainer, SharedPreferences)> make({
      PushPermission state = PushPermission.granted,
      String? initial,
      String? pushFor,
    }) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        PrefKeys.pushFor: ?pushFor,
      });
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final FakePush push = FakePush(state: state, initial: initial);
      final ProviderContainer c = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          pushClientProvider.overrideWithValue(push),
          pushDeviceRepositoryProvider.overrideWithValue(push),
        ],
      );
      addTearDown(c.dispose);
      final PushService service = c.read(pushServiceProvider);
      await service.start();
      return (service, push, c, prefs);
    }

    test(
      'allowed: on at sign-in, off the account and the phone at sign-out',
      () async {
        final (PushService s, FakePush push, _, SharedPreferences prefs) =
            await make();
        await s.onSessionReady('sara');
        await pumpEventQueue();
        await s.beforeSignOut();
        expect(push.calls, <String>[
          'phone on',
          'account + phone-1',
          'account - phone-1',
          'phone off',
        ]);
        expect(prefs.getString(PrefKeys.pushFor), isNull);
        await s.onSessionEnded();
        expect(push.calls, hasLength(4), reason: 'only once');
      },
    );

    test('not asked yet or refused: nothing is registered', () async {
      for (final PushPermission p in <PushPermission>[
        PushPermission.notAsked,
        PushPermission.denied,
      ]) {
        final (PushService s, FakePush push, _, _) = await make(state: p);
        await s.onSessionReady('sara');
        expect(push.calls, isEmpty);
      }
    });

    test(
      'sign-out offline: tried again before the next user gets it',
      () async {
        final (PushService s, FakePush push, _, SharedPreferences prefs) =
            await make();
        await s.onSessionReady('sara');
        await pumpEventQueue();
        push.offline = true;
        await s.beforeSignOut();
        expect(prefs.getString(PrefKeys.pushFor), 'sara');
        push
          ..offline = false
          ..calls.clear();
        await s.onSessionReady('omar');
        await pumpEventQueue();
        expect(push.calls, <String>[
          'phone off',
          'phone on',
          'account + phone-1',
        ]);
        expect(prefs.getString(PrefKeys.pushFor), 'omar');
      },
    );

    test('the server ended the session: the phone goes quiet', () async {
      final (PushService s, FakePush push, _, _) = await make();
      await s.onSessionReady('sara');
      await pumpEventQueue();
      push.calls.clear();
      await s.onSessionEnded();
      expect(push.calls, <String>['phone off']);
    });

    test(
      'the app was closed as the session ended: off at the next start',
      () async {
        final (PushService s, FakePush push, _, SharedPreferences prefs) =
            await make(pushFor: 'sara');
        await s.onSignedOut();
        expect(push.calls, <String>['phone off']);
        expect(prefs.getString(PrefKeys.pushFor), isNull);
        await s.onSignedOut();
        expect(push.calls, hasLength(1));
      },
    );

    test('the same user again: push simply stays on', () async {
      final (PushService s, FakePush push, _, _) = await make(pushFor: 'sara');
      await s.onSessionReady('sara');
      await pumpEventQueue();
      expect(push.calls, <String>['phone on', 'account + phone-1']);
    });

    test('the session ends while the phone asks: push stays off', () async {
      final (PushService s, FakePush push, _, SharedPreferences prefs) =
          await make(state: PushPermission.notAsked);
      await s.onSessionReady('sara');
      push.askGate = Completer<void>();
      final Future<void> answer = s.answer(yes: true);
      await pumpEventQueue();
      await s.onSessionEnded();
      push.askGate!.complete();
      await answer;
      await pumpEventQueue();
      expect(push.calls, <String>['ask']);
      expect(prefs.getString(PrefKeys.pushFor), isNull);
    });

    test('a slow registration of the last user: off when nobody is in, '
        'and never taken from the next user', () async {
      for (final bool next in <bool>[false, true]) {
        final (PushService s, FakePush push, _, SharedPreferences prefs) =
            await make();
        final Completer<void> gate = push.registerGate = Completer<void>();
        final Future<void> first = s.onSessionReady('sara');
        await pumpEventQueue();
        await s.beforeSignOut();
        push.registerGate = null;
        if (next) await s.onSessionReady('omar');
        await pumpEventQueue();
        gate.complete();
        await first;
        await pumpEventQueue();
        if (next) {
          expect(push.calls.last, 'account + phone-1');
          expect(prefs.getString(PrefKeys.pushFor), 'omar');
        } else {
          expect(push.calls.last, 'phone off');
          expect(prefs.getString(PrefKeys.pushFor), isNull);
        }
      }
    });

    test('a slow "off" of the last user never touches the next one '
        '(BLM-T-0091)', () async {
      final (PushService s, FakePush push, _, SharedPreferences prefs) =
          await make();
      await s.onSessionReady('sara');
      await pumpEventQueue();
      final Completer<void> slow = push.offGate = Completer<void>();
      final Future<void> out = s.beforeSignOut();
      await pumpEventQueue();
      push.calls.clear();
      final Future<void> next = s.onSessionReady('omar');
      await pumpEventQueue();
      expect(push.calls, isEmpty, reason: 'waits for the first "off"');
      slow.complete();
      await Future.wait(<Future<void>>[out, next]);
      await pumpEventQueue();
      expect(push.calls, <String>['phone on', 'account + phone-1']);
      expect(prefs.getString(PrefKeys.pushFor), 'omar');
    });

    test(
      'our question comes once, and only when the phone never asked',
      () async {
        final (PushService s, FakePush push, _, _) = await make(
          state: PushPermission.notAsked,
        );
        expect(await s.shouldAsk(), isFalse, reason: 'nobody signed in');
        await s.onSessionReady('sara');
        expect(await s.shouldAsk(), isTrue);
        await s.answer(yes: false);
        expect(push.calls, isEmpty);
        expect(await s.shouldAsk(), isFalse);
        await s.answer(yes: true);
        await pumpEventQueue();
        expect(push.calls, <String>['ask', 'phone on', 'account + phone-1']);
      },
    );

    test('a push can only open pages of the app', () async {
      for (final (String route, String? safe) in <(String, String?)>[
        ('/orders/requests/r1/chat', '/orders/requests/r1/chat'),
        ('/notifications', '/notifications'),
        ('https://evil.example/x', null),
        ('/profile/account/../../etc', null),
      ]) {
        final (_, _, ProviderContainer c, _) = await make(initial: route);
        expect(c.read(pushTargetProvider)?.route, safe);
      }
    });
  });
}
