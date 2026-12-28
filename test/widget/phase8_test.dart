import 'dart:async';

import 'package:bilmarra/core/push/push_client.dart';
import 'package:bilmarra/features/chat/presentation/chat_screen.dart';
import 'package:bilmarra/features/home/presentation/home_screen.dart';
import 'package:bilmarra/features/invites/data/invites_repository.dart';
import 'package:bilmarra/features/invites/presentation/invite_screen.dart';
import 'package:bilmarra/features/notifications/domain/app_notification.dart';
import 'package:bilmarra/features/notifications/presentation/app_notifications.dart';
import 'package:bilmarra/features/notifications/presentation/notification_settings_screen.dart';
import 'package:bilmarra/features/notifications/presentation/notifications_screen.dart';
import 'package:bilmarra/features/orders/domain/order.dart';
import 'package:bilmarra/features/requests/domain/item_request.dart';
import 'package:bilmarra/features/requests/presentation/request_details_screen.dart';
import 'package:bilmarra/features/reviews/domain/review.dart';
import 'package:bilmarra/features/reviews/presentation/review_screen.dart';
import 'package:bilmarra/features/reviews/presentation/review_widgets.dart';
import 'package:bilmarra/features/trips/domain/trip_report.dart';
import 'package:bilmarra/features/trips/presentation/details/report_trip_sheet.dart';
import 'package:bilmarra/features/travelers/presentation/traveler_profile_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_orders.dart';
import '../helpers/fake_phase8.dart';
import '../helpers/fake_requests.dart';
import '../helpers/fakes.dart';
import '../helpers/test_app.dart';

