import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_providers.dart';
import '../../profile/application/profile_providers.dart';
import '../data/notifications_repository.dart';
import '../domain/app_notification.dart';

/// The one place that chooses the notifications data source.
final notificationsRepositoryProvider = Provider<NotificationsRepository>(
  (ref) => FirestoreNotificationsRepository(ref.watch(firestoreProvider)),
);

/// The newest 30 entries, live. Kept while the app is open: the bell shows
/// the unread number and a new entry shows a banner on every page.
final notificationsProvider = StreamProvider<List<AppNotification>>((ref) {
  final String? uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream<List<AppNotification>>.value(const []);
  return ref.watch(notificationsRepositoryProvider).watch(uid);
});

/// Unread entries among the newest 30.
final unreadNotificationsProvider = Provider<int>(
  (ref) =>
      ref
          .watch(notificationsProvider)
          .value
          ?.where((AppNotification n) => !n.isRead)
          .length ??
      0,
);

final notificationPrefsProvider = StreamProvider.autoDispose<NotificationPrefs>(
  (ref) {
    final String? uid = ref.watch(currentUidProvider);
    if (uid == null) {
      return Stream<NotificationPrefs>.value(const NotificationPrefs());
    }
    return ref.watch(notificationsRepositoryProvider).watchPrefs(uid);
  },
);

class NotificationActions {
  NotificationActions(this._ref);

  final Ref _ref;

  /// Without a connection Firestore keeps the change on the phone and the
  /// write never answers. After this time the page says so (a
  /// [TimeoutException]); the change is sent later.
  static const Duration offlineAfter = Duration(seconds: 8);

  /// Opening an entry marks it as read. Best effort: opening must not wait.
  Future<void> opened(AppNotification n) async {
    if (n.isRead) return;
    try {
      await _ref.read(notificationsRepositoryProvider).markRead(<String>[n.id]);
    } on Object catch (e) {
      if (kDebugMode) debugPrint('Bilmarra: not marked read: ${e.runtimeType}');
    }
  }

  Future<void> markAllRead() => _ref
      .read(notificationsRepositoryProvider)
      .markRead(<String>[
        for (final AppNotification n
            in _ref.read(notificationsProvider).value ??
                const <AppNotification>[])
          if (!n.isRead) n.id,
      ])
      .timeout(offlineAfter);

  Future<void> savePrefs(NotificationPrefs prefs) => _ref
      .read(notificationsRepositoryProvider)
      .savePrefs(_ref.read(currentUidProvider)!, prefs)
      .timeout(offlineAfter);
}

final notificationActionsProvider = Provider<NotificationActions>(
  NotificationActions.new,
);
