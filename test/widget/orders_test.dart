import 'dart:async';

import 'package:bilmarra/features/orders/domain/order.dart';
import 'package:bilmarra/features/orders/domain/order_failure.dart';
import 'package:bilmarra/features/requests/domain/item_request.dart';
import 'package:bilmarra/features/trips/domain/place.dart';
import 'package:bilmarra/features/trips/domain/trip_enums.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_orders.dart';
import '../helpers/fake_requests.dart';
import '../helpers/sample_trip_repository.dart';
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
    SampleTripRepository? trips,
    bool settle = true,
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
      repository: trips,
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
            departure: o?.tripDepartureAt,
          ),
        ],
      ),
    );
    await passSplash(tester);
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(location);
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      // A loader is on the screen: it never settles.
      for (int i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
    }
    return orders;
  }

  Future<void> tap(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f.last);
    await tester.pumpAndSettle();
    await tester.tap(f.last);
    await tester.pumpAndSettle();
  }

  /// Scrolls to the last button of the meeting page.
  Future<void> toSend(WidgetTester tester) => tester.scrollUntilVisible(
    find.widgetWithText(FilledButton, 'Suggest a meeting point'),
    200,
    scrollable: find.byType(Scrollable).first,
  );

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

    testWidgets('the code was typed: back to the order with "Delivered."', (
      tester,
    ) async {
      final FakeOrders orders = await open(
        tester,
        order: testOrder(status: OrderStatus.readyForHandover),
      );
      await tap(tester, find.text('Show my code'));
      // Even when a question is open on top.
      await tap(tester, find.widgetWithText(FilledButton, 'I got it'));
      expect(find.text('Do you have the item?'), findsOneWidget);
      orders.put(testOrder(status: OrderStatus.delivered));
      await tester.pumpAndSettle();
      expect(find.text('Do you have the item?'), findsNothing);
      expect(find.text('482 913'), findsNothing);
      expect(find.text('Delivered.'), findsOneWidget);
      expect(find.text('Order'), findsOneWidget);
      expect(find.text('I got it'), findsOneWidget);
      expect(orders.calls, <String>['createCode']);
    });

    testWidgets('delivered while the page closes: only one page goes', (
      tester,
    ) async {
      final FakeOrders orders = await open(
        tester,
        order: testOrder(status: OrderStatus.readyForHandover),
      );
      await tap(tester, find.text('Show my code'));
      await tester.pageBack();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      orders.put(testOrder(status: OrderStatus.delivered));
      await tester.pumpAndSettle();
      expect(find.text('Order'), findsOneWidget);
      expect(find.text('I got it'), findsOneWidget);
    });

    testWidgets('a hold stops the code: a new one is asked for after it', (
      tester,
    ) async {
      final FakeOrders orders = await open(
        tester,
        order: testOrder(status: OrderStatus.readyForHandover),
      );
      await tap(tester, find.text('Show my code'));
      expect(find.text('482 913'), findsOneWidget);
      orders.put(testOrder(status: OrderStatus.disputed));
      await tester.pumpAndSettle();
      expect(find.text('482 913'), findsNothing);
      orders
        ..code = '000111'
        ..put(testOrder(status: OrderStatus.readyForHandover));
      await tester.pumpAndSettle();
      expect(find.text('482 913'), findsNothing);
      expect(find.text('000 111'), findsOneWidget);
      expect(orders.calls, <String>['createCode', 'createCode']);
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
      // The only action: a plain button.
      await tap(tester, find.text('Cancel the order'));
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
      await tap(tester, find.text('I got it'));
      // Meanwhile the traveler reports a problem.
      orders.put(testOrder(status: OrderStatus.disputed));
      await tap(tester, find.widgetWithText(FilledButton, 'I got it'));
      expect(
        find.text('This order just changed. Please look again.'),
        findsOneWidget,
      );
      expect(orders.byId('r1')!.status, OrderStatus.disputed);
      expect(find.text('On hold'), findsWidgets);
    });
  });

  group('a loader while waiting, one call, and it goes away', () {
    const String gotIt = 'I got it';
    const OrderDispute mine = OrderDispute(
      id: 'd',
      openedBy: RequestRole.customer,
      reason: DisputeReason.damaged,
      fromStatus: OrderStatus.itemPurchased,
    );
    final Order ready = testOrder(status: OrderStatus.readyForHandover);
    final Order held = testOrder(status: OrderStatus.disputed, dispute: mine);
    final Order bought = testOrder(status: OrderStatus.itemPurchased);
    Order mineAs(OrderStatus s, {OrderDispute? dispute}) =>
        testOrder(me: traveler, status: s, dispute: dispute);

    // Name, order, page, taps before the last one, the last tap, the call.
    final List<
      (
        String,
        Order,
        String,
        Future<void> Function(WidgetTester)?,
        String,
        String,
      )
    >
    table =
        <
          (
            String,
            Order,
            String,
            Future<void> Function(WidgetTester)?,
            String,
            String,
          )
        >[
          (
            'confirm',
            mineAs(OrderStatus.quoteAccepted),
            page,
            null,
            "I'll bring it",
            'advance',
          ),
          (
            'shopping',
            mineAs(OrderStatus.travelerAccepted),
            page,
            null,
            "I'm shopping",
            'advance',
          ),
          (
            'bought',
            mineAs(OrderStatus.shopping),
            page,
            (WidgetTester t) => tap(t, find.text('I bought it')),
            'I bought it',
            'advance',
          ),
          (
            'bought, second button',
            mineAs(OrderStatus.travelerAccepted),
            page,
            (WidgetTester t) => tap(t, find.text('I bought it')),
            'I bought it',
            'advance',
          ),
          (
            'here',
            mineAs(OrderStatus.itemPurchased),
            page,
            null,
            "I'm here",
            'advance',
          ),
          (
            'cancel',
            testOrder(),
            page,
            (WidgetTester t) async {
              await tap(t, find.text('Cancel the order'));
              await tap(t, find.text('My plans changed'));
            },
            'Cancel the order',
            'cancel',
          ),
          (
            'got it, from the menu',
            ready,
            page,
            (WidgetTester t) => menu(t, gotIt),
            gotIt,
            'confirmReceipt',
          ),
          (
            'got it',
            testOrder(status: OrderStatus.delivered),
            page,
            (WidgetTester t) => tap(t, find.text(gotIt)),
            gotIt,
            'confirmReceipt',
          ),
          (
            'agree',
            testOrder(meetingPoint: testMeeting()),
            page,
            null,
            'Agree',
            'agreeMeeting',
          ),
          (
            'send a meeting point',
            testOrder(meetingPoint: testMeeting(placeId: 'p1')),
            '$page/meeting',
            toSend,
            'Suggest a meeting point',
            'setMeeting',
          ),
          ('new code', ready, '$page/handover', null, 'New code', 'createCode'),
          (
            'got it on the code screen',
            ready,
            '$page/handover',
            (WidgetTester t) => tap(t, find.text(gotIt)),
            gotIt,
            'confirmReceipt',
          ),
          (
            'check the code',
            mineAs(OrderStatus.readyForHandover),
            '$page/handover',
            (WidgetTester t) => t.enterText(find.byType(TextField), '482913'),
            'Check the code',
            'submitCode',
          ),
          (
            'report',
            bought,
            '$page/problem',
            (WidgetTester t) => tap(t, find.text('Wrong item')),
            'Report a problem',
            'openDispute',
          ),
          (
            'add a side',
            mineAs(OrderStatus.disputed, dispute: mine),
            '$page/problem',
            (WidgetTester t) => tap(t, find.text('Something else')),
            'Send',
            'addStatement',
          ),
          (
            'take it back',
            held,
            '$page/problem',
            (WidgetTester t) => tap(t, find.text('The problem is solved')),
            'The problem is solved',
            'withdrawDispute',
          ),
          (
            'got it on the problem screen',
            held,
            '$page/problem',
            (WidgetTester t) => tap(t, find.text(gotIt)),
            gotIt,
            'confirmReceipt',
          ),
        ];
    for (final (
          String name,
          Order order,
          String location,
          Future<void> Function(WidgetTester)? before,
          String button,
          String call,
        )
        in table) {
      for (final bool fails in <bool>[false, true]) {
        testWidgets('$name${fails ? ', and it fails' : ''}', (tester) async {
          final FakeOrders orders = await open(
            tester,
            order: order,
            me: order.travelerId == 'test-user'
                ? traveler
                : RequestRole.customer,
            location: location,
          );
          await before?.call(tester);
          final Finder last = find.text(button).last;
          await tester.ensureVisible(last);
          await tester.pumpAndSettle();
          orders.calls.clear();
          orders.gate = Completer<void>();
          if (fails) {
            orders.failNext = const OrderFailure(OrderFailureCode.network);
          }
          await tester.tap(last);
          await tester.pump();
          // A question closes first.
          await tester.pump(const Duration(milliseconds: 400));
          expect(find.byType(CircularProgressIndicator), findsOneWidget);
          // Every button that sends something is off. These only open
          // another page or a question.
          const Set<String> openPages = <String>{
            'Suggest a meeting point',
            'Change',
            'Send the receipt photo',
            'Cancel the order',
          };
          final Finder buttons = find.byWidgetPredicate(
            (Widget w) => w is FilledButton || w is OutlinedButton,
          );
          expect(buttons, findsWidgets);
          for (final Element e in buttons.evaluate()) {
            if ((e.widget as ButtonStyleButton).onPressed == null) continue;
            final Text label = tester.widget<Text>(
              find.descendant(
                of: find.byWidget(e.widget),
                matching: find.byType(Text),
              ),
            );
            expect(
              openPages.contains(label.data) || label.data!.startsWith('Chat'),
              isTrue,
              reason: '"${label.data}" is still on',
            );
          }
          expect(find.byType(AlertDialog), findsNothing);
          expect(orders.calls, hasLength(1));
          expect(orders.calls.single, startsWith(call));
          orders.gate!.complete();
          await tester.pumpAndSettle();
          expect(find.byType(CircularProgressIndicator), findsNothing);
          expect(
            find.textContaining('No connection'),
            fails ? findsOneWidget : findsNothing,
          );
        });
      }
    }

    testWidgets('the first code', (tester) async {
      final FakeOrders orders = FakeOrders(orders: <Order>[ready])
        ..gate = Completer<void>();
      await open(
        tester,
        fake: orders,
        location: '$page/handover',
        settle: false,
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      orders.gate!.complete();
      await tester.pumpAndSettle();
      expect(find.text('482 913'), findsOneWidget);
      expect(orders.calls, <String>['createCode']);
    });

    testWidgets('the loader is on the button that was tapped', (tester) async {
      final FakeOrders orders = await open(
        tester,
        me: traveler,
        order: mineAs(OrderStatus.travelerAccepted),
      );
      await tap(tester, find.text('I bought it'));
      orders.gate = Completer<void>();
      await tester.tap(find.text('I bought it').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        find.descendant(
          of: find.byType(OutlinedButton),
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );
      expect(find.text("I'm shopping"), findsOneWidget);
      orders.gate!.complete();
      await tester.pumpAndSettle();
    });
  });

  group('loading and error on every page', () {
    final Order bought = testOrder(status: OrderStatus.itemPurchased);
    final Order ready = testOrder(status: OrderStatus.readyForHandover);
    for (final (String name, String location, Order order, String shown)
        in <(String, String, Order, String)>[
          ('order page', page, bought, 'Item bought'),
          ('code', '$page/handover', ready, '482 913'),
          ('meeting point', '$page/meeting', bought, 'Search for a place'),
          ('problem', '$page/problem', bought, 'What is the problem?'),
        ]) {
      testWidgets('$name: loader, then the page', (tester) async {
        final FakeOrders orders = FakeOrders(orders: <Order>[order])
          ..streamGate = Completer<void>();
        await open(tester, fake: orders, location: location, settle: false);
        expect(find.byType(CircularProgressIndicator), findsWidgets);
        expect(find.text(shown), findsNothing);
        orders.streamGate!.complete();
        await tester.pumpAndSettle();
        expect(find.text(shown), findsWidgets);
      });

      testWidgets('$name: no connection, then retry works', (tester) async {
        // The order page asks twice (its card and its buttons share one).
        final FakeOrders orders = FakeOrders(orders: <Order>[order])
          ..streamErrors = 1;
        await open(tester, fake: orders, location: location);
        expect(find.text(shown), findsNothing);
        await tap(tester, find.text('Try again'));
        expect(find.text(shown), findsWidgets);
      });
    }

    testWidgets('only the progress list fails: the order still shows', (
      tester,
    ) async {
      final FakeOrders orders = FakeOrders(orders: <Order>[bought])
        ..eventErrors = 1;
      await open(tester, fake: orders);
      expect(find.text('Item bought'), findsOneWidget);
      await tap(tester, find.text('Try again'));
      expect(find.text('Try again'), findsNothing);
      expect(find.text('Item bought'), findsNWidgets(2));
    });

    testWidgets('places: loading, error, retry, nothing found', (tester) async {
      final _SlowPlaces trips = _SlowPlaces();
      await open(
        tester,
        order: bought,
        location: '$page/meeting',
        trips: trips,
        settle: false,
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      trips.wait.completeError(StateError('offline'));
      await tester.pumpAndSettle();
      trips.wait = Completer<void>()..complete();
      await tap(tester, find.text('Try again'));
      expect(find.text('Villaggio Mall'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextField, 'Search for a place'),
        'zzzz',
      );
      await tester.pumpAndSettle();
      expect(find.text('No place found.'), findsOneWidget);
    });
  });

  group('time', () {
    tearDown(() => kTestClockOffset = Duration.zero);

    testWidgets('the phone slept: shopping is open when the app comes back', (
      tester,
    ) async {
      await open(
        tester,
        me: traveler,
        order: testOrder(
          me: traveler,
          departure: FakeOrders.now.add(const Duration(hours: 6)),
        ),
      );
      kTestClockOffset = const Duration(hours: 5, minutes: 10);
      for (final AppLifecycleState s in <AppLifecycleState>[
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, "I'm shopping"),
            )
            .onPressed,
        isNotNull,
      );
    });

    testWidgets('shopping is off until 1 hour before the trip, then opens', (
      tester,
    ) async {
      final Order early = testOrder(
        me: traveler,
        departure: FakeOrders.now.add(const Duration(hours: 2)),
      );
      await open(tester, me: traveler, order: early);
      FilledButton shop() => tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, "I'm shopping"),
      );
      expect(shop().onPressed, isNull);
      expect(find.text('I bought it'), findsNothing);
      expect(find.text('Your turn'), findsNothing);
      expect(find.textContaining('1 hour before the trip'), findsOneWidget);
      kTestClockOffset = const Duration(hours: 1, seconds: 1);
      await tester.pump(const Duration(hours: 1, seconds: 1));
      await tester.pumpAndSettle();
      expect(shop().onPressed, isNotNull);
      expect(find.text('Your turn'), findsOneWidget);
    });

    testWidgets('the page shows by itself that the time is over', (
      tester,
    ) async {
      await open(
        tester,
        me: traveler,
        order: testOrder(me: traveler, status: OrderStatus.quoteAccepted),
      );
      kTestClockOffset = const Duration(hours: 8, seconds: 1);
      await tester.pump(const Duration(hours: 8, seconds: 1));
      await tester.pumpAndSettle();
      expect(find.textContaining('Time is over'), findsOneWidget);
      expect(find.text("I'll bring it"), findsNothing);
      // The only thing left is a plain button, not a hidden menu.
      expect(find.byTooltip('More options'), findsNothing);
      expect(
        find.widgetWithText(OutlinedButton, 'Cancel the order'),
        findsOneWidget,
      );
    });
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
      // A label with a check mark, not small text (owner's phone check).
      expect(
        find.descendant(
          of: find
              .ancestor(
                of: find.text('You both agreed.'),
                matching: find.byType(DecoratedBox),
              )
              .first,
          matching: find.byIcon(Icons.check_circle),
        ),
        findsOneWidget,
      );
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

    testWidgets('a time that has passed is refused', (tester) async {
      final FakeOrders orders = await open(
        tester,
        order: testOrder(
          meetingPoint: testMeeting(
            placeId: 'p1',
            meetAt: FakeOrders.now.subtract(const Duration(minutes: 1)),
          ),
        ),
        location: '$page/meeting',
      );
      final Finder send = find.widgetWithText(
        FilledButton,
        'Suggest a meeting point',
      );
      await toSend(tester);
      await tap(tester, send);
      expect(find.text('Choose a later time.'), findsOneWidget);
      expect(orders.calls, isEmpty);
      await tap(tester, find.byTooltip('Remove the time'));
      expect(find.text('Choose a time'), findsOneWidget);
      await tap(tester, send);
      expect(orders.lastMeeting!.meetAt, isNull);
    });

    testWidgets('changing an agreed place asks the other person again', (
      tester,
    ) async {
      final FakeOrders orders = await open(
        tester,
        order: testOrder(meetingPoint: testMeeting(agreed: true)),
      );
      await tap(tester, find.text('Change'));
      await tap(tester, find.text('Villaggio Mall'));
      await toSend(tester);
      await tap(
        tester,
        find.widgetWithText(FilledButton, 'Suggest a meeting point'),
      );
      expect(orders.byId('r1')!.meetingPoint!.version, 4);
      expect(
        find.text('Waiting for the other person to agree.'),
        findsOneWidget,
      );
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
      // A public place is the first choice.
      expect(find.widgetWithText(TextField, 'Address'), findsNothing);
      await tap(tester, find.text('My address'));
      expect(find.textContaining('Meet in a public place'), findsNothing);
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
      expect(find.text('Problem reported. The order is on hold.'), findsOne);
      expect(find.text('On hold'), findsWidgets);

      await tap(tester, find.text('See the problem'));
      expect(find.text('You reported a problem.'), findsOneWidget);
      expect(find.text('Reason: wrong item'), findsOneWidget);
      await tap(tester, find.text('The problem is solved'));
      await tap(tester, find.text('The problem is solved'));
      expect(orders.calls.last, 'withdrawDispute:d2');
      expect(find.text('The order continues.'), findsOneWidget);
      expect(find.text('What is the problem?'), findsNothing);
      expect(orders.byId('r1')!.status, OrderStatus.itemPurchased);
    });

    testWidgets('the traveler reports: only their reasons', (tester) async {
      final FakeOrders orders = await open(
        tester,
        me: traveler,
        order: testOrder(me: traveler, status: OrderStatus.itemPurchased),
        location: '$page/problem',
      );
      expect(find.text('I did not get the item'), findsNothing);
      await tap(tester, find.text('The other person did not come'));
      await tap(tester, find.widgetWithText(FilledButton, 'Report a problem'));
      expect(orders.byId('r1')!.dispute!.openedBy, traveler);
      expect(find.text('Problem reported. The order is on hold.'), findsOne);
    });

    testWidgets('the live order changes before the answer: still the message, '
        'never an empty form', (tester) async {
      const OrderDispute mine = OrderDispute(
        id: 'd',
        openedBy: RequestRole.customer,
        fromStatus: OrderStatus.itemPurchased,
      );
      final FakeOrders orders = await open(
        tester,
        order: testOrder(status: OrderStatus.disputed, dispute: mine),
      );
      await tap(tester, find.text('See the problem'));
      await tap(tester, find.text('The problem is solved'));
      orders.gate = Completer<void>();
      await tester.tap(find.text('The problem is solved').last);
      await tester.pump();
      orders.put(testOrder(status: OrderStatus.itemPurchased));
      await tester.pumpAndSettle();
      expect(find.text('The order continues.'), findsOneWidget);
      expect(find.text('What is the problem?'), findsNothing);
      expect(find.text('Item bought'), findsWidgets);
      orders.gate!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('the other person reports while I write: I see it', (
      tester,
    ) async {
      final FakeOrders orders = await open(
        tester,
        order: testOrder(status: OrderStatus.itemPurchased),
        location: '$page/problem',
      );
      await tap(tester, find.byType(RadioListTile<DisputeReason>).first);
      await tester.enterText(find.byType(TextField), 'The box is open');
      orders.put(
        testOrder(
          status: OrderStatus.disputed,
          dispute: const OrderDispute(id: 'd', openedBy: traveler),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('The traveler reported a problem.'), findsOneWidget);
      // My words and my reason are still there, now as my side (BLM-T-0081).
      expect(find.text('The box is open'), findsOneWidget);
      await tap(tester, find.widgetWithText(FilledButton, 'Send'));
      expect(orders.calls.last, startsWith('addStatement:'));
      expect(orders.calls.last, endsWith(':The box is open'));
    });

    testWidgets('the reporter is not told that they added a side', (
      tester,
    ) async {
      await open(
        tester,
        order: testOrder(
          status: OrderStatus.disputed,
          dispute: const OrderDispute(
            id: 'd',
            openedBy: RequestRole.customer,
            reason: DisputeReason.payment,
            fromStatus: OrderStatus.delivered,
            customerAnswered: true,
          ),
        ),
        location: '$page/problem',
      );
      expect(find.text('You reported a problem.'), findsOneWidget);
      expect(find.text('You added your side.'), findsNothing);
      expect(find.text('The problem is solved'), findsOneWidget);
    });

    testWidgets('the other person adds their side once', (tester) async {
      final FakeOrders orders = await open(
        tester,
        me: traveler,
        order: testOrder(
          me: traveler,
          status: OrderStatus.disputed,
          dispute: const OrderDispute(
            id: 'd',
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
            id: 'd',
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

    for (final (OrderStatus s, RequestRole who) in <(OrderStatus, RequestRole)>[
      for (final OrderStatus s in OrderStatus.values)
        for (final RequestRole who in RequestRole.values) (s, who),
    ]) {
      testWidgets('order page: ${s.name}, ${who.name}', (tester) async {
        await check(
          tester,
          testOrder(
            me: who,
            status: s,
            meetingPoint: testMeeting(by: RequestRole.customer),
            dispute: s == OrderStatus.disputed
                ? const OrderDispute(id: 'd', openedBy: RequestRole.customer)
                : null,
          ),
          page,
          me: who,
        );
      });
    }

    for (final (String name, Order order, List<String> taps)
        in <(String, Order, List<String>)>[
          ('cancel', testOrder(), <String>['إلغاء الطلب', 'تغيّرت خططي']),
          (
            'bought',
            testOrder(me: traveler, status: OrderStatus.shopping),
            <String>['اشتريته'],
          ),
          (
            'got it',
            testOrder(status: OrderStatus.delivered),
            <String>['استلمته'],
          ),
        ]) {
      testWidgets('question: $name', (tester) async {
        await check(
          tester,
          order,
          page,
          me: order.travelerId == 'test-user' ? traveler : RequestRole.customer,
        );
        for (final String t in taps) {
          await tap(tester, find.text(t));
        }
        expect(find.byType(AlertDialog), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('no more codes', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await open(
        tester,
        fake: FakeOrders(
          orders: <Order>[testOrder(status: OrderStatus.readyForHandover)],
        )..failNext = const OrderFailure(OrderFailureCode.codeLocked),
        location: '$page/handover',
        localeCode: 'ar',
        size: const Size(1080, 1920),
      );
      expect(find.textContaining('ما في رموز أكثر'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Orders list', (tester) async {
      await check(tester, testOrder(status: OrderStatus.delivered), '/orders');
      expect(find.text('دورك'), findsOneWidget);
    });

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

    testWidgets('problem form', (tester) async {
      await check(
        tester,
        testOrder(status: OrderStatus.itemPurchased),
        '$page/problem',
      );
    });

    testWidgets('question: take the problem back', (tester) async {
      await check(
        tester,
        testOrder(
          status: OrderStatus.disputed,
          dispute: const OrderDispute(
            id: 'd',
            openedBy: RequestRole.customer,
            fromStatus: OrderStatus.itemPurchased,
          ),
        ),
        '$page/problem',
      );
      await tap(tester, find.byType(FilledButton));
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('question: report a problem from the order page', (
      tester,
    ) async {
      await check(tester, testOrder(status: OrderStatus.delivered), page);
      await tap(tester, find.byTooltip('خيارات أكثر'));
      expect(tester.takeException(), isNull);
    });

    testWidgets('open problem', (tester) async {
      await check(
        tester,
        testOrder(
          status: OrderStatus.disputed,
          dispute: const OrderDispute(
            id: 'd',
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
    expect(find.text('482 913'), findsOneWidget);
    expect(clipboard, isEmpty);
    expect(
      GoRouter.of(tester.element(find.byType(Scaffold).last)).state.uri
          .toString(),
      isNot(contains('482913')),
    );
  });
}

/// Places that come when the test says so.
class _SlowPlaces extends SampleTripRepository {
  _SlowPlaces() : super(clock: () => FakeOrders.now);

  Completer<void> wait = Completer<void>();

  @override
  Future<List<Place>> fetchPlaces() async {
    await wait.future;
    return super.fetchPlaces();
  }
}
