import 'dart:async';

import 'package:bilmarra/core/push/push_client.dart';
import 'package:bilmarra/core/push/push_service.dart';
import 'package:bilmarra/features/invites/data/invites_repository.dart';
import 'package:bilmarra/features/notifications/data/notifications_repository.dart';
import 'package:bilmarra/features/notifications/domain/app_notification.dart';
import 'package:bilmarra/features/requests/domain/item_request.dart'
    show RequestRole;
import 'package:bilmarra/features/reviews/data/reviews_repository.dart';
import 'package:bilmarra/features/reviews/domain/review.dart';

// In-memory services for Phase 8 widget tests (test code, not shipped). The
// real rules are tested in functions/test/phase8.test.ts.

Stream<T> _live<T>(T Function() read, Stream<void> changes) =>
    Stream<T>.multi((MultiStreamController<T> c) {
      c.add(read());
      final StreamSubscription<void> sub = changes.listen((_) => c.add(read()));
      c.onCancel = sub.cancel;
    });

Review testReview({
  String id = 'o9_customer',
  String orderId = 'o9',
  RequestRole by = RequestRole.customer,
  int stars = 5,
  String? text = 'Fast and kind',
  String? name = 'Sara Ali',
  String from = 'sara',
  ReviewState state = ReviewState.published,
  DateTime? revealAt,
  bool sample = false,
}) => Review(
  id: id,
  orderId: orderId,
  fromUid: from,
  fromName: name,
  byRole: by,
  scores: <ReviewScore, int>{
    for (final ReviewScore s in ReviewScore.values) s: stars,
  },
  text: text,
  state: state,
  revealAt: revealAt,
  publishedAt: state == ReviewState.waiting ? null : DateTime(2026, 12, 13, 9),
  isSample: sample,
);

class FakeReviews implements ReviewsRepository {
  FakeReviews({this.about = const <Review>[]});

  final List<Review> about;
  final Map<String, Review> _ofOrders = <String, Review>{};
  final StreamController<void> _changes = StreamController<void>.broadcast();
  final List<({String orderId, ReviewDraft draft})> sent =
      <({String orderId, ReviewDraft draft})>[];

  ReviewFailure? failNext;
  Completer<void>? gate;

  /// The next this many page reads fail.
  int pageErrors = 0;

  /// The signed-in test user's side, for [submit].
  RequestRole me = RequestRole.customer;

  void put(Review r) {
    _ofOrders['${r.orderId}_${r.byRole.name}'] = r;
    _changes.add(null);
  }

  @override
  Stream<Review?> watchOrderReview(String orderId, RequestRole by) {
    // Like the rules: the other person's waiting review reads as "none".
    Review? read() {
      final Review? r = _ofOrders['${orderId}_${by.name}'];
      return r != null && r.state == ReviewState.waiting && by != me ? null : r;
    }

    // And a refused read ends.
    return read() == null
        ? Stream<Review?>.value(null)
        : _live(read, _changes.stream);
  }

  @override
  Future<List<Review>> reviewsAbout(
    String uid,
    RequestRole role, {
    Review? after,
  }) async {
    await gate?.future;
    if (pageErrors > 0) {
      pageErrors--;
      throw StateError('offline');
    }
    // A review by a customer is about a traveler.
    final List<Review> all = <Review>[
      for (final Review r in about)
        if (r.byRole != role) r,
    ];
    final int start = after == null
        ? 0
        : all.indexWhere((Review r) => r.id == after.id) + 1;
    return all.skip(start).take(ReviewRules.pageSize).toList();
  }

  @override
  Future<bool> submit(String orderId, ReviewDraft draft) async {
    await gate?.future;
    final ReviewFailure? f = failNext;
    if (f != null) {
      failNext = null;
      throw f;
    }
    sent.add((orderId: orderId, draft: draft));
    final RequestRole them = me == RequestRole.customer
        ? RequestRole.traveler
        : RequestRole.customer;
    final Review? theirs = _ofOrders['${orderId}_${them.name}'];
    final ReviewState state = theirs == null
        ? ReviewState.waiting
        : ReviewState.published;
    if (theirs != null) {
      put(
        testReview(
          id: theirs.id,
          orderId: orderId,
          by: them,
          stars: theirs.overall,
          text: theirs.text,
          name: theirs.fromName,
        ),
      );
    }
    put(
      Review(
        id: '${orderId}_${me.name}',
        orderId: orderId,
        fromUid: 'test-user',
        fromName: 'Test',
        byRole: me,
        scores: draft.scores,
        text: draft.text,
        state: state,
        revealAt: DateTime(2026, 12, 21, 10),
        publishedAt: theirs == null ? null : DateTime(2026, 12, 14, 10),
      ),
    );
    return theirs != null;
  }
}

