import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../firebase/firebase_providers.dart';

enum PushPermission { notAsked, granted, denied }

/// The phone side of push notifications (Phase 8, ADR 0012). A thin layer
/// over Firebase Cloud Messaging, so the rest of the app can be tested.
abstract interface class PushClient {
  /// False: this build cannot get push (the emulators have no FCM).
  bool get isSupported;

  Future<PushPermission> permission();

  /// Shows the question of the phone. Android shows it at most twice.
  Future<PushPermission> askPermission();

  /// Turns push on for this phone. The id comes through [registered].
  Future<void> register();

  /// Turns push off for this phone.
  Future<void> unregister();

  /// Firebase Installation ID of this phone: when push is turned on, and
  /// again when Firebase changes it. Never log it.
  Stream<String> get registered;

  /// The `route` of a push that was tapped while the app was in memory.
  Stream<String?> get opened;

  /// The `route` of the push that started the app, or null. Once.
  Future<String?> initialRoute();
}

/// Emulator builds: no push at all. Settings says so.
class NoPushClient implements PushClient {
  const NoPushClient();

  @override
  bool get isSupported => false;

  @override
  Future<PushPermission> permission() async => PushPermission.denied;

  @override
  Future<PushPermission> askPermission() async => PushPermission.denied;

  @override
  Future<void> register() async {}

  @override
  Future<void> unregister() async {}

  @override
  Stream<String> get registered => const Stream<String>.empty();

  @override
  Stream<String?> get opened => const Stream<String?>.empty();

  @override
  Future<String?> initialRoute() async => null;
}

/// The real one. NOT TESTED on a phone yet: that needs a real Firebase
/// project (BLM-R-0027).
class FirebasePushClient implements PushClient {
  FirebasePushClient([FirebaseMessaging? messaging])
    : _fcm = messaging ?? FirebaseMessaging.instance;

  final FirebaseMessaging _fcm;

  @override
  bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static PushPermission _map(NotificationSettings s) =>
      switch (s.authorizationStatus) {
        AuthorizationStatus.authorized ||
        AuthorizationStatus.provisional => PushPermission.granted,
        AuthorizationStatus.notDetermined => PushPermission.notAsked,
        _ => PushPermission.denied,
      };

  @override
  Future<PushPermission> permission() async =>
      _map(await _fcm.getNotificationSettings());

  @override
  Future<PushPermission> askPermission() async =>
      _map(await _fcm.requestPermission());

  @override
  Future<void> register() async {
    // iOS: Apple's own token must be there first. Right after the question
    // it can take a few seconds; the next start tries again.
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      for (int i = 0; await _fcm.getAPNSToken() == null; i++) {
        if (i == 5) return;
        await Future<void>.delayed(const Duration(seconds: 1));
      }
    }
    await _fcm.register();
  }

  @override
  Future<void> unregister() => _fcm.unregister();

  @override
  Stream<String> get registered => _fcm.onRegistered;

  static String? _route(RemoteMessage? m) {
    final Object? route = m?.data['route'];
    return route is String ? route : null;
  }

  @override
  Stream<String?> get opened =>
      FirebaseMessaging.onMessageOpenedApp.map(_route);

  @override
  Future<String?> initialRoute() async =>
      _route(await _fcm.getInitialMessage());
}

final pushClientProvider = Provider<PushClient>(
  (ref) => ref.watch(firebaseEnvironmentProvider).useEmulators
      ? const NoPushClient()
      : FirebasePushClient(),
);
