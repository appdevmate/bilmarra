import 'dart:async';

import 'package:bilmarra/features/requests/domain/item_request.dart';
import 'package:bilmarra/features/requests/domain/request_failure.dart';
import 'package:bilmarra/features/requests/presentation/request_details_screen.dart';
import 'package:bilmarra/features/requests/presentation/requests_screen.dart';
import 'package:bilmarra/features/trips/domain/trip.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_requests.dart';
import '../helpers/fakes.dart';
import '../helpers/sample_trip_repository.dart';
import '../helpers/trip_builders.dart';
import '../helpers/test_app.dart';

/// Phase 5: request form, request page (each side, each state), Requests
/// tab, the trip owner's Requests button, Arabic RTL and large text.
void main() {
  Future<void> go(WidgetTester tester, String location) async {
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(location);
    await tester.pumpAndSettle();
  }

  // The page list, not a text field's own inner scroll area.
  Finder pageList() => find
      .descendant(
        of: find.byType(ListView).last,
        matching: find.byType(Scrollable),
      )
      .first;

  Future<void> scrollTo(WidgetTester tester, Finder f) async {
    await tester.scrollUntilVisible(f, 200, scrollable: pageList());
    await tester.pumpAndSettle();
  }

  Future<void> start(
    WidgetTester tester, {
    FakeRequestsRepository? requests,
    String localeCode = 'en',
    bool withPhone = true,
    FakeAuthRepository? auth,
    FakeProfileRepository? profiles,
  }) async {
    await pumpBilmarraApp(
      tester,
      signedIn: true,
      withPhone: withPhone,
      requests: requests,
      localeCode: localeCode,
      auth: auth,
      profiles: profiles,
    );
    await passSplash(tester);
  }

  Future<void> typeIn(WidgetTester tester, String label, String text) async {
    final Finder f = find.widgetWithText(TextField, label);
    await scrollTo(tester, f);
    await tester.enterText(f, text);
    await tester.pumpAndSettle();
  }

  Future<void> fillForm(WidgetTester tester) async {
    await typeIn(tester, 'Item name', 'Starbucks coffee');
    await typeIn(tester, 'Quantity', '2');
    await typeIn(tester, 'Estimated item price (QAR)', '40');
    await typeIn(tester, 'Maximum budget (QAR)', '50');
  }

  Future<void> confirmAllowedAndSend(WidgetTester tester) async {
    await scrollTo(tester, find.byType(CheckboxListTile));
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Send request'));
    await tester.tap(find.text('Send request'));
    await tester.pumpAndSettle();
  }

  group('Request form', () {
    testWidgets('Ask opens the form; an empty send shows field errors', (
      WidgetTester tester,
    ) async {
      final FakeRequestsRepository requests = FakeRequestsRepository();
      await start(tester, requests: requests);
      await go(tester, '/trips/sample_trip_1');
      await tester.tap(find.text('Ask Them to Bring It'));
      await tester.pumpAndSettle();
      expect(find.text('Ask them to bring it'), findsOneWidget);
      expect(find.textContaining('Sample data'), findsWidgets);
      // The trip's only hand-over way is chosen for the user.
      await scrollTo(tester, find.byType(ChoiceChip));
      expect(
        tester.widget<ChoiceChip>(find.byType(ChoiceChip)).selected,
        isTrue,
      );

      await scrollTo(tester, find.text('Send request'));
      await tester.tap(find.text('Send request'));
      await tester.pumpAndSettle();
      expect(find.text('Please check the marked fields.'), findsOneWidget);
      expect(requests.calls, isEmpty);
      await tester.scrollUntilVisible(
        find.text('Item name'),
        -200,
        scrollable: pageList(),
      );
      expect(find.text('Required'), findsWidgets);
    });

    testWidgets('budget below price and contact details are refused', (
      WidgetTester tester,
    ) async {
      final FakeRequestsRepository requests = FakeRequestsRepository();
      await start(tester, requests: requests);
      await go(tester, '/trips/sample_trip_1/request');
      await fillForm(tester);
      await tester.scrollUntilVisible(
        find.widgetWithText(TextField, 'Description (optional)'),
        -200,
        scrollable: pageList(),
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Description (optional)'),
        'whatsapp 55512345',
      );
      await typeIn(tester, 'Maximum budget (QAR)', '30');
      await confirmAllowedAndSend(tester);
      expect(requests.calls, isEmpty);
      await tester.scrollUntilVisible(
        find.text('Item name'),
        -200,
        scrollable: pageList(),
      );
      expect(
        find.text('The budget must be at least the item price.'),
        findsOneWidget,
      );
      expect(
        find.text('No phone numbers, emails, links or social media names.'),
        findsOneWidget,
      );
    });

    testWidgets('a valid form sends once and opens the new request', (
      WidgetTester tester,
    ) async {
      final FakeRequestsRepository requests = FakeRequestsRepository()
        ..gate = Completer<void>();
      await start(tester, requests: requests);
      await go(tester, '/trips/sample_trip_1/request');
      await fillForm(tester);
      // Fee starts at the traveler's minimum (10 QAR on this trip).
      final Finder feeField = find.widgetWithText(
        TextField,
        'Your suggested fee (QAR)',
      );
      await scrollTo(tester, feeField);
      expect(tester.widget<TextField>(feeField).controller!.text, '10');
      await scrollTo(tester, find.textContaining('About 50'));

      await scrollTo(tester, find.byType(CheckboxListTile));
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pumpAndSettle();
      await scrollTo(tester, find.text('Send request'));
      await tester.tap(find.text('Send request'));
      await tester.pump();
      // Busy: a second tap does nothing.
      await tester.tap(
        find.byType(CircularProgressIndicator).last,
        warnIfMissed: false,
      );
      await tester.pump();
      requests.gate!.complete();
      requests.gate = null;
      await tester.pumpAndSettle();

      expect(requests.calls, <String>['create']);
      final Map<String, Object?> p = requests.created.single;
      expect(p['tripId'], 'sample_trip_1');
      expect(p['itemName'], 'Starbucks coffee');
      expect(p['quantity'], 2);
      expect(p['suggestedFeeQar'], 10);
      expect(p['deliveryMethod'], 'meetPublic');
      expect(p['allowedItemConfirmed'], isTrue);
      expect(find.byType(RequestDetailsScreen), findsOneWidget);
      expect(find.text('Request sent.'), findsOneWidget);
      expect(find.text('Sent'), findsWidgets);
    });

    testWidgets('a backend refusal shows its message and keeps the form', (
      WidgetTester tester,
    ) async {
      final FakeRequestsRepository requests = FakeRequestsRepository()
        ..failNext = const RequestFailure(RequestFailureCode.openRequestOnTrip);
      await start(tester, requests: requests);
      await go(tester, '/trips/sample_trip_1/request');
      await fillForm(tester);
      await confirmAllowedAndSend(tester);
      expect(
        find.text('You already have an open request on this trip.'),
        findsOneWidget,
      );
      expect(find.text('Ask them to bring it'), findsOneWidget);
    });

    testWidgets('a full trip cannot be asked from a direct link', (
      WidgetTester tester,
    ) async {
      await start(tester);
      await go(tester, '/trips/sample_trip_6/request');
      expect(find.text("You can't ask on this trip now."), findsOneWidget);
      expect(find.text('Send request'), findsNothing);
    });

    testWidgets('a guest opening the form goes to sign-in', (
      WidgetTester tester,
    ) async {
      await pumpBilmarraApp(tester);
      await passSplash(tester);
      await go(tester, '/trips/sample_trip_1/request');
      expect(find.text('Send request'), findsNothing);
      expect(find.text('Ask them to bring it'), findsNothing);
    });
  });

  group('Request page', () {
    testWidgets('traveler: opening marks it seen; accept records the fee', (
      WidgetTester tester,
    ) async {
      final FakeRequestsRepository requests = FakeRequestsRepository(
        requests: <ItemRequest>[
          testRequest(customer: 'sara-2', traveler: 'test-user', fee: 12),
        ],
      );
      await start(tester, requests: requests);
      await go(tester, '/orders/requests/r1');
      expect(requests.calls, contains('markSeen'));
      expect(find.text('Seen by the traveler'), findsWidgets);
      expect(find.text('Offer on the table: 12 QAR'), findsOneWidget);
      expect(find.text('Starbucks coffee'), findsOneWidget);

      await tester.tap(find.text('Accept 12 QAR'));
      await tester.pumpAndSettle();
      expect(find.text('Agree on 12 QAR?'), findsOneWidget);
      expect(find.textContaining('does not handle payments'), findsWidgets);
      await tester.tap(find.text('Agree'));
      await tester.pumpAndSettle();
      expect(requests.calls.last, 'accept');
      expect(requests.byId('r1')!.agreedFeeQar, 12);
      expect(find.text('Fee agreed: 12 QAR'), findsOneWidget);
      expect(find.text('Accept 12 QAR'), findsNothing);
      // Either side may still cancel an agreed request.
      expect(find.text('Cancel request'), findsOneWidget);
    });

    testWidgets('traveler: counter-offer checks the fee, then sends', (
      WidgetTester tester,
    ) async {
      final FakeRequestsRepository requests = FakeRequestsRepository(
        requests: <ItemRequest>[
          testRequest(
            customer: 'sara-2',
            traveler: 'test-user',
            status: RequestStatus.reviewing,
          ),
        ],
      );
      await start(tester, requests: requests);
      await go(tester, '/orders/requests/r1');
      await tester.tap(find.text('Offer another fee'));
      await tester.pumpAndSettle();
      expect(find.text('9 offers left'), findsOneWidget);
      final Finder fee = find.widgetWithText(TextField, 'Fee (QAR)');
      await tester.enterText(fee, '2000');
      await tester.tap(find.text('Send offer'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a whole number from 0 to 1000'), findsOneWidget);
      expect(requests.calls, isNot(contains('makeOffer')));

      await tester.enterText(fee, '15');
      await tester.enterText(
        find.widgetWithText(TextField, 'Short note (optional)'),
        'Busy day',
      );
      await tester.tap(find.text('Send offer'));
      await tester.pumpAndSettle();
      expect(requests.calls.last, 'makeOffer');
      expect(find.text('Offer sent.'), findsOneWidget);
      expect(find.text('Agreeing the fee'), findsWidgets);
      expect(
        find.textContaining(
          'Waiting for the other person to answer your offer.',
        ),
        findsOneWidget,
      );
      // The traveler cannot accept their own offer.
      expect(find.textContaining('Accept'), findsNothing);
    });

    testWidgets('traveler: decline with a reason closes the request', (
      WidgetTester tester,
    ) async {
      final FakeRequestsRepository requests = FakeRequestsRepository(
        requests: <ItemRequest>[
          testRequest(customer: 'sara-2', traveler: 'test-user'),
        ],
      );
      await start(tester, requests: requests);
      await go(tester, '/orders/requests/r1');
      await tester.tap(find.text('Decline'));
      await tester.pumpAndSettle();
      expect(find.text('Decline this request?'), findsOneWidget);
      await tester.tap(find.text('The hand-over is too far for me'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Decline'));
      await tester.pumpAndSettle();
      expect(requests.calls.last, 'decline:too_far');
      expect(find.text('Declined'), findsWidgets);
      expect(find.text('The traveler declined this request.'), findsOneWidget);
      expect(find.text('Offer another fee'), findsNothing);
    });

    testWidgets('customer: waits for the traveler; cancel asks first', (
      WidgetTester tester,
    ) async {
      final FakeRequestsRepository requests = FakeRequestsRepository(
        requests: <ItemRequest>[testRequest()],
      );
      await start(tester, requests: requests);
      await go(tester, '/orders/requests/r1');
      expect(requests.calls, isNot(contains('markSeen')));
      expect(
        find.textContaining(
          'Waiting for the other person to answer your offer.',
        ),
        findsOneWidget,
      );
      expect(find.text('Decline'), findsNothing);
      expect(find.textContaining('Accept'), findsNothing);

      await tester.tap(find.text('Cancel request'));
      await tester.pumpAndSettle();
      expect(find.text('Cancel this request?'), findsOneWidget);
      await tester.tap(find.text('Keep it'));
      await tester.pumpAndSettle();
      expect(requests.calls, isNot(contains('cancel')));

      await tester.tap(find.text('Cancel request'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Cancel request'),
        ),
      );
      await tester.pumpAndSettle();
      expect(requests.calls.last, 'cancel');
      expect(find.text('Cancelled'), findsWidgets);
      await scrollTo(tester, find.text('Request again'));
      expect(find.text('Request again'), findsOneWidget);
    });

    testWidgets('customer: accepts the traveler\'s counter-offer', (
      WidgetTester tester,
    ) async {
      final FakeRequestsRepository requests = FakeRequestsRepository(
        requests: <ItemRequest>[
          testRequest(
            status: RequestStatus.negotiating,
            openBy: RequestRole.traveler,
            fee: 15,
            offerCount: 2,
          ),
        ],
      );
      await start(tester, requests: requests);
      await go(tester, '/orders/requests/r1');
      await scrollTo(
        tester,
        find.textContaining('The traveler offered 15 QAR'),
      );
      await tester.tap(find.text('Accept 15 QAR'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Agree'));
      await tester.pumpAndSettle();
      expect(requests.byId('r1')!.agreedFeeQar, 15);
      await tester.scrollUntilVisible(
        find.text('Fee agreed: 15 QAR'),
        -200,
        scrollable: pageList(),
      );
    });

    testWidgets('a changed offer shows its message and no agreement', (
      WidgetTester tester,
    ) async {
      final FakeRequestsRepository requests = FakeRequestsRepository(
        requests: <ItemRequest>[
          testRequest(customer: 'sara-2', traveler: 'test-user'),
        ],
      )..failNext = null;
      await start(tester, requests: requests);
      await go(tester, '/orders/requests/r1');
      requests.failNext = const RequestFailure(RequestFailureCode.offerChanged);
      await tester.tap(find.text('Accept 10 QAR'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Agree'));
      await tester.pumpAndSettle();
      expect(
        find.text('The offer changed. Please check it again.'),
        findsOneWidget,
      );
      expect(requests.byId('r1')!.agreedFeeQar, isNull);
    });

    testWidgets('an expired offer cannot be accepted', (
      WidgetTester tester,
    ) async {
      final FakeRequestsRepository requests = FakeRequestsRepository(
        requests: <ItemRequest>[
          testRequest(
            customer: 'sara-2',
            traveler: 'test-user',
            expires: kTestNow.subtract(const Duration(minutes: 1)),
          ),
        ],
      );
      await start(tester, requests: requests);
      await go(tester, '/orders/requests/r1');
      expect(find.textContaining('Accept'), findsNothing);
      expect(find.text('Offer another fee'), findsNothing);
      expect(find.text('Decline'), findsOneWidget);
    });

    testWidgets('someone else\'s request is not available', (
      WidgetTester tester,
    ) async {
      final FakeRequestsRepository requests = FakeRequestsRepository(
        requests: <ItemRequest>[
          testRequest(customer: 'other-1', traveler: 'other-2'),
        ],
      );
      await start(tester, requests: requests);
      await go(tester, '/orders/requests/r1');
      expect(find.text('This request is not available.'), findsOneWidget);
      expect(find.text('Starbucks coffee'), findsNothing);
      await go(tester, '/orders/requests/missing');
      expect(find.text('This request is not available.'), findsOneWidget);
    });

    testWidgets('the product link shows only its host and can be copied', (
      WidgetTester tester,
    ) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall call) async {
          if (call.method == 'Clipboard.setData') {
            copied =
                (call.arguments as Map<Object?, Object?>)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      final FakeRequestsRepository requests = FakeRequestsRepository(
        requests: <ItemRequest>[
          testRequest(url: 'https://www.shop.qa/coffee?id=12'),
        ],
      );
      await start(tester, requests: requests);
      await go(tester, '/orders/requests/r1');
      await scrollTo(tester, find.text('Link: www.shop.qa'));
      expect(find.textContaining('coffee?id=12'), findsNothing);
      await tester.tap(find.text('Copy link'));
      await tester.pumpAndSettle();
      expect(copied, 'https://www.shop.qa/coffee?id=12');
      expect(
        find.text('Link copied. Check it before you open it.'),
        findsOneWidget,
      );
    });

    testWidgets('a deleted customer shows as "Deleted user"', (
      WidgetTester tester,
    ) async {
      final ItemRequest base = testRequest(
        customer: 'gone',
        traveler: 'test-user',
        status: RequestStatus.cancelled,
        closeReason: 'account_deleted',
        name: null,
      );
      final ItemRequest r = ItemRequest(
        id: base.id,
        tripId: base.tripId,
        customerId: base.customerId,
        travelerId: base.travelerId,
        item: const RequestItem(quantity: 1, altAllowed: false),
        estimatedPriceQar: base.estimatedPriceQar,
        maxBudgetQar: base.maxBudgetQar,
        deliveryMethod: base.deliveryMethod,
        status: base.status,
        closeReason: base.closeReason,
        currentFeeQar: base.currentFeeQar,
        offerCount: base.offerCount,
        trip: base.trip,
        customer: const PersonSummary(deleted: true),
        updatedAt: base.updatedAt,
      );
      await start(
        tester,
        requests: FakeRequestsRepository(requests: <ItemRequest>[r]),
      );
      await go(tester, '/orders/requests/r1');
      expect(find.text('Details removed'), findsOneWidget);
      expect(find.textContaining('Deleted user'), findsOneWidget);
      expect(find.text('An account was deleted.'), findsOneWidget);
    });
  });

  group('Requests tab', () {
    testWidgets('both lists show their empty states', (
      WidgetTester tester,
    ) async {
      await start(tester);
      await tester.tap(find.text('Orders').last);
      await tester.pumpAndSettle();
      expect(find.byType(RequestsScreen), findsOneWidget);
      expect(find.text('You have not asked anyone yet.'), findsOneWidget);
      await tester.tap(find.text('For my trips'));
      await tester.pumpAndSettle();
      expect(find.text('No requests for your trips yet.'), findsOneWidget);
    });

    testWidgets('sent and received requests are split; a card opens it', (
      WidgetTester tester,
    ) async {
      final FakeRequestsRepository requests = FakeRequestsRepository(
        requests: <ItemRequest>[
          testRequest(id: 'mine', name: 'Coffee for me'),
          testRequest(
            id: 'theirs',
            customer: 'sara-2',
            traveler: 'test-user',
            name: 'Dates box',
          ),
        ],
      );
      await start(tester, requests: requests);
      await go(tester, '/orders');
      expect(find.text('Coffee for me'), findsOneWidget);
      expect(find.text('Dates box'), findsNothing);
      await tester.tap(find.text('For my trips'));
      await tester.pumpAndSettle();
      expect(find.text('Dates box'), findsOneWidget);
      expect(find.text('Coffee for me'), findsNothing);
      await tester.tap(find.text('Dates box'));
      await tester.pumpAndSettle();
      expect(find.byType(RequestDetailsScreen), findsOneWidget);
    });

    testWidgets('more than 20 requests load with "Load more"', (
      WidgetTester tester,
    ) async {
      final List<ItemRequest> many = <ItemRequest>[
        for (int i = 0; i < 23; i++)
          testRequest(id: 'r$i', name: 'Item number $i'),
      ];
      await start(tester, requests: FakeRequestsRepository(requests: many));
      await go(tester, '/orders');
      final Finder more = find.text('Load more');
      await scrollTo(tester, more);
      await tester.tap(more);
      await tester.pumpAndSettle();
      expect(find.byType(RequestCard), findsAtLeastNWidgets(1));
      final int shown = tester.widgetList(find.byType(RequestCard)).length;
      await scrollTo(tester, find.byType(RequestCard).last);
      expect(
        tester.widgetList(find.byType(RequestCard)).length,
        greaterThanOrEqualTo(shown),
      );
      expect(find.text('Load more'), findsNothing);
    });
  });

  group('Arabic and large text', () {
    testWidgets('the request page works in Arabic RTL at 2x text', (
      WidgetTester tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final FakeRequestsRepository requests = FakeRequestsRepository(
        requests: <ItemRequest>[
          testRequest(customer: 'sara-2', traveler: 'test-user'),
        ],
      );
      await start(tester, requests: requests, localeCode: 'ar');
      await go(tester, '/orders/requests/r1');
      expect(tester.takeException(), isNull);
      expect(
        Directionality.of(tester.element(find.byType(RequestDetailsScreen))),
        TextDirection.rtl,
      );
      expect(find.textContaining('رفض'), findsWidgets);
    });

    testWidgets('the form can be sent in Arabic at 2x text', (
      WidgetTester tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final FakeRequestsRepository requests = FakeRequestsRepository();
      await start(tester, requests: requests, localeCode: 'ar');
      await go(tester, '/trips/sample_trip_1/request');
      expect(tester.takeException(), isNull);
      Future<void> type(String label, String text) async {
        final Finder f = find.widgetWithText(TextField, label);
        await scrollTo(tester, f);
        await tester.enterText(f, text);
      }

      await type('اسم الغرض', 'قهوة');
      await type('الكمية', '٢');
      await type('سعر الغرض التقريبي (ر.ق)', '٤٠');
      await type('أقصى ميزانية (ر.ق)', '٥٠');
      await tester.pumpAndSettle();
      await scrollTo(tester, find.byType(CheckboxListTile));
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pumpAndSettle();
      final Finder send = find.text('أرسل الطلب');
      await scrollTo(tester, send);
      await tester.tap(send);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(requests.created.single['estimatedPriceQar'], 40);
      expect(requests.created.single['quantity'], 2);
      expect(find.byType(RequestDetailsScreen), findsOneWidget);
    });
  });

  group('Trip owner', () {
    testWidgets('the owner sees the trip\'s requests and opens one', (
      WidgetTester tester,
    ) async {
      final FakeRequestsRepository requests = FakeRequestsRepository(
        requests: <ItemRequest>[
          testRequest(
            id: 'a',
            customer: 'sara-2',
            traveler: 'test-user',
            name: 'Dates box',
          ).copyForTrip('own_trip'),
        ],
      );
      await pumpBilmarraApp(
        tester,
        signedIn: true,
        withPhone: true,
        requests: requests,
        repository: SampleTripRepository(
          clock: () => kTestNow,
          trips: <Trip>[
            buildTrip(now: kTestNow, id: 'own_trip', travelerId: 'test-user'),
          ],
        ),
      );
      await passSplash(tester);
      await go(tester, '/trips/own_trip');
      expect(find.text('Ask Them to Bring It'), findsNothing);
      final Finder button = find.text('Requests (1)');
      await scrollTo(tester, button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.text('Requests for this trip'), findsOneWidget);
      await tester.tap(find.text('Dates box'));
      await tester.pumpAndSettle();
      expect(find.byType(RequestDetailsScreen), findsOneWidget);
    });
  });
}

extension on ItemRequest {
  ItemRequest copyForTrip(String tripId) => ItemRequest(
    id: id,
    tripId: tripId,
    customerId: customerId,
    travelerId: travelerId,
    item: item,
    estimatedPriceQar: estimatedPriceQar,
    maxBudgetQar: maxBudgetQar,
    deliveryMethod: deliveryMethod,
    status: status,
    openOfferId: openOfferId,
    openOfferBy: openOfferBy,
    openOfferExpiresAt: openOfferExpiresAt,
    currentFeeQar: currentFeeQar,
    offerCount: offerCount,
    trip: trip,
    customer: customer,
    updatedAt: updatedAt,
  );
}
