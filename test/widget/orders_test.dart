import 'dart:async';

import 'package:bilmarra/features/orders/data/orders_repository.dart';
import 'package:bilmarra/features/orders/domain/order.dart';
import 'package:bilmarra/features/orders/domain/order_failure.dart';
import 'package:bilmarra/features/requests/domain/item_request.dart';
import 'package:bilmarra/features/trips/domain/trip_enums.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_orders.dart';
import '../helpers/fake_requests.dart';
import '../helpers/test_app.dart';

/// Phase 7: the order page for each person, the delivery code, the meeting
/// point, problems, the Orders list, Arabic and large text.
void main() {
  const String page = '/orders/requests/r1';
  const RequestRole traveler = RequestRole.traveler;

  Future<FakeOrders> open(
    WidgetTester tester, {
    Order? order,
    RequestRole me = RequestRole.customer,
    String location = page,
    String localeCode = 'en',
    String? closeReason,
    FakeOrders? fake,
    Size size = const Size(1170, 2532),
  }) async {
    final Order? o = order ?? fake?.byId('r1');
    final FakeOrders orders = fake ?? FakeOrders(orders: <Order>[?order]);
    final bool ended =
        o?.status == OrderStatus.cancelled || o?.status == OrderStatus.expired;
    await pumpBilmarraApp(
      tester,
      signedIn: true,
      withPhone: true,
      localeCode: localeCode,
      orders: orders,
      size: size,
      requests: FakeRequestsRepository(
        requests: <ItemRequest>[
          testRequest(
            customer: me == RequestRole.customer ? 'test-user' : 'sara',
            traveler: me == traveler ? 'test-user' : 'mariam',
            status: ended
                ? RequestStatus.cancelled
                : RequestStatus.quoteAccepted,
            closeReason: closeReason,
            agreed: 15,
            orderStatus: o?.status,
          ),
        ],
      ),
    );
    await passSplash(tester);
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(location);
    await tester.pumpAndSettle();
    return orders;
  }

  Future<void> tap(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f.last);
    await tester.pumpAndSettle();
    await tester.tap(f.last);
    await tester.pumpAndSettle();
  }

  Future<void> menu(WidgetTester tester, String item) async {
    await tester.tap(find.byTooltip('More options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(item).last);
    await tester.pumpAndSettle();
  }

  group('traveler', () {
    testWidgets('goes through every step to the code', (tester) async {
      final FakeOrders orders = await open(
        tester,
        me: traveler,
        order: testOrder(me: traveler, status: OrderStatus.quoteAccepted),
      );
      expect(find.text('Your turn'), findsOneWidget);
      expect(find.textContaining('Confirm before Mon, Dec 14'), findsOneWidget);
      expect(find.text('Fee agreed: 15 QAR'), findsOneWidget);
      expect(find.textContaining('does not handle payments'), findsWidgets);

      await tap(tester, find.text("I'll bring it"));
      await tap(tester, find.text("I'm shopping"));
      // Buying asks first: after it nobody can cancel.
      await tap(tester, find.text('I bought it'));
      expect(find.text('Did you buy the item?'), findsOneWidget);
      await tap(tester, find.text('Not now'));
      expect(orders.byId('r1')!.status, OrderStatus.shopping);
      await tap(tester, find.text('I bought it'));
      await tap(tester, find.widgetWithText(FilledButton, 'I bought it'));
      expect(find.text('Send the receipt photo'), findsOneWidget);
      await tap(tester, find.text("I'm here"));
      expect(orders.calls, <String>[
        'advance:quote_accepted>traveler_accepted',
        'advance:traveler_accepted>shopping',
        'advance:shopping>item_purchased',
        'advance:item_purchased>ready_for_handover',
      ]);
      expect(find.text('Type the code'), findsOneWidget);
    });

    testWidgets('shopping can be skipped', (tester) async {
      final FakeOrders orders = await open(
        tester,
        me: traveler,
        order: testOrder(me: traveler),
      );
      await tap(tester, find.widgetWithText(OutlinedButton, 'I bought it'));
      await tap(tester, find.widgetWithText(FilledButton, 'I bought it'));
      expect(orders.calls, <String>[
        'advance:traveler_accepted>item_purchased',
      ]);
    });

    testWidgets('types the code: short, wrong, then right', (tester) async {
      final FakeOrders orders = await open(
        tester,
        me: traveler,
        order: testOrder(me: traveler, status: OrderStatus.readyForHandover),
      );
      await tap(tester, find.text('Type the code'));
      await tester.enterText(find.byType(TextField), '12');
      await tap(tester, find.text('Check the code'));
      expect(find.text('Type all 6 digits.'), findsOneWidget);
      expect(orders.calls, isEmpty);

      await tester.enterText(find.byType(TextField), '111111');
      await tap(tester, find.text('Check the code'));
      expect(find.text('Wrong code. 4 tries left.'), findsOneWidget);

      // Arabic digits are the same code.
      await tester.enterText(find.byType(TextField), '٤٨٢٩١٣');
      await tap(tester, find.text('Check the code'));
      expect(orders.calls.last, 'submitCode:482913');
      // Back on the order page, delivered.
      expect(find.text('Check the code'), findsNothing);
      expect(orders.byId('r1')!.status, OrderStatus.delivered);
      expect(
        find.text(
          'The item is handed over. Waiting for the customer to '
          'confirm.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('a dead or stopped code says what to do', (tester) async {
      final FakeOrders orders = await open(
        tester,
        me: traveler,
        order: testOrder(me: traveler, status: OrderStatus.readyForHandover),
        location: '$page/handover',
      );
      for (final (CodeResult r, String text) in <(CodeResult, String)>[
        (CodeResult.expired, 'does not work now'),
        (CodeResult.wrong, 'Wrong code. Ask the customer'),
        (CodeResult.locked, 'can no longer be used'),
      ]) {
        orders.forcedAnswer = r;
        await tester.enterText(find.byType(TextField), '111111');
        await tap(tester, find.text('Check the code'));
        expect(find.textContaining(text), findsOneWidget);
      }
    });

    testWidgets('never sees the code or "I got it"', (tester) async {
      await open(
        tester,
        me: traveler,
        order: testOrder(me: traveler, status: OrderStatus.readyForHandover),
      );
      expect(find.text('Show my code'), findsNothing);
      await tester.tap(find.byTooltip('More options'));
      await tester.pumpAndSettle();
      expect(find.text('I got it'), findsNothing);
      expect(find.text('Cancel the order'), findsNothing);
      expect(find.text('Report a problem'), findsOneWidget);
    });
  });

  group('customer', () {
    testWidgets('shows the code, counts down, and keeps it', (tester) async {
      addTearDown(() => kTestClockOffset = Duration.zero);
      final FakeOrders orders = await open(
        tester,
        order: testOrder(status: OrderStatus.readyForHandover),
      );
      await tap(tester, find.text('Show my code'));
      expect(find.text('482 913'), findsOneWidget);
      expect(find.text('Works for 10:00'), findsOneWidget);
      expect(
        find.textContaining('Give this code only after you have the item'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Your code: 4 8 2 9 1 3'), findsOneWidget);

      kTestClockOffset = const Duration(minutes: 1, seconds: 5);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Works for 8:55'), findsOneWidget);

      // Leaving and coming back does not use up another code.
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tap(tester, find.text('Show my code'));
      expect(orders.calls, <String>['createCode']);

      kTestClockOffset = const Duration(minutes: 11);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('This code has run out.'), findsOneWidget);
      expect(find.text('482 913'), findsNothing);
      orders.code = '000111';
      await tap(tester, find.text('New code'));
      expect(find.text('000 111'), findsOneWidget);
    });

    testWidgets('the screen closes itself when the code was typed', (
      tester,
    ) async {
      final FakeOrders orders = await open(
        tester,
        order: testOrder(status: OrderStatus.readyForHandover),
        location: '$page/handover',
      );
      orders.put(testOrder(status: OrderStatus.delivered));
      await tester.pumpAndSettle();
      expect(find.text('482 913'), findsNothing);
      expect(find.textContaining('Order status: Delivered'), findsOneWidget);
      await tap(tester, find.text('Back to the order'));
      expect(find.text('I got it'), findsOneWidget);
    });

    testWidgets('no more codes: "I got it" stays', (tester) async {
      final FakeOrders orders = FakeOrders(
        orders: <Order>[testOrder(status: OrderStatus.readyForHandover)],
      )..failNext = const OrderFailure(OrderFailureCode.codeLocked);
      await open(tester, fake: orders, location: '$page/handover');
      expect(find.textContaining('No more codes'), findsOneWidget);
      expect(find.text('New code'), findsNothing);
      await tap(tester, find.widgetWithText(FilledButton, 'I got it'));
      expect(find.text('Do you have the item?'), findsOneWidget);
      await tap(tester, find.widgetWithText(FilledButton, 'I got it'));
      expect(orders.calls.last, 'confirmReceipt:ready_for_handover');
      expect(find.text('Received'), findsWidgets);
    });

    testWidgets('cancels before purchase, with a reason', (tester) async {
      final FakeOrders orders = await open(tester, order: testOrder());
      await menu(tester, 'Cancel the order');
      final Finder yes = find.widgetWithText(FilledButton, 'Cancel the order');
      expect(tester.widget<FilledButton>(yes).onPressed, isNull);
      await tap(tester, find.text('My plans changed'));
      await tap(tester, yes);
      expect(orders.calls, <String>['cancel:traveler_accepted:changed_plans']);
      expect(find.text('Order cancelled.'), findsOneWidget);
    });

    testWidgets('an order that changed says so', (tester) async {
      final FakeOrders orders = await open(
        tester,
        order: testOrder(status: OrderStatus.delivered),
      );
      orders.failNext = const OrderFailure(OrderFailureCode.changed);
      await tap(tester, find.text('I got it'));
      await tap(tester, find.widgetWithText(FilledButton, 'I got it'));
      expect(
        find.text('This order just changed. Please look again.'),
        findsOneWidget,
      );
      expect(orders.byId('r1')!.status, OrderStatus.delivered);
    });
  });

  testWidgets('a loader shows while an action works, and no second tap', (
    tester,
  ) async {
    final FakeOrders orders = await open(
      tester,
      me: traveler,
      order: testOrder(me: traveler, status: OrderStatus.quoteAccepted),
    );
    orders.gate = Completer<void>();
    await tester.tap(find.text("I'll bring it"));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text("I'll bring it"), findsNothing);
    await tester.tap(find.byType(FilledButton).last, warnIfMissed: false);
    await tester.pump();
    expect(orders.calls, hasLength(1));
    orders.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  group('meeting point', () {
    testWidgets('the other person agrees to the version they saw', (
      tester,
    ) async {
      final FakeOrders orders = await open(
        tester,
        order: testOrder(meetingPoint: testMeeting()),
      );
      expect(find.text('City Center'), findsOneWidget);
      expect(
        find.text('Meet in a public place with people around.'),
        findsOneWidget,
      );
      await tap(tester, find.widgetWithText(FilledButton, 'Agree'));
      expect(orders.calls, <String>['agreeMeeting:3']);
      expect(find.text('You both agreed.'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Agree'), findsNothing);
    });

    testWidgets('suggests a listed place; contact details are refused', (
      tester,
    ) async {
      final FakeOrders orders = await open(tester, order: testOrder());
      await tap(tester, find.text('Suggest a meeting point'));
      // A public place only: this order is not "deliver to me".
      expect(find.text('My address'), findsNothing);
      final Finder send = find.widgetWithText(
        FilledButton,
        'Suggest a meeting point',
      );
      await tester.scrollUntilVisible(
        send,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tap(tester, send);
      expect(orders.calls, isEmpty);
      expect(find.text('Please check the marked fields.'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Villaggio Mall'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tap(tester, find.text('Villaggio Mall'));
      final Finder note = find.widgetWithText(TextField, 'Note (optional)');
      await tester.scrollUntilVisible(
        note,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(note, 'Call 55512345');
      await tap(tester, send);
      expect(orders.calls, isEmpty);
      await tester.enterText(note, 'Main gate');
      await tap(tester, send);
      expect(orders.calls, hasLength(1));
      expect(orders.lastMeeting!.placeId, isNotNull);
      expect(orders.lastMeeting!.address, isNull);
      expect(orders.lastMeeting!.note, 'Main gate');
      expect(find.text('Meeting point sent.'), findsOneWidget);
    });

    testWidgets('the customer types an address after purchase', (tester) async {
      final FakeOrders orders = await open(
        tester,
        order: testOrder(
          status: OrderStatus.itemPurchased,
          delivery: DeliveryMethod.deliverToCustomer,
        ),
        location: '$page/meeting',
      );
      expect(find.text('My address'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextField, 'Address'),
        'Zone 55, Street 10, Villa 3',
      );
      await tap(
        tester,
        find.widgetWithText(FilledButton, 'Suggest a meeting point'),
      );
      expect(orders.lastMeeting!.address, 'Zone 55, Street 10, Villa 3');
      expect(orders.lastMeeting!.placeId, isNull);
    });

    testWidgets('before purchase the address is explained, not offered', (
      tester,
    ) async {
      await open(
        tester,
        order: testOrder(delivery: DeliveryMethod.deliverToCustomer),
        location: '$page/meeting',
      );
      expect(find.text('My address'), findsNothing);
      expect(find.textContaining('after the item is bought'), findsOneWidget);
    });
  });

  group('problems', () {
    testWidgets('report, see it, take it back', (tester) async {
      final FakeOrders orders = await open(
        tester,
        order: testOrder(status: OrderStatus.itemPurchased),
      );
      await menu(tester, 'Report a problem');
      final Finder send = find.widgetWithText(FilledButton, 'Report a problem');
      await tap(tester, send);
      expect(find.text('Choose a reason.'), findsOneWidget);
      await tap(tester, find.text('Wrong item'));
      await tester.enterText(find.byType(TextField), 'Tea, not coffee');
      await tap(tester, send);
      expect(orders.calls, <String>[
        'openDispute:item_purchased:wrong_item:Tea, not coffee',
      ]);
      expect(find.text('On hold'), findsWidgets);

      await tap(tester, find.text('See the problem'));
      expect(find.text('You reported a problem.'), findsOneWidget);
      expect(find.text('Reason: wrong item'), findsOneWidget);
      await tap(tester, find.text('The problem is solved'));
      await tap(tester, find.text('The problem is solved'));
      expect(orders.calls.last, 'withdrawDispute');
      expect(orders.byId('r1')!.status, OrderStatus.itemPurchased);
    });

    testWidgets('the other person adds their side once', (tester) async {
      final FakeOrders orders = await open(
        tester,
        me: traveler,
        order: testOrder(
          me: traveler,
          status: OrderStatus.disputed,
          dispute: const OrderDispute(
            openedBy: RequestRole.customer,
            reason: DisputeReason.damaged,
            fromStatus: OrderStatus.itemPurchased,
          ),
        ),
        location: '$page/problem',
      );
      expect(find.text('The customer reported a problem.'), findsOneWidget);
      // Reasons about getting the item are for the customer.
      expect(find.text('Wrong item'), findsNothing);
      await tap(tester, find.text('Something else'));
      await tap(tester, find.widgetWithText(FilledButton, 'Send'));
      expect(orders.calls, <String>['addStatement:other:']);
      expect(find.text('You added your side.'), findsWidgets);
      expect(find.widgetWithText(FilledButton, 'Send'), findsNothing);
    });

    testWidgets('a system hold gives no cause', (tester) async {
      await open(
        tester,
        order: testOrder(
          status: OrderStatus.disputed,
          dispute: const OrderDispute(
            openedBy: null,
            fromStatus: OrderStatus.itemPurchased,
          ),
        ),
        location: '$page/problem',
      );
      expect(find.text('The order was put on hold.'), findsOneWidget);
      expect(find.textContaining('Reason:'), findsNothing);
      expect(find.widgetWithText(FilledButton, 'I got it'), findsOneWidget);
    });
  });

  group('finished and broken orders', () {
    testWidgets('expired: why it ended, no buttons', (tester) async {
      await open(
        tester,
        order: testOrder(status: OrderStatus.expired),
        closeReason: 'order_expired',
      );
      expect(find.text('The time ran out.'), findsOneWidget);
      expect(find.byTooltip('More options'), findsNothing);
      expect(find.text('Suggest a meeting point'), findsNothing);
    });

    testWidgets('completed: thank you, no buttons', (tester) async {
      await open(tester, order: testOrder(status: OrderStatus.completed));
      expect(find.text('This order is complete. Thank you!'), findsOneWidget);
      expect(find.byTooltip('More options'), findsNothing);
    });

    testWidgets('a stranger or a missing order: not available', (tester) async {
      await open(tester, location: '$page/handover');
      expect(find.text('This order is not available.'), findsOneWidget);
    });

    testWidgets('no connection: error, then retry works', (tester) async {
      final FakeOrders orders = FakeOrders(
        orders: <Order>[testOrder(status: OrderStatus.itemPurchased)],
      )..streamErrors = 1;
      await open(tester, fake: orders, location: '$page/problem');
      await tap(tester, find.text('Try again'));
      expect(find.text('What is the problem?'), findsOneWidget);
    });
  });

  testWidgets('Orders list: order status and "Your turn"', (tester) async {
    await open(
      tester,
      order: testOrder(status: OrderStatus.delivered),
      location: '/orders',
    );
    expect(find.text('Delivered'), findsOneWidget);
    expect(find.text('Your turn'), findsOneWidget);
    expect(find.text('Fee agreed'), findsNothing);
  });

  group('Arabic, right to left, 200 % text, small phone', () {
    Future<void> check(
      WidgetTester tester,
      Order order,
      String location, {
      RequestRole me = RequestRole.customer,
    }) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await open(
        tester,
        order: order,
        me: me,
        location: location,
        localeCode: 'ar',
        size: const Size(1080, 1920),
      );
      expect(tester.takeException(), isNull);
      final Finder list = find.byType(ListView).last;
      expect(Directionality.of(tester.element(list)), TextDirection.rtl);
      // Scroll through the whole page: nothing overflows further down.
      for (int i = 0; i < 12; i++) {
        await tester.drag(list, const Offset(0, -400), warnIfMissed: false);
        await tester.pump(const Duration(milliseconds: 200));
        expect(tester.takeException(), isNull);
      }
      await tester.pumpAndSettle();
    }

    for (final OrderStatus s in OrderStatus.values) {
      testWidgets('order page: ${s.name}', (tester) async {
        await check(
          tester,
          testOrder(
            me: traveler,
            status: s,
            meetingPoint: testMeeting(by: RequestRole.customer),
            dispute: s == OrderStatus.disputed
                ? const OrderDispute(openedBy: RequestRole.customer)
                : null,
          ),
          page,
          me: traveler,
        );
      });
    }

    testWidgets('code screen keeps the digits left to right', (tester) async {
      await check(
        tester,
        testOrder(status: OrderStatus.readyForHandover),
        '$page/handover',
      );
      await tester.drag(find.byType(ListView).last, const Offset(0, 5000));
      await tester.pumpAndSettle();
      expect(
        Directionality.of(tester.element(find.text('482 913'))),
        TextDirection.ltr,
      );
    });

    testWidgets('typing the code', (tester) async {
      await check(
        tester,
        testOrder(me: traveler, status: OrderStatus.readyForHandover),
        '$page/handover',
        me: traveler,
      );
    });

    testWidgets('meeting point', (tester) async {
      await check(
        tester,
        testOrder(
          status: OrderStatus.itemPurchased,
          delivery: DeliveryMethod.deliverToCustomer,
        ),
        '$page/meeting',
      );
    });

    testWidgets('problem form and open problem', (tester) async {
      await check(
        tester,
        testOrder(status: OrderStatus.itemPurchased),
        '$page/problem',
      );
    });

    testWidgets('open problem', (tester) async {
      await check(
        tester,
        testOrder(
          status: OrderStatus.disputed,
          dispute: const OrderDispute(
            openedBy: null,
            fromStatus: OrderStatus.itemPurchased,
          ),
        ),
        '$page/problem',
      );
    });
  });

  testWidgets('the code never goes to the clipboard or the page address', (
    tester,
  ) async {
    final List<MethodCall> clipboard = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (MethodCall c) async {
        if (c.method == 'Clipboard.setData') clipboard.add(c);
        return null;
      },
    );
    await open(
      tester,
      order: testOrder(status: OrderStatus.readyForHandover),
      location: '$page/handover',
    );
    expect(clipboard, isEmpty);
    expect(
      GoRouter.of(tester.element(find.byType(Scaffold).last)).state.uri
          .toString(),
      isNot(contains('482913')),
    );
  });
}
