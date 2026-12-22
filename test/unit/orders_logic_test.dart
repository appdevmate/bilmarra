import 'dart:async';
import 'dart:io';

import 'package:bilmarra/core/firebase/local_cleanup.dart';
import 'package:bilmarra/core/preferences/preferences_provider.dart';
import 'package:bilmarra/core/routing/app_routes.dart';
import 'package:bilmarra/features/authentication/application/auth_providers.dart';
import 'package:bilmarra/features/chat/domain/chat_failure.dart';
import 'package:bilmarra/features/orders/data/order_mapper.dart';
import 'package:bilmarra/features/orders/domain/order.dart';
import 'package:bilmarra/features/orders/domain/order_failure.dart';
import 'package:bilmarra/features/requests/data/request_mapper.dart';
import 'package:bilmarra/features/requests/domain/item_request.dart';
import 'package:bilmarra/features/trips/data/my_trips_repository.dart';
import 'package:bilmarra/features/trips/domain/trip_action_failure.dart';
import 'package:bilmarra/features/trips/domain/trip_enums.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_orders.dart';
import '../helpers/fake_requests.dart';
import '../helpers/fakes.dart';

/// Phase 7 logic: options per status and role, progress list, mapping,
/// failures, limits in sync with the backend, routes, sign-out.
void main() {
  final DateTime now = FakeOrders.now;
  const RequestRole customer = RequestRole.customer;
  const RequestRole traveler = RequestRole.traveler;

  Set<String> can(Order o, RequestRole role) {
    final OrderOptions p = OrderOptions(o, role, now);
    return <String>{
      if (p.canAccept) 'accept',
      if (p.canShop) 'shop',
      if (p.canBuy) 'buy',
      if (p.canArrive) 'arrive',
      if (p.canTypeCode) 'type',
      if (p.canShowCode) 'show',
      if (p.canConfirmReceipt) 'gotIt',
      if (p.canCancel) 'cancel',
      if (p.canReportProblem) 'problem',
      if (p.canWithdraw) 'withdraw',
      if (p.canAddStatement) 'side',
      if (p.canSetMeeting) 'meeting',
    };
  }

  group('OrderOptions follows the move table', () {
    const Map<OrderStatus, (Set<String>, Set<String>)>
    table = <OrderStatus, (Set<String>, Set<String>)>{
      // status: (traveler, customer)
      OrderStatus.quoteAccepted: (
        <String>{'accept', 'cancel', 'meeting'},
        <String>{'cancel', 'meeting'},
      ),
      OrderStatus.travelerAccepted: (
        <String>{'shop', 'buy', 'cancel', 'meeting'},
        <String>{'cancel', 'meeting'},
      ),
      OrderStatus.shopping: (
        <String>{'buy', 'cancel', 'meeting'},
        <String>{'cancel', 'meeting'},
      ),
      OrderStatus.itemPurchased: (
        <String>{'arrive', 'problem', 'meeting'},
        <String>{'gotIt', 'problem', 'meeting'},
      ),
      OrderStatus.readyForHandover: (
        <String>{'type', 'problem', 'meeting'},
        <String>{'show', 'gotIt', 'problem', 'meeting'},
      ),
      OrderStatus.delivered: (
        <String>{'problem'},
        <String>{'gotIt', 'problem'},
      ),
      OrderStatus.customerConfirmed: (<String>{'problem'}, <String>{'problem'}),
      OrderStatus.disputed: (<String>{}, <String>{}),
      OrderStatus.completed: (<String>{}, <String>{}),
      OrderStatus.cancelled: (<String>{}, <String>{}),
      OrderStatus.expired: (<String>{}, <String>{}),
    };

    test('every status is covered', () {
      expect(table.keys.toSet(), OrderStatus.values.toSet());
    });

    for (final MapEntry<OrderStatus, (Set<String>, Set<String>)> e
        in table.entries) {
      test(e.key.wire, () {
        expect(can(testOrder(status: e.key), traveler), e.value.$1);
        expect(can(testOrder(status: e.key), customer), e.value.$2);
      });
    }

    test('after the deadline: only what the backend still allows', () {
      final DateTime past = now;
      Order late(OrderStatus s) => testOrder(status: s, deadline: past);
      expect(can(late(OrderStatus.quoteAccepted), traveler), <String>{
        'cancel',
        'meeting',
      });
      expect(can(late(OrderStatus.travelerAccepted), traveler), <String>{
        'buy',
        'cancel',
        'meeting',
      });
      expect(
        can(late(OrderStatus.itemPurchased), traveler),
        contains('arrive'),
      );
      expect(can(late(OrderStatus.delivered), customer), <String>{'gotIt'});
      expect(can(late(OrderStatus.customerConfirmed), customer), isEmpty);
    });

    test('a problem: opener takes it back, the other adds a side', () {
      Order held({
        RequestRole? by,
        OrderStatus from = OrderStatus.itemPurchased,
        bool customerSaid = false,
        bool travelerSaid = false,
      }) => testOrder(
        status: OrderStatus.disputed,
        dispute: OrderDispute(
          id: 'd',
          openedBy: by,
          fromStatus: from,
          customerAnswered: customerSaid,
          travelerAnswered: travelerSaid,
        ),
      );
      expect(can(held(by: customer), customer), <String>{'withdraw', 'gotIt'});
      expect(can(held(by: customer), traveler), <String>{'side'});
      // The other side was added: nobody takes it back alone.
      final Order answered = held(by: customer, travelerSaid: true);
      expect(can(answered, customer), <String>{'gotIt'});
      expect(can(answered, traveler), isEmpty);
      // Opened by the traveler: "I got it" would hide the traveler's report.
      expect(can(held(by: traveler), customer), <String>{'side'});
      expect(can(held(by: traveler), traveler), <String>{'withdraw'});
      // System hold: both add a side, the customer may confirm.
      expect(can(held(), customer), <String>{'gotIt', 'side'});
      expect(can(held(), traveler), <String>{'side'});
      // Already confirmed before the problem.
      expect(
        can(held(by: customer, from: OrderStatus.customerConfirmed), customer),
        <String>{'withdraw'},
      );
    });

    test('an order ended by account deletion still takes a side', () {
      final Order o = testOrder(
        status: OrderStatus.cancelled,
        dispute: const OrderDispute(id: 'd', openedBy: null),
      );
      expect(can(o, customer), <String>{'side'});
    });

    test('two problems per person', () {
      final Order o = testOrder(
        status: OrderStatus.itemPurchased,
        customerDisputes: OrderRules.disputesPerPerson,
      );
      expect(can(o, customer), isNot(contains('problem')));
      expect(can(o, traveler), contains('problem'));
    });

    test('meeting point: the other person agrees; address rules', () {
      OrderOptions p(Order o, RequestRole role) => OrderOptions(o, role, now);
      final Order mine = testOrder(meetingPoint: testMeeting());
      expect(p(mine, customer).canAgreeMeeting, isTrue);
      expect(p(mine, traveler).canAgreeMeeting, isFalse);
      final Order done = testOrder(meetingPoint: testMeeting(agreed: true));
      expect(p(done, customer).canAgreeMeeting, isFalse);

      Order at(OrderStatus s, DeliveryMethod d) =>
          testOrder(status: s, delivery: d);
      const DeliveryMethod home = DeliveryMethod.deliverToCustomer;
      expect(
        p(at(OrderStatus.itemPurchased, home), customer).canTypeAddress,
        isTrue,
      );
      expect(
        p(at(OrderStatus.itemPurchased, home), traveler).canTypeAddress,
        isFalse,
      );
      expect(
        p(at(OrderStatus.shopping, home), customer).canTypeAddress,
        isFalse,
      );
      expect(
        p(
          at(OrderStatus.itemPurchased, DeliveryMethod.meetPublic),
          customer,
        ).canTypeAddress,
        isFalse,
      );
    });

    test('whose turn it is', () {
      expect(isOrderTurn(OrderStatus.quoteAccepted, traveler), isTrue);
      expect(isOrderTurn(OrderStatus.quoteAccepted, customer), isFalse);
      expect(isOrderTurn(OrderStatus.readyForHandover, traveler), isTrue);
      expect(isOrderTurn(OrderStatus.readyForHandover, customer), isTrue);
      expect(isOrderTurn(OrderStatus.delivered, customer), isTrue);
      expect(isOrderTurn(OrderStatus.delivered, traveler), isFalse);
      expect(isOrderTurn(OrderStatus.completed, customer), isFalse);
    });
  });

  group('progress list', () {
    OrderEvent ev(OrderStatus s, int minute) => OrderEvent(
      to: s,
      at: now.add(Duration(minutes: minute)),
    );
    String line(OrderStep s) => '${s.status.name}:${s.state.name}';

    test('done with times, current, then what is left', () {
      final List<OrderStep> steps = buildOrderSteps(
        OrderStatus.itemPurchased,
        <OrderEvent>[
          ev(OrderStatus.quoteAccepted, 0),
          ev(OrderStatus.travelerAccepted, 5),
          ev(OrderStatus.itemPurchased, 9),
        ],
      );
      expect(steps.map(line), <String>[
        'quoteAccepted:done',
        'travelerAccepted:done',
        // Shopping was skipped, so it is not listed.
        'itemPurchased:current',
        'readyForHandover:upcoming',
        'delivered:upcoming',
        'customerConfirmed:upcoming',
        'completed:upcoming',
      ]);
      expect(steps[1].at, now.add(const Duration(minutes: 5)));
    });

    test('an order that starts at "traveler confirmed" shows the fee step', () {
      final List<OrderStep> steps = buildOrderSteps(
        OrderStatus.travelerAccepted,
        <OrderEvent>[ev(OrderStatus.travelerAccepted, 3)],
      );
      expect(line(steps.first), 'quoteAccepted:done');
      expect(steps.first.at, now.add(const Duration(minutes: 3)));
    });

    test('a problem taken back does not change the first time', () {
      final List<OrderStep> steps = buildOrderSteps(
        OrderStatus.itemPurchased,
        <OrderEvent>[
          ev(OrderStatus.travelerAccepted, 0),
          ev(OrderStatus.itemPurchased, 1),
          ev(OrderStatus.disputed, 2),
          ev(OrderStatus.itemPurchased, 60),
        ],
      );
      expect(
        steps.singleWhere((s) => s.status == OrderStatus.itemPurchased).at,
        now.add(const Duration(minutes: 1)),
      );
      expect(steps.any((s) => s.status == OrderStatus.disputed), isFalse);
    });

    test('on hold, cancelled and completed end the list', () {
      final List<OrderEvent> before = <OrderEvent>[
        ev(OrderStatus.travelerAccepted, 0),
      ];
      expect(
        buildOrderSteps(OrderStatus.disputed, <OrderEvent>[
          ...before,
          ev(OrderStatus.itemPurchased, 1),
          ev(OrderStatus.disputed, 2),
        ]).map(line).last,
        'disputed:current',
      );
      expect(
        buildOrderSteps(OrderStatus.cancelled, <OrderEvent>[
          ...before,
          ev(OrderStatus.cancelled, 2),
        ]).map(line),
        <String>[
          'quoteAccepted:done',
          'travelerAccepted:done',
          'cancelled:done',
        ],
      );
      expect(
        buildOrderSteps(OrderStatus.completed, <OrderEvent>[
          ...before,
          ev(OrderStatus.completed, 9),
        ]).map(line).last,
        'completed:done',
      );
    });
  });

  group('mapping', () {
    final Map<String, dynamic> doc = <String, dynamic>{
      'requestId': 'r1',
      'tripId': 't1',
      'customerId': 'c1',
      'travelerId': 't9',
      'deliveryMethod': 'deliverToCustomer',
      'agreedFeeQar': 15,
      'status': 'disputed',
      'deadlineAt': null,
      'meetingPoint': <String, dynamic>{
        'type': 'place',
        'placeId': 'p1',
        'placeName': <String, dynamic>{'ar': 'سوق واقف', 'en': 'Souq Waqif'},
        'areaName': null,
        'address': null,
        'note': 'Main gate',
        'meetAt': now,
        'byRole': 'traveler',
        'agreed': true,
        'version': 4,
      },
      'dispute': <String, dynamic>{
        'id': 'r1_5',
        'byRole': 'system',
        'reason': 'on_hold',
        'fromStatus': 'item_purchased',
        'openedAt': now,
        'statements': <String, dynamic>{'customer': true, 'traveler': false},
      },
      'disputeCounts': <String, dynamic>{'customer': 1, 'traveler': 0},
    };

    test('a full order', () {
      final Order o = orderFromFirestore('r1', doc)!;
      expect(o.status, OrderStatus.disputed);
      expect(o.deliveryMethod, DeliveryMethod.deliverToCustomer);
      expect(o.meetingPoint!.placeName!.en, 'Souq Waqif');
      expect(o.meetingPoint!.version, 4);
      expect(o.meetingPoint!.agreed, isTrue);
      // A system hold never says why.
      expect(o.dispute!.openedBy, isNull);
      expect(o.dispute!.reason, isNull);
      expect(o.dispute!.fromStatus, OrderStatus.itemPurchased);
      expect(o.dispute!.answeredBy(customer), isTrue);
      expect(o.dispute!.answeredBy(traveler), isFalse);
      expect(o.disputesOf(customer), 1);
    });

    test('broken or unknown documents give null, never a crash', () {
      expect(orderFromFirestore('x', <String, dynamic>{}), isNull);
      expect(
        orderFromFirestore('x', <String, dynamic>{...doc, 'status': 'new'}),
        isNull,
      );
      expect(
        orderFromFirestore('x', <String, dynamic>{
          ...doc,
          'meetingPoint': 7,
          'dispute': 'x',
          'disputeCounts': null,
        })!.dispute,
        isNull,
      );
      expect(orderEventFromFirestore(<String, dynamic>{'to': 'zzz'}), isNull);
      expect(CodeResult.fromWire('zzz'), isNull);
    });

    test('the request knows its order status', () {
      ItemRequest r(Object? status) =>
          requestFromFirestore('r1', <String, dynamic>{
            'tripId': 't1',
            'customerId': 'c1',
            'travelerId': 't9',
            'deliveryMethod': 'meetPublic',
            'status': 'quote_accepted',
            'orderStatus': status,
            'updatedAt': now,
          })!;
      expect(r('shopping').orderStatus, OrderStatus.shopping);
      expect(r('shopping').hasRunningOrder, isTrue);
      expect(r(null).hasRunningOrder, isTrue);
      expect(r('completed').hasRunningOrder, isFalse);
      expect(testRequest().hasRunningOrder, isFalse);
    });
  });

  group('in sync with the backend', () {
    final String config = File('functions/src/config.ts').readAsStringSync();
    final String moves = File('functions/src/order_moves.ts')
        .readAsStringSync();

    int limit(String source, String name) =>
        int.parse(RegExp('$name: (\\d+)').firstMatch(source)!.group(1)!);

    test('limits', () {
      final String orders = config.substring(config.indexOf('ORDER_LIMITS'));
      expect(limit(orders, 'disputesPerPerson'), OrderRules.disputesPerPerson);
      expect(limit(orders, 'disputeNoteMax'), OrderRules.disputeNoteMax);
      expect(limit(orders, 'addressMin'), OrderRules.addressMin);
      expect(limit(orders, 'addressMax'), OrderRules.addressMax);
      expect(limit(orders, 'meetingNoteMax'), OrderRules.meetingNoteMax);
      expect(limit(orders, 'meetAtMaxDays'), OrderRules.meetAtMaxDays);
      expect(limit(moves, 'codeMinutes'), OrderRules.codeMinutes);
    });

    test('statuses and reasons', () {
      for (final OrderStatus s in OrderStatus.values) {
        expect(moves, contains('"${s.wire}"'));
        expect(OrderStatus.fromWire(s.wire), s);
      }
      List<String> list(String name) => RegExp('"([a-z_]+)"')
          .allMatches(
            RegExp('$name = \\[([^\\]]*)\\]').firstMatch(config)!.group(1)!,
          )
          .map((RegExpMatch m) => m.group(1)!)
          .toList();
      expect(
        list('ORDER_CANCEL_REASONS'),
        OrderCancelReason.values.map((OrderCancelReason r) => r.wire),
      );
      expect(
        list('DISPUTE_REASONS'),
        DisputeReason.values.map((DisputeReason r) => r.wire),
      );
    });
  });

  test('backend errors become clear failures', () {
    const Map<(String, String?), OrderFailureCode>
    cases = <(String, String?), OrderFailureCode>{
      ('aborted', 'order-changed'): OrderFailureCode.changed,
      ('failed-precondition', 'move-not-allowed'): OrderFailureCode.notAllowed,
      ('failed-precondition', 'order-late'): OrderFailureCode.late,
      ('failed-precondition', 'trip-closed'): OrderFailureCode.tripClosed,
      ('failed-precondition', 'trip-not-started'):
          OrderFailureCode.tripNotStarted,
      ('failed-precondition', 'meeting-closed'): OrderFailureCode.meetingClosed,
      ('failed-precondition', 'address-too-early'):
          OrderFailureCode.addressNotAllowed,
      ('failed-precondition', 'address-not-allowed'):
          OrderFailureCode.addressNotAllowed,
      ('failed-precondition', 'not-ready'): OrderFailureCode.notReady,
      ('failed-precondition', 'other-answered'): OrderFailureCode.otherAnswered,
      ('failed-precondition', 'cannot-withdraw'):
          OrderFailureCode.cannotWithdraw,
      ('failed-precondition', 'profile-required'):
          OrderFailureCode.signInRequired,
      ('already-exists', 'already-answered'): OrderFailureCode.alreadyAnswered,
      ('resource-exhausted', 'code-locked'): OrderFailureCode.codeLocked,
      ('resource-exhausted', 'disputes-limit'): OrderFailureCode.disputesLimit,
      ('resource-exhausted', 'rate-limited'): OrderFailureCode.rateLimited,
      ('invalid-argument', 'contact-info'): OrderFailureCode.contactInfo,
      ('invalid-argument', 'code-in-text'): OrderFailureCode.codeInText,
      ('invalid-argument', 'invalid-note'): OrderFailureCode.invalidInput,
      ('not-found', 'order-not-found'): OrderFailureCode.notFound,
      ('permission-denied', 'account-suspended'): OrderFailureCode.suspended,
      ('permission-denied', 'traveler-only'): OrderFailureCode.notAllowed,
      ('unavailable', null): OrderFailureCode.network,
      ('internal', null): OrderFailureCode.unknown,
    };
    cases.forEach(((String, String?) k, OrderFailureCode v) {
      expect(mapOrderCallableError(k.$1, k.$2).code, v, reason: '$k');
    });
    expect(
      mapChatCallableError('invalid-argument', 'code-in-text').code,
      ChatFailureCode.codeInText,
    );
    expect(
      mapTripCallableError('failed-precondition', 'has-purchased-orders').code,
      TripActionFailureCode.hasPurchasedOrders,
    );
  });

  test('order step pages need an account and are safe return paths', () {
    for (final String path in <String>[
      AppRoutes.orderHandover('r1'),
      AppRoutes.orderMeeting('r1'),
      AppRoutes.orderProblem('r1'),
      AppRoutes.requestChat('r1'),
    ]) {
      expect(AppRoutes.isProtected(path), isTrue, reason: path);
      expect(AppRoutes.safeReturnPath(path), path);
    }
    for (final String path in <String>[
      '/orders/requests/r1/other',
      '/orders/requests/r1/handover/x',
      '/orders/requests/a b/meeting',
    ]) {
      expect(AppRoutes.safeReturnPath(path), isNull, reason: path);
    }
  });

  group('sign-out clears the phone', () {
    Future<(ProviderContainer, FakeAuthRepository, SharedPreferences)> setUp(
      Future<void> Function(FakeAuthRepository auth) clear,
    ) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final FakeAuthRepository auth = FakeAuthRepository();
      final ProviderContainer c = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(auth),
          localDataCleanerProvider.overrideWithValue(() => clear(auth)),
        ],
      );
      addTearDown(c.dispose);
      return (c, auth, prefs);
    }

    test('saved data first, then the sign-out, and only once', () async {
      final List<String> steps = <String>[];
      final (
        ProviderContainer c,
        FakeAuthRepository auth,
        SharedPreferences prefs,
      ) = await setUp((FakeAuthRepository a) async {
        steps.add('clear, signed out: ${a.calls.contains('signOut')}');
      });
      await c.read(signOutControllerProvider).signOut();
      await c.read(signOutControllerProvider).onSessionEnded();
      expect(steps, <String>['clear, signed out: false']);
      expect(auth.calls, contains('signOut'));
      expect(prefs.containsKey(PrefKeys.cleanupPending), isFalse);
      // Signed out twice, then a new person signs in: cleaned at the end.
      await c.read(signOutControllerProvider).signOut();
      c.read(signOutControllerProvider).onSessionStarted();
      steps.clear();
      await c.read(signOutControllerProvider).onSessionEnded();
      expect(steps, hasLength(1));
    });

    test('a cleaning problem never blocks the sign-out, and the next start '
        'tries again before anything is read', () async {
      final (
        ProviderContainer c,
        FakeAuthRepository auth,
        SharedPreferences prefs,
      ) = await setUp(
        (_) => throw StateError('disk'),
      );
      await c.read(signOutControllerProvider).signOut();
      expect(auth.calls, contains('signOut'));
      expect(prefs.getBool(PrefKeys.cleanupPending), isTrue);

      int cleared = 0;
      Future<void> clear() async => cleared++;
      await finishLocalCleanup(prefs, clear);
      await finishLocalCleanup(prefs, clear);
      expect(cleared, 1);
      expect(prefs.containsKey(PrefKeys.cleanupPending), isFalse);
    });

    test('a cleaning that hangs is stopped and stays marked', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final bool done = await clearLocalData(
        prefs,
        () => Completer<void>().future,
        timeout: const Duration(milliseconds: 10),
      );
      expect(done, isFalse);
      expect(prefs.getBool(PrefKeys.cleanupPending), isTrue);
    });
  });

  test('shopping opens 1 hour before the trip', () {
    final DateTime trip = now.add(const Duration(hours: 3));
    final Order o = testOrder(departure: trip);
    expect(can(o, traveler), <String>{'cancel', 'meeting'});
    final DateTime opens = trip.subtract(const Duration(hours: 1));
    expect(
      OrderOptions(
        o,
        traveler,
        opens.subtract(const Duration(seconds: 1)),
      ).early,
      isTrue,
    );
    expect(OrderOptions(o, traveler, opens).canShop, isTrue);
    expect(OrderOptions(o, traveler, opens).canBuy, isTrue);
    expect(OrderOptions(o, customer, now).early, isFalse);
  });
}