AppNotification testNotification(
  NotificationType type, {
  String? id,
  String? requestId = 'r1',
  String? tripId,
  DateTime? at,
  DateTime? deadline,
  bool read = false,
}) => AppNotification(
  id: id ?? type.wire,
  type: type,
  createdAt: at ?? DateTime(2026, 12, 14, 9),
  requestId: requestId,
  tripId: tripId,
  deadlineAt: deadline,
  isRead: read,
);

class FakeNotifications implements NotificationsRepository {
  FakeNotifications([List<AppNotification> items = const <AppNotification>[]])
    : _items = <AppNotification>[...items];

  final List<AppNotification> _items;
  final StreamController<void> _changes = StreamController<void>.broadcast();
  final List<String> read = <String>[];
  NotificationPrefs prefs = const NotificationPrefs();
  bool failWrites = false;
  int streamErrors = 0;
  Completer<void>? gate;

  void arrive(AppNotification n) {
    _items.insert(0, n);
    _changes.add(null);
  }

  @override
  Stream<List<AppNotification>> watch(String uid) {
    if (streamErrors > 0) {
      streamErrors--;
      return Stream<List<AppNotification>>.error(StateError('offline'));
    }
    return _live(() => List<AppNotification>.of(_items), _changes.stream);
  }

  Future<void> _write() async {
    await gate?.future;
    if (failWrites) throw StateError('offline');
  }

  @override
  Future<void> markRead(List<String> ids) async {
    await _write();
    read.addAll(ids);
    for (int i = 0; i < _items.length; i++) {
      final AppNotification n = _items[i];
      if (ids.contains(n.id)) {
        _items[i] = testNotification(
          n.type,
          id: n.id,
          requestId: n.requestId,
          tripId: n.tripId,
          at: n.createdAt,
          read: true,
        );
      }
    }
    _changes.add(null);
  }

  @override
  Stream<NotificationPrefs> watchPrefs(String uid) =>
      _live(() => prefs, _changes.stream);

  @override
  Future<void> savePrefs(String uid, NotificationPrefs next) async {
    await _write();
    prefs = next;
    _changes.add(null);
  }
}

class FakeInvites implements InvitesRepository {
  FakeInvites({this.joined = 3});

  final int joined;
  Object? error;

  @override
  Future<InviteInfo> myInvite() async {
    final Object? e = error;
    // ignore: only_throw_errors
    if (e != null) throw e;
    return InviteInfo(code: 'ABCD2345', joined: joined);
  }
}

/// A phone that can get push, for tests of PushService.
class FakePush implements PushClient, PushDeviceRepository {
  FakePush({this.state = PushPermission.notAsked, this.initial});

  PushPermission state;

  /// What the user answers to the question of the phone.
  PushPermission answer = PushPermission.granted;
  String? initial;
  bool offline = false;

  /// Every call, in order.
  final List<String> calls = <String>[];
  final StreamController<String> _ids = StreamController<String>.broadcast();
  final StreamController<String?> taps = StreamController<String?>.broadcast();

  @override
  bool get isSupported => true;

  @override
  Future<PushPermission> permission() async => state;

  @override
  Future<PushPermission> askPermission() async {
    calls.add('ask');
    return state = answer;
  }

  // PushClient.register() has no id, PushDeviceRepository.register(id) has.
  @override
  Future<void> register([String? installationId]) async {
    calls.add(
      installationId == null ? 'phone on' : 'account + $installationId',
    );
    if (installationId == null) _ids.add('phone-1');
  }

  @override
  Future<void> unregister([String? installationId]) async {
    calls.add(
      installationId == null ? 'phone off' : 'account - $installationId',
    );
    if (offline) throw StateError('offline');
  }

  @override
  Stream<String> get registered => _ids.stream;

  @override
  Stream<String?> get opened => taps.stream;

  @override
  Future<String?> initialRoute() async => initial;
}