/// Phase 8: reviews, the notification list, the switches, invites and the
/// page a push opens. English, Arabic, large text and loaders.
void main() {
  const String page = '/orders/requests/r1';
  const String form = '$page/review';

  void go(WidgetTester tester, String location) =>
      GoRouter.of(tester.element(find.byType(Scaffold).first)).go(location);

  Future<({FakeProfileRepository profiles, FakeOrders orders})> open(
    WidgetTester tester,
    String location, {
    RequestRole me = RequestRole.customer,
    OrderStatus status = OrderStatus.completed,
    DateTime? closedAt,
    FakeReviews? reviews,
    FakeNotifications? notifications,
    FakeInvites? invites,
    FakeReportRepository? reports,
    FakePush? push,
    String localeCode = 'en',
    Size size = const Size(1170, 2532),
    bool settle = true,
  }) async {
    final fakes = signedInFakes(withPhone: true);
    fakes.profiles
      ..addPublic(
        uid: 'mariam',
        displayName: 'Mariam H.',
        ratingAvg: 4.5,
        ratingCount: 2,
        customerRatingAvg: 4,
        customerRatingCount: 1,
        completedOrders: 6,
        level: 1,
        trusted: true,
      )
      ..addPublic(uid: 'sara', displayName: 'Sara Ali');
    final FakeOrders orders = FakeOrders(
      orders: <Order>[testOrder(me: me, status: status, closedAt: closedAt)],
    );
    await pumpBilmarraApp(
      tester,
      auth: fakes.auth,
      profiles: fakes.profiles,
      localeCode: localeCode,
      size: size,
      orders: orders,
      reviews: (reviews ?? FakeReviews())..me = me,
      notifications: notifications,
      invites: invites,
      reports: reports,
      push: push,
      requests: FakeRequestsRepository(
        requests: <ItemRequest>[
          testRequest(
            customer: me == RequestRole.customer ? 'test-user' : 'sara',
            traveler: me == RequestRole.traveler ? 'test-user' : 'mariam',
            status: RequestStatus.quoteAccepted,
            agreed: 15,
            orderStatus: status,
          ),
        ],
      ),
    );
    await passSplash(tester);
    go(tester, location);
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      for (int i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
    }
    return (profiles: fakes.profiles, orders: orders);
  }

  Future<void> tap(WidgetTester tester, Finder f) async {
    if (f.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        f,
        200,
        scrollable: find.byType(Scrollable).first,
      );
    }
    await Scrollable.ensureVisible(tester.element(f.last), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(f.last);
    await tester.pumpAndSettle();
  }

  /// The [n]th star of a line of the form.
  Finder star(ReviewScore line, int n) => find
      .descendant(
        of: find.byType(StarInput).at(line.index),
        matching: find.byType(InkResponse),
      )
      .at(n - 1);

  Future<void> fill(WidgetTester tester, {int stars = 4}) async {
    for (final ReviewScore s in ReviewScore.values) {
      await tap(tester, star(s, stars));
    }
  }

  group('review an order', () {
    testWidgets('from the order page to "saved"', (tester) async {
      final FakeReviews reviews = FakeReviews();
      await open(tester, page, reviews: reviews);
      expect(find.text('How did it go?'), findsOneWidget);
      // Completed 14 Dec: open until 21 Dec.
      expect(find.textContaining('Dec 21, 2026'), findsOneWidget);
      await tap(tester, find.text('Leave a review'));
      expect(find.byType(ReviewScreen), findsOneWidget);

      await tap(tester, find.text('Send review'));
      expect(find.text('Choose stars for all four lines.'), findsOneWidget);
      expect(reviews.sent, isEmpty);

      await fill(tester);
      await tester.enterText(find.byType(TextField), 'Call me 55512345');
      await tap(tester, find.text('Send review'));
      expect(
        find.text('No phone numbers, emails, links or social media names.'),
        findsOneWidget,
      );
      expect(reviews.sent, isEmpty);

      await tester.enterText(find.byType(TextField), 'Very kind');
      await tap(tester, find.text('Send review'));
      expect(reviews.sent.single.draft.text, 'Very kind');
      expect(reviews.sent.single.draft.scores.values, everyElement(4));
      expect(
        find.textContaining('It appears when both of you have written'),
        findsOneWidget,
      );
      expect(find.text('Very kind'), findsOneWidget);
      expect(find.text('Their review of you'), findsNothing);

      await tap(tester, find.text('Back to the order'));
      expect(find.byType(RequestDetailsScreen), findsOneWidget);
      expect(find.text('Leave a review'), findsNothing);
    });

    testWidgets('the other person had written: both reviews appear', (
      tester,
    ) async {
      final FakeReviews reviews = FakeReviews()
        ..put(
          testReview(
            id: 'r1_traveler',
            orderId: 'r1',
            by: RequestRole.traveler,
            text: 'Clear request',
            name: 'Mariam H.',
            state: ReviewState.waiting,
          ),
        );
      await open(tester, form, reviews: reviews);
      // Nothing tells that a review is waiting.
      expect(find.text('Clear request'), findsNothing);
      expect(find.text('How was it with Mariam?'), findsOneWidget);
      await fill(tester);
      await tap(tester, find.text('Send review'));
      expect(find.text('Both reviews are published.'), findsOneWidget);
      expect(find.text('Clear request'), findsOneWidget);
    });

    testWidgets('loader while sending; a refused review says why', (
      tester,
    ) async {
      final FakeReviews reviews = FakeReviews()
        ..gate = Completer<void>()
        ..failNext = const ReviewFailure(ReviewFailureCode.closed);
      await open(tester, form, reviews: reviews);
      await fill(tester);
      await Scrollable.ensureVisible(
        tester.element(find.text('Send review')),
        alignment: 0.5,
      );
      await tester.pump();
      await tester.tap(find.text('Send review'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      reviews.gate!.complete();
      await tester.pumpAndSettle();
      expect(find.text('The time to review is over.'), findsOneWidget);
      expect(find.text('Send review'), findsOneWidget);
    });

    testWidgets('not completed, too late, and a stranger', (tester) async {
      await open(tester, form, status: OrderStatus.delivered);
      expect(
        find.text('You can review after the order is completed.'),
        findsOneWidget,
      );
      go(tester, '/orders/requests/other/review');
      await tester.pumpAndSettle();
      expect(find.text('This order is not available.'), findsOneWidget);
    });

    testWidgets('after 7 days: no form, only a published review', (
      tester,
    ) async {
      await open(
        tester,
        form,
        closedAt: kTestNow.subtract(const Duration(days: 7)),
        reviews: FakeReviews()
          ..put(
            testReview(
              id: 'r1_traveler',
              orderId: 'r1',
              by: RequestRole.traveler,
              text: 'Clear request',
            ),
          ),
      );
      expect(find.byType(StarInput), findsNothing);
      expect(find.text('The time to review is over.'), findsOneWidget);
      expect(find.text('Clear request'), findsOneWidget);
    });

    testWidgets('a cancelled order has no review', (tester) async {
      await open(tester, page, status: OrderStatus.cancelled);
      expect(find.byType(OrderReviewCard), findsNothing);
    });

    testWidgets('a screen reader hears each star', (tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await open(tester, form);
      await tap(tester, star(ReviewScore.overall, 4));
      expect(
        tester.getSemantics(find.bySemanticsLabel('Overall: 4 of 5')),
        isSemantics(isChecked: true, isButton: true, hasTapAction: true),
      );
      handle.dispose();
    });
  });

  group('reviews on a profile', () {
    testWidgets('from a request: rating, badge, reviews, report', (
      tester,
    ) async {
      final FakeReportRepository reports = FakeReportRepository();
      await open(
        tester,
        page,
        reports: reports,
        reviews: FakeReviews(
          about: <Review>[
            testReview(),
            testReview(id: 'mine', from: 'test-user', text: 'My words'),
            testReview(id: 'gone', name: null, text: null),
            testReview(
              id: 'c1',
              by: RequestRole.traveler,
              text: 'Polite customer',
            ),
          ],
        ),
      );
      await tap(tester, find.textContaining('Traveler: '));
      expect(find.byType(TravelerProfileScreen), findsOneWidget);
      expect(find.text('Trusted traveler'), findsOneWidget);
      expect(find.textContaining('As a customer: Rating 4'), findsOneWidget);
      await tap(tester, find.text('Trusted traveler'));
      expect(find.textContaining('not an identity check'), findsOneWidget);
      await tap(tester, find.text('OK'));

      await tester.scrollUntilVisible(
        find.text('Fast and kind'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).first, const Offset(0, -600));
      await tester.pumpAndSettle();
      expect(find.text('Deleted user'), findsOneWidget);
      // No report button on my own review.
      expect(find.byIcon(Icons.flag_outlined), findsNWidgets(2));
      await tap(tester, find.byIcon(Icons.flag_outlined).first);
      await tap(tester, find.byType(RadioListTile<ReportReason>).first);
      await tap(tester, find.widgetWithText(FilledButton, 'Send report'));
      expect(reports.reports, hasLength(1));
      expect(find.byType(ReportTripSheet), findsNothing);
    });

    testWidgets('customer reviews open first from a received request', (
      tester,
    ) async {
      await open(
        tester,
        page,
        me: RequestRole.traveler,
        reviews: FakeReviews(
          about: <Review>[
            testReview(text: 'As traveler'),
            testReview(
              id: 'c1',
              by: RequestRole.traveler,
              text: 'Polite customer',
            ),
          ],
        ),
      );
      expect(find.text('New customer'), findsNothing);
      await tap(tester, find.textContaining('Asked by: '));
      await tester.scrollUntilVisible(
        find.text('Polite customer'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('As traveler'), findsNothing);
    });

    testWidgets('pages of 20, "load more" fails once, then works', (
      tester,
    ) async {
      final FakeReviews reviews = FakeReviews(
        about: <Review>[
          for (int i = 0; i < 25; i++) testReview(id: 'x$i', text: 'Text $i'),
        ],
      );
      await open(tester, '/travelers/mariam', reviews: reviews);
      reviews.pageErrors = 1;
      await tap(tester, find.text('Load more'));
      expect(find.text('Could not load more reviews.'), findsOneWidget);
      await tap(tester, find.text('Load more'));
      await tester.scrollUntilVisible(
        find.text('Text 24'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Load more'), findsNothing);
    });

    testWidgets('no reviews yet', (tester) async {
      await open(tester, '/travelers/sara');
      await tester.scrollUntilVisible(
        find.text('No reviews yet.'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byType(TrustedBadge), findsNothing);
    });
  });

  group('notifications', () {
    testWidgets('the bell counts; a tap reads and opens the page', (
      tester,
    ) async {
      final FakeNotifications list = FakeNotifications(<AppNotification>[
        testNotification(
          NotificationType.confirmOrder,
          deadline: DateTime(2026, 12, 14, 18, 30),
        ),
        testNotification(NotificationType.tripAlert, read: true),
      ]);
      await open(tester, '/home', notifications: list);
      expect(find.byTooltip('Notifications, 1 unread'), findsOneWidget);
      await tap(tester, find.byTooltip('Notifications, 1 unread'));
      expect(find.text('Please confirm'), findsOneWidget);
      // The item name is read from the request.
      expect(find.text('Starbucks coffee'), findsWidgets);
      expect(find.textContaining('6:30'), findsOneWidget);
      await tap(tester, find.text('Please confirm'));
      expect(find.byType(RequestDetailsScreen), findsOneWidget);
      expect(list.read, <String>['confirm_order']);
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await tester.pumpAndSettle();
      expect(find.byType(NotificationsScreen), findsOneWidget);
      expect(find.text('Mark all as read'), findsNothing);
    });

    testWidgets('mark all: loader, then no unread; an error is said', (
      tester,
    ) async {
      final FakeNotifications list = FakeNotifications(<AppNotification>[
        testNotification(NotificationType.newOffer),
        testNotification(NotificationType.delivered),
      ])..failWrites = true;
      await open(tester, '/notifications', notifications: list);
      await tap(tester, find.text('Mark all as read'));
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text('Mark all as read'), findsOneWidget);
      list
        ..failWrites = false
        ..gate = Completer<void>();
      await tester.tap(find.text('Mark all as read'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      list.gate!.complete();
      await tester.pumpAndSettle();
      expect(list.read, <String>['new_offer', 'delivered']);
      expect(find.text('Mark all as read'), findsNothing);
    });

    testWidgets('empty', (tester) async {
      await open(tester, '/notifications');
      expect(find.text('No notifications yet'), findsOneWidget);
    });

    testWidgets('a guest signs in first', (tester) async {
      await pumpBilmarraApp(tester);
      await passSplash(tester);
      await tester.tap(find.byTooltip('Notifications'));
      await tester.pumpAndSettle();
      expect(find.text('Continue with email'), findsOneWidget);
    });

    testWidgets('new while the app is open: a banner, and "Open"', (
      tester,
    ) async {
      final FakeNotifications list = FakeNotifications(<AppNotification>[
        testNotification(NotificationType.newOffer),
      ]);
      await open(tester, '/home', notifications: list);
      // What was there before says nothing.
      expect(find.byType(SnackBar), findsNothing);
      list.arrive(
        testNotification(
          NotificationType.travelerArriving,
          at: DateTime(2026, 12, 14, 10),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('The traveler is here'), findsOneWidget);
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.byType(RequestDetailsScreen), findsOneWidget);
      expect(list.read, <String>['traveler_arriving']);

      // Already on that page: no banner.
      list.arrive(
        testNotification(
          NotificationType.delivered,
          at: DateTime(2026, 12, 14, 11),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('Is everything fine?'), findsNothing);
      await tester.pumpAndSettle();
    });

    testWidgets('switches: saved with a loader; the test version says so', (
      tester,
    ) async {
      final FakeNotifications list = FakeNotifications();
      await open(tester, '/profile/notifications', notifications: list);
      expect(find.textContaining('not connected yet'), findsOneWidget);
      list.gate = Completer<void>();
      await tester.tap(find.text('New trips to saved places'));
      await tester.pump();
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      list.gate!.complete();
      await tester.pumpAndSettle();
      expect(list.prefs.tripAlerts, isTrue);
      expect(list.prefs.orders, isTrue);

      list
        ..gate = null
        ..failWrites = true;
      await tap(tester, find.text('Messages'));
      expect(find.byType(SnackBar), findsOneWidget);
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile).at(1)).value,
        isTrue,
      );
    });
  });

  group('a phone with push', () {
    testWidgets('a push that started the app opens its page after the splash', (
      tester,
    ) async {
      final fakes = signedInFakes(withPhone: true);
      await pumpBilmarraApp(
        tester,
        auth: fakes.auth,
        profiles: fakes.profiles,
        push: FakePush(
          state: PushPermission.granted,
          initial: '/orders/requests/r1/chat',
        ),
        requests: FakeRequestsRepository(
          requests: <ItemRequest>[testRequest()],
        ),
      );
      await tester.pump();
      expect(find.byType(ChatScreen), findsNothing);
      await passSplash(tester);
      expect(find.byType(ChatScreen), findsOneWidget);
    });

    testWidgets('signed out: sign-in first', (tester) async {
      await pumpBilmarraApp(
        tester,
        push: FakePush(initial: '/orders/requests/r1'),
      );
      await passSplash(tester);
      expect(find.text('Continue with email'), findsOneWidget);
    });

    testWidgets('a tap while the app is open keeps the page below', (
      tester,
    ) async {
      final FakePush push = FakePush(state: PushPermission.granted);
      await open(tester, '/home', push: push);
      push.taps.add(page);
      await tester.pumpAndSettle();
      expect(find.byType(RequestDetailsScreen), findsOneWidget);
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('our question first, then the one of the phone, once', (
      tester,
    ) async {
      final FakePush push = FakePush();
      await open(tester, '/home', push: push);
      final ProviderContainer c = ProviderScope.containerOf(
        tester.element(find.byType(HomeScreen)),
      );
      c.read(pushAskProvider.notifier).ask();
      await tester.pumpAndSettle();
      expect(find.text('Get news on your phone?'), findsOneWidget);
      expect(push.calls, isEmpty);
      await tester.tap(find.text('Turn on'));
      await tester.pumpAndSettle();
      expect(push.calls, <String>['ask', 'phone on', 'account + phone-1']);
      c.read(pushAskProvider.notifier).ask();
      await tester.pumpAndSettle();
      expect(find.text('Get news on your phone?'), findsNothing);
    });
  });

  group('invite', () {
    testWidgets('copy the code, see how many joined', (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall c) async {
          if (c.method == 'Clipboard.setData') {
            copied = (c.arguments as Map<Object?, Object?>)['text'] as String?;
          }
          return null;
        },
      );
      await open(tester, '/profile/invite');
      expect(find.text('ABCD 2345'), findsOneWidget);
      expect(find.text('3 friends joined.'), findsOneWidget);
      expect(find.textContaining('There is no reward'), findsOneWidget);
      await tester.tap(find.text('Copy code'));
      await tester.pumpAndSettle();
      expect(copied, 'ABCD2345');
    });

    testWidgets('switched off, and no connection', (tester) async {
      final FakeInvites invites = FakeInvites()
        ..error = const InvitesOffException();
      await open(tester, '/profile/invite', invites: invites);
      expect(find.text('Invites are off now.'), findsOneWidget);
      go(tester, '/home');
      await tester.pumpAndSettle();
      invites.error = const FormatException('offline');
      go(tester, '/profile/invite');
      await tester.pumpAndSettle();
      invites.error = null;
      await tap(tester, find.text('Try again'));
      expect(find.text('ABCD 2345'), findsOneWidget);
    });
  });

  group('Arabic, right to left, 200 % text, small phone', () {
    for (final (String name, String location, Type screen)
        in <(String, String, Type)>[
          ('review form', form, ReviewScreen),
          ('order page', page, RequestDetailsScreen),
          ('profile', '/travelers/mariam', TravelerProfileScreen),
          ('notifications', '/notifications', NotificationsScreen),
          ('switches', '/profile/notifications', NotificationSettingsScreen),
          ('invite', '/profile/invite', InviteScreen),
        ]) {
      testWidgets(name, (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await open(
          tester,
          location,
          localeCode: 'ar',
          size: const Size(1080, 1920),
          reviews: FakeReviews(about: <Review>[testReview(sample: true)]),
          notifications: FakeNotifications(<AppNotification>[
            for (final NotificationType t in NotificationType.values)
              testNotification(t, deadline: DateTime(2026, 12, 14, 18)),
          ]),
        );
        expect(find.byType(screen), findsOneWidget);
        expect(
          Directionality.of(tester.element(find.byType(screen))),
          TextDirection.rtl,
        );
        final Finder list = find.byType(ListView).last;
        for (int i = 0; i < 15; i++) {
          await tester.drag(list, const Offset(0, -400), warnIfMissed: false);
          await tester.pump(const Duration(milliseconds: 200));
          expect(tester.takeException(), isNull);
        }
        await tester.pumpAndSettle();
      });
    }

    testWidgets('both reviews after sending', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await open(
        tester,
        form,
        localeCode: 'ar',
        size: const Size(1080, 1920),
        reviews: FakeReviews()
          ..put(testReview(id: 'r1_customer', orderId: 'r1'))
          ..put(
            testReview(
              id: 'r1_traveler',
              orderId: 'r1',
              by: RequestRole.traveler,
            ),
          ),
      );
      expect(find.byType(ReviewTile), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });
  });
}
