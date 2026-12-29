import 'dart:async';

import 'package:bilmarra/core/push/push_client.dart';
import 'package:bilmarra/core/push/push_service.dart';
import 'package:bilmarra/core/theme/app_colors.dart';
import 'package:bilmarra/features/authentication/application/auth_providers.dart';
import 'package:bilmarra/features/chat/presentation/chat_screen.dart';
import 'package:bilmarra/features/home/presentation/home_screen.dart';
import 'package:bilmarra/features/invites/data/invites_repository.dart';
import 'package:bilmarra/features/invites/presentation/invite_screen.dart';
import 'package:bilmarra/features/notifications/domain/app_notification.dart';
import 'package:bilmarra/features/notifications/presentation/notification_settings_screen.dart';
import 'package:bilmarra/features/notifications/presentation/notifications_screen.dart';
import 'package:bilmarra/features/orders/domain/order.dart';
import 'package:bilmarra/features/profile/application/session_status.dart';
import 'package:bilmarra/features/requests/domain/item_request.dart';
import 'package:bilmarra/features/requests/presentation/request_details_screen.dart';
import 'package:bilmarra/features/reviews/domain/review.dart';
import 'package:bilmarra/features/reviews/presentation/review_screen.dart';
import 'package:bilmarra/features/reviews/presentation/review_widgets.dart';
import 'package:bilmarra/features/travelers/presentation/traveler_profile_screen.dart';
import 'package:bilmarra/features/trips/domain/trip_report.dart';
import 'package:bilmarra/features/trips/presentation/details/report_trip_sheet.dart';
import 'package:bilmarra/shared/widgets/trust_widgets.dart';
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
    bool otherGone = false,
    bool stranger = false,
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
      orders: <Order>[
        testOrder(
          me: me,
          status: status,
          closedAt: closedAt,
          customer: stranger ? 'someone' : null,
        ),
      ],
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
            customer: stranger
                ? 'someone'
                : me == RequestRole.customer
                ? 'test-user'
                : 'sara',
            travelerDeleted: otherGone,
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
      // Completed 14 Dec: open until 21 Dec, with the time of day.
      expect(find.textContaining('You can review until'), findsOneWidget);
      expect(find.textContaining('Dec 21'), findsOneWidget);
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
      // Read my own words again while they wait.
      await tap(tester, find.text('See my review'));
      expect(find.text('Very kind'), findsOneWidget);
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

    testWidgets('not completed yet', (tester) async {
      await open(tester, form, status: OrderStatus.delivered);
      expect(
        find.text('You can review after the order is completed.'),
        findsOneWidget,
      );
    });

    testWidgets('an order of two other people shows nothing', (tester) async {
      await open(tester, form, stranger: true);
      expect(find.text('This order is not available.'), findsOneWidget);
      expect(find.byType(StarInput), findsNothing);
    });

    testWidgets('the other person deleted their account: no form', (
      tester,
    ) async {
      await open(tester, form, otherGone: true);
      expect(find.byType(StarInput), findsNothing);
      expect(find.text('Back to the order'), findsOneWidget);
      go(tester, page);
      await tester.pumpAndSettle();
      expect(find.byType(OrderReviewCard), findsOneWidget);
      expect(find.text('Leave a review'), findsNothing);
    });

    testWidgets('the form closes by itself when the 7 days end', (
      tester,
    ) async {
      addTearDown(() => kTestClockOffset = Duration.zero);
      await open(
        tester,
        form,
        closedAt: kTestNow.subtract(const Duration(days: 7, minutes: -5)),
      );
      expect(find.byType(StarInput), findsWidgets);
      kTestClockOffset = const Duration(minutes: 6);
      await tester.pump(const Duration(minutes: 6));
      await tester.pumpAndSettle();
      expect(find.byType(StarInput), findsNothing);
      expect(find.text('The time to review is over.'), findsOneWidget);
      expect(
        find.text('There is no review from the other person to show.'),
        findsOneWidget,
      );
    });

    testWidgets('our team hid a review: mine says so, theirs is not shown', (
      tester,
    ) async {
      await open(
        tester,
        form,
        reviews: FakeReviews()
          ..put(
            testReview(
              id: 'r1_customer',
              orderId: 'r1',
              state: ReviewState.hidden,
            ),
          )
          ..put(
            testReview(
              id: 'r1_traveler',
              orderId: 'r1',
              by: RequestRole.traveler,
              text: 'Hidden words',
              state: ReviewState.hidden,
            ),
          ),
      );
      expect(find.text('Fast and kind'), findsOneWidget);
      expect(find.textContaining('Our team hid'), findsOneWidget);
      expect(find.text('Hidden words'), findsNothing);
      expect(
        find.text('There is no review from the other person to show.'),
        findsOneWidget,
      );
    });

    testWidgets('report their review from the review page; twice says so', (
      tester,
    ) async {
      final FakeReportRepository reports = FakeReportRepository();
      await open(
        tester,
        form,
        reports: reports,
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
      expect(find.byIcon(Icons.flag_outlined), findsOneWidget);
      reports.failNext = const ReportException(ReportFailure.alreadyReported);
      await tap(tester, find.byIcon(Icons.flag_outlined));
      await tap(tester, find.byType(RadioListTile<ReportReason>).first);
      await tap(tester, find.widgetWithText(FilledButton, 'Send report'));
      expect(
        find.text('You already reported this. Thank you.'),
        findsOneWidget,
      );
    });

    testWidgets('chosen stars are dark enough on a light page', (tester) async {
      await open(tester, form);
      await tap(tester, star(ReviewScore.overall, 3));
      expect(find.text('Overall · 3 of 5'), findsOneWidget);
      expect(
        tester
            .widgetList<Icon>(find.byIcon(Icons.star_rounded))
            .map((Icon i) => i.color),
        everyElement(AppColors.starOnLight),
      );
      expect(
        AppColors.starOnLight.computeLuminance(),
        lessThan(1.05 / 3 - 0.05),
        reason: '3:1 on white',
      );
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
        )..aboutUid = 'sara',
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

    testWidgets('"My public profile and reviews" shows my reviews first', (
      tester,
    ) async {
      await open(
        tester,
        '/profile',
        reviews: FakeReviews(about: <Review>[testReview()])
          ..aboutUid = 'test-user',
      );
      await tap(tester, find.text('My public profile and reviews'));
      expect(find.text('Fast and kind'), findsOneWidget);
      final double reviews = tester.getTopLeft(find.text('Fast and kind')).dy;
      final Finder trips = find.text('Upcoming trips');
      if (trips.evaluate().isNotEmpty) {
        expect(tester.getTopLeft(trips).dy, greaterThan(reviews));
      }
    });

    testWidgets('first page: loader, error, then retry works', (tester) async {
      final FakeReviews reviews = FakeReviews(about: <Review>[testReview()])
        ..gate = Completer<void>()
        ..pageErrors = 20;
      await open(
        tester,
        '/travelers/mariam?as=customer',
        reviews: reviews,
        settle: false,
      );
      expect(find.byType(CircularProgressIndicator), findsWidgets);
      reviews.gate!.complete();
      Future<void> wait() async {
        for (int i = 0; i < 5; i++) {
          await tester.pump(const Duration(milliseconds: 200));
        }
      }

      await wait();
      await tester.ensureVisible(find.text('As a traveler'));
      await tester.pump();
      await tester.tap(find.text('As a traveler'));
      await wait();
      expect(find.text('Try again'), findsWidgets);
      reviews.pageErrors = 0;
      await tap(tester, find.text('Try again').first);
      expect(find.text('Fast and kind'), findsOneWidget);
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
      final Finder markAll = find.widgetWithText(
        OutlinedButton,
        'Mark all as read',
      );
      expect(
        tester.getTopLeft(find.byType(ListTile).first).dy -
            tester.getBottomLeft(markAll).dy,
        greaterThanOrEqualTo(8),
      );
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

    testWidgets('an entry older than 1 hour gives no banner', (tester) async {
      final FakeNotifications list = FakeNotifications(<AppNotification>[
        testNotification(
          NotificationType.newOffer,
          at: DateTime(2026, 12, 14, 5),
        ),
      ]);
      await open(tester, '/home', notifications: list);
      list.arrive(
        testNotification(
          NotificationType.travelerArriving,
          at: kTestNow.subtract(const Duration(minutes: 61)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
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

  group('loading, no connection, retry', () {
    const List<AppNotification> none = <AppNotification>[];
    final List<(String, String, String)> pages = <(String, String, String)>[
      ('notifications', '/notifications', 'No notifications yet'),
      ('switches', '/profile/notifications', 'New trips to saved places'),
      ('review', form, 'Send review'),
      ('order card', page, 'Leave a review'),
      ('invite', '/profile/invite', 'ABCD 2345'),
    ];
    for (final (String name, String location, String shown) in pages) {
      testWidgets('$name: loader, then the page', (tester) async {
        final Completer<void> gate = Completer<void>();
        await open(
          tester,
          location,
          settle: false,
          notifications: FakeNotifications(none)..streamGate = gate,
          reviews: FakeReviews()..streamGate = gate,
          invites: FakeInvites()..gate = gate,
        );
        expect(
          find.byWidgetPredicate((Widget w) => w is ProgressIndicator),
          findsWidgets,
        );
        expect(find.text(shown), findsNothing);
        gate.complete();
        await tester.pumpAndSettle();
        expect(find.text(shown), findsWidgets);
      });

      testWidgets('$name: error, then retry works', (tester) async {
        final FakeInvites invites = FakeInvites()
          ..error = const FormatException('offline');
        final FakeNotifications list = FakeNotifications(none)
          ..streamErrors = 1000
          ..prefsErrors = 1000;
        final FakeReviews reviews = FakeReviews()..streamErrors = 1000;
        await open(
          tester,
          location,
          settle: false,
          notifications: list,
          reviews: reviews,
          invites: invites,
        );
        expect(find.text(shown), findsNothing);
        expect(find.text('Try again'), findsWidgets);
        invites.error = null;
        list
          ..streamErrors = 0
          ..prefsErrors = 0;
        reviews.streamErrors = 0;
        await tap(tester, find.text('Try again').first);
        expect(find.text(shown), findsWidgets);
      });
    }

    testWidgets('offline: switches and "mark all" stop waiting and say so', (
      tester,
    ) async {
      final FakeNotifications list = FakeNotifications(<AppNotification>[
        testNotification(NotificationType.newOffer),
      ])..gate = Completer<void>();
      await open(tester, '/profile/notifications', notifications: list);
      await tester.tap(find.text('Messages'));
      await tester.pump(const Duration(seconds: 9));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.textContaining('It will be saved'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      go(tester, '/notifications');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mark all as read'));
      await tester.pump(const Duration(seconds: 9));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.textContaining('It will be saved'), findsOneWidget);
      await tester.pumpAndSettle();
    });
  });

  group('a phone with push', () {
    testWidgets('settings: not asked, refused, allowed', (tester) async {
      final FakePush push = FakePush()..askGate = Completer<void>();
      await open(tester, '/profile/notifications', push: push);
      await tester.tap(find.text('Turn on'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      push.askGate!.complete();
      await tester.pumpAndSettle();
      expect(push.calls, <String>['ask', 'phone on', 'account + phone-1']);
      expect(find.text('Turn on'), findsNothing);

      push.state = PushPermission.denied;
      go(tester, '/home');
      await tester.pumpAndSettle();
      go(tester, '/profile/notifications');
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Phone notifications are off'),
        findsOneWidget,
      );
    });

    testWidgets('sign-out takes the phone off before the session ends', (
      tester,
    ) async {
      final fakes = signedInFakes(withPhone: true);
      final FakePush push = FakePush(
        state: PushPermission.granted,
        calls: fakes.auth.calls,
      );
      await pumpBilmarraApp(
        tester,
        auth: fakes.auth,
        profiles: fakes.profiles,
        push: push,
      );
      await passSplash(tester);
      fakes.auth.calls.clear();
      await ProviderScope.containerOf(tester.element(find.byType(HomeScreen)))
          .read(signOutControllerProvider)
          .signOut();
      await tester.pumpAndSettle();
      expect(fakes.auth.calls, <String>[
        'account - phone-1',
        'phone off',
        'signOut',
      ]);
    });

    testWidgets('our question in Arabic at 200 %; "Not now" asks nothing', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final FakePush push = FakePush();
      await open(
        tester,
        '/home',
        push: push,
        localeCode: 'ar',
        size: const Size(1080, 1920),
      );
      ProviderScope.containerOf(tester.element(find.byType(HomeScreen)))
          .read(pushAskProvider.notifier)
          .ask();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextButton),
        ),
      );
      await tester.pumpAndSettle();
      expect(push.calls, isEmpty);
    });

    testWidgets('no connection to the profile: the tapped page waits', (
      tester,
    ) async {
      final FakePush push = FakePush(state: PushPermission.granted);
      final fakes = await open(tester, '/home', push: push);
      final ProviderContainer c = ProviderScope.containerOf(
        tester.element(find.byType(HomeScreen)),
      );
      fakes.profiles.offline = true;
      await tester.pump();
      await tester.pump();
      expect(c.read(sessionStatusProvider), SessionStatus.unavailable);
      push.taps.add(page);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(RequestDetailsScreen), findsNothing);
      expect(c.read(pushTargetProvider), isNotNull);
      fakes.profiles.offline = false;
      await tester.pumpAndSettle();
      expect(find.byType(RequestDetailsScreen), findsOneWidget);
    });

    testWidgets('a push cannot open a page outside the app', (tester) async {
      final FakePush push = FakePush(state: PushPermission.granted);
      await open(tester, '/home', push: push);
      final ProviderContainer c = ProviderScope.containerOf(
        tester.element(find.byType(HomeScreen)),
      );
      expect(c.read(pushTargetProvider), isNull);
      push.taps.add('https://evil.example/');
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
    });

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
    for (final (String name, String location, Type screen, String shown)
        in <(String, String, Type, String)>[
          ('review form', form, ReviewScreen, 'تجربتك'),
          ('order page', page, RequestDetailsScreen, 'ال'),
          ('profile', '/travelers/mariam', TravelerProfileScreen, 'ال'),
          ('notifications', '/notifications', NotificationsScreen, 'طلب جديد'),
          (
            'switches',
            '/profile/notifications',
            NotificationSettingsScreen,
            'ال',
          ),
          ('invite', '/profile/invite', InviteScreen, 'نسخ'),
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
        expect(find.textContaining(shown), findsWidgets);
        final Finder list = find.byType(ListView).last;
        for (int i = 0; i < 15; i++) {
          await tester.drag(list, const Offset(0, -400), warnIfMissed: false);
          await tester.pump(const Duration(milliseconds: 200));
          expect(tester.takeException(), isNull);
        }
        await tester.pumpAndSettle();
      });
    }

    testWidgets('waiting, too late and empty states', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final FakeReviews reviews = FakeReviews()
        ..put(
          testReview(
            id: 'r1_customer',
            orderId: 'r1',
            state: ReviewState.waiting,
            revealAt: DateTime(2026, 12, 21, 10),
          ),
        );
      await open(
        tester,
        form,
        localeCode: 'ar',
        size: const Size(1080, 1920),
        reviews: reviews,
      );
      expect(find.textContaining('انحفظ تقييمك'), findsOneWidget);
      for (final String place in <String>[page, '/notifications']) {
        go(tester, place);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    });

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
      expect(find.byType(ReviewTile), findsWidgets);
      await tester.scrollUntilVisible(
        find.text('تقييم الطرف الثاني لك'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.drag(find.byType(ListView).last, const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(find.byType(ReviewTile), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  });
}
