import '../../../core/routing/app_routes.dart';

/// Every kind of entry in the notification list. The names on the wire are
/// those of functions/src/notify.ts (NOTIFICATION_TYPES); a test compares
/// the two lists.
enum NotificationType {
  newRequest('new_request'),
  newOffer('new_offer'),
  offerAccepted('offer_accepted'),
  confirmOrder('confirm_order'),
  requestRejected('request_rejected'),
  requestClosed('request_closed'),
  requestExpired('request_expired'),
  orderConfirmed('order_confirmed'),
  itemPurchased('item_purchased'),
  travelerArriving('traveler_arriving'),
  delivered('delivered'),
  customerConfirmed('customer_confirmed'),
  orderExpired('order_expired'),
  orderOnHold('order_on_hold'),
  problemOpened('problem_opened'),
  problemUpdate('problem_update'),
  meetingSuggested('meeting_suggested'),
  meetingAgreed('meeting_agreed'),
  tripStarting('trip_starting'),
  offerReminder('offer_reminder'),
  orderReminder('order_reminder'),
  leaveReview('leave_review'),
  newReview('new_review'),
  friendJoined('friend_joined'),
  tripAlert('trip_alert'),
  tripRemoved('trip_removed'),
  supportReply('support_reply'),
  identityResult('identity_result');

  const NotificationType(this.wire);

  final String wire;

  static NotificationType? fromWire(Object? value) {
    for (final NotificationType t in values) {
      if (t.wire == value) return t;
    }
    return null;
  }
}

/// One entry of the list. It holds ids and times only; names and items are
/// read from the request, so nothing personal is kept here.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.createdAt,
    this.requestId,
    this.tripId,
    this.supportId,
    this.deadlineAt,
    this.isRead = false,
  });

  final String id;
  final NotificationType type;
  final DateTime createdAt;
  final String? requestId;
  final String? tripId;
  final String? supportId;
  final DateTime? deadlineAt;
  final bool isRead;

  /// The page a tap opens (same table as routeFor in functions/src/push.ts).
  String? get route {
    final String? request = requestId;
    final String? trip = tripId;
    final String? support = supportId;
    return switch (type) {
      NotificationType.friendJoined => AppRoutes.invite,
      NotificationType.leaveReview || NotificationType.newReview
          when request != null =>
        AppRoutes.orderReview(request),
      NotificationType.supportReply when support != null =>
        AppRoutes.helpRequest(support),
      NotificationType.identityResult => AppRoutes.account,
      _ when request != null => AppRoutes.requestDetails(request),
      _ when trip != null => AppRoutes.tripDetails(trip),
      _ => null,
    };
  }
}

/// The four switches (user_private.notificationPrefs).
class NotificationPrefs {
  const NotificationPrefs({
    this.orders = true,
    this.messages = true,
    this.reviews = true,
    this.tripAlerts = false,
  });

  final bool orders;
  final bool messages;
  final bool reviews;
  final bool tripAlerts;

  NotificationPrefs copyWith({
    bool? orders,
    bool? messages,
    bool? reviews,
    bool? tripAlerts,
  }) => NotificationPrefs(
    orders: orders ?? this.orders,
    messages: messages ?? this.messages,
    reviews: reviews ?? this.reviews,
    tripAlerts: tripAlerts ?? this.tripAlerts,
  );

  /// Missing or broken values: the start setting (same as the backend).
  static NotificationPrefs fromJson(Object? json) {
    bool read(String key, bool start) {
      final Object? v = json is Map ? json[key] : null;
      return v is bool ? v : start;
    }

    return NotificationPrefs(
      orders: read('orders', true),
      messages: read('messages', true),
      reviews: read('reviews', true),
      tripAlerts: read('tripAlerts', false),
    );
  }

  /// firestore.rules accept exactly these four.
  Map<String, Object?> toJson() => <String, Object?>{
    'orders': orders,
    'messages': messages,
    'reviews': reviews,
    'tripAlerts': tripAlerts,
  };
}
