import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../firebase/firebase_providers.dart';
import '../preferences/preferences_provider.dart';
import '../routing/app_routes.dart';
import 'push_client.dart';

/// Tells the backend which phone belongs to the signed-in user.
abstract interface class PushDeviceRepository {
  Future<void> register(String installationId);

  Future<void> unregister(String installationId);
}

class FirebasePushDeviceRepository implements PushDeviceRepository {
  FirebasePushDeviceRepository(this._fn);

  final FirebaseFunctions _fn;

  @override
  Future<void> register(String installationId) =>
      _fn.httpsCallable('registerDevice').call<Object?>(<String, Object?>{
        'installationId': installationId,
        'platform': defaultTargetPlatform == TargetPlatform.iOS
            ? 'ios'
            : 'android',
      });

  @override
  Future<void> unregister(String installationId) => _fn
      .httpsCallable('unregisterDevice')
      .call<Object?>(<String, Object?>{'installationId': installationId});
}

final pushDeviceRepositoryProvider = Provider<PushDeviceRepository>(
  (ref) => FirebasePushDeviceRepository(ref.watch(functionsProvider)),
);

/// A page that a tapped push wants to open.
class PushTarget {
  const PushTarget(this.route, {required this.coldStart});

  final String route;

  /// The tap started the app: there is no page to come back to.
  final bool coldStart;
}

/// Waits here until the session is known and the splash screen is over.
class PushTargetController extends Notifier<PushTarget?> {
  @override
  PushTarget? build() => null;

  /// Only routes the app knows (a push is outside data).
  void open(String? route, {required bool coldStart}) {
    final String? safe = AppRoutes.safeReturnPath(route);
    if (safe != null) state = PushTarget(safe, coldStart: coldStart);
  }

  PushTarget? take() {
    final PushTarget? target = state;
    state = null;
    return target;
  }
}

final pushTargetProvider = NotifierProvider<PushTargetController, PushTarget?>(
  PushTargetController.new,
);

/// Set after the first request or trip: a good moment to ask about phone
/// notifications (never at the first start).
class PushAskController extends Notifier<int> {
  @override
  int build() => 0;

  void ask() => state++;
}

final pushAskProvider = NotifierProvider<PushAskController, int>(
  PushAskController.new,
);

/// Keeps "this phone gets the pushes of this user" right: on at sign-in when
/// the phone allows it, off at sign-out. A problem here never stops the app
/// or a sign-out.
class PushService {
  PushService(this._ref);

  final Ref _ref;

  final List<StreamSubscription<Object?>> _subs =
      <StreamSubscription<Object?>>[];
  bool _started = false;

  /// The signed-in user with a finished profile, or null.
  String? _uid;

  /// This phone's id. In memory only.
  String? _installationId;

  static const Duration _timeout = Duration(seconds: 5);

  /// On and off run one after the other (BLM-T-0091): a slow "off" of the
  /// last user must not take the mark of the next one away.
  Future<void> _last = Future<void>.value();

  Future<void> _inOrder(Future<void> Function() action) =>
      _last = _last.then((_) => _quietly(action));

  static const Duration _registerTimeout = Duration(seconds: 20);

  PushClient get _client => _ref.read(pushClientProvider);
  SharedPreferences get _prefs => _ref.read(sharedPreferencesProvider);
  PushTargetController get _target => _ref.read(pushTargetProvider.notifier);

  /// Once, when the app opens.
  Future<void> start() async {
    if (_started || !_client.isSupported) return;
    _started = true;
    _subs
      ..add(_client.registered.listen(_onRegistered))
      ..add(
        _client.opened.listen((String? r) => _target.open(r, coldStart: false)),
      );
    await _quietly(() async {
      _target.open(await _client.initialRoute(), coldStart: true);
    });
  }

  void dispose() {
    for (final StreamSubscription<Object?> s in _subs) {
      unawaited(s.cancel());
    }
    _subs.clear();
  }

  /// A user with a profile is signed in.
  Future<void> onSessionReady(String uid) async {
    if (!_client.isSupported) return;
    _uid = uid;
    await _inOrder(() async {
      // Push is still on for someone else (the last sign-out could not turn
      // it off): do that before this user gets the phone.
      final String? before = _prefs.getString(PrefKeys.pushFor);
      if (before != null && before != uid) await _off();
      if (await _client.permission() == PushPermission.granted) {
        await _turnOn(uid);
      }
    });
  }

  /// Only while [uid] is still the signed-in user: the session can end while
  /// the phone shows its question.
  Future<void> _turnOn(String uid) async {
    if (_uid != uid) return;
    await _prefs.setString(PrefKeys.pushFor, uid);
    // A phone that never answers must not stop the next one in line. When it
    // answers late and nobody is signed in, push goes off again.
    final Future<void> registration = _client.register();
    try {
      await registration.timeout(_registerTimeout);
    } on TimeoutException {
      unawaited(_quietly(() => registration.then((_) => _offWhenAlone(uid))));
      rethrow;
    }
    if (_uid == uid) return;
    // The session ended meanwhile. The next user looks after the phone
    // themselves; with nobody signed in it must be off, also when the
    // sign-out was faster than this registration.
    if (_uid != null) return;
    await _prefs.setString(PrefKeys.pushFor, uid);
    await _off();
  }

  Future<void> _offWhenAlone(String uid) => _inOrder(() async {
    if (_uid != null) return;
    await _prefs.setString(PrefKeys.pushFor, uid);
    await _off();
  });

  Future<void> _onRegistered(String id) async {
    _installationId = id;
    if (_uid == null) return;
    await _quietly(() => _ref.read(pushDeviceRepositoryProvider).register(id));
  }

  /// Before the Firebase sign-out, while the user may still call the
  /// backend: takes the phone off the account and turns push off on it.
  Future<void> beforeSignOut() async {
    if (!_client.isSupported) return;
    final String? id = _installationId;
    final bool wasIn = _uid != null;
    _uid = null;
    if (wasIn && id != null) {
      await _quietly(
        () => _ref
            .read(pushDeviceRepositoryProvider)
            .unregister(id)
            .timeout(_timeout),
      );
    }
    // The sign-out does not wait longer; "off" still runs when it is its turn.
    await _turnOff().timeout(_timeout, onTimeout: () {});
  }

  /// The session ended, also when the server ended it. Does nothing after
  /// [beforeSignOut].
  Future<void> onSessionEnded() async {
    if (!_client.isSupported || _uid == null) return;
    _uid = null;
    await _turnOff();
  }

  /// [PrefKeys.pushFor] stays until it worked, so it is tried again at the
  /// next start or sign-in.
  Future<void> _turnOff() => _inOrder(() async {
    // Someone signed in while this waited: their own "on" looks after it.
    if (_uid != null) return;
    await _off();
  });

  Future<void> _off() async {
    if (_prefs.getString(PrefKeys.pushFor) == null) return;
    await _client.unregister().timeout(_timeout);
    _installationId = null;
    await _prefs.remove(PrefKeys.pushFor);
  }

  /// Nobody with a profile is signed in: push must be off. Finishes a
  /// sign-out that did not work, also when the app was closed meanwhile.
  Future<void> onSignedOut() async {
    if (!_client.isSupported || _uid != null) return;
    await _turnOff();
  }

  /// True when the app should explain and ask: once, and only when the phone
  /// was never asked.
  Future<bool> shouldAsk() async {
    if (!_client.isSupported || _uid == null) return false;
    if (_prefs.getBool(PrefKeys.pushAsked) ?? false) return false;
    try {
      return await _client.permission() == PushPermission.notAsked;
    } on Object {
      return false;
    }
  }

  /// The user answered our explanation. [yes] opens the phone's question.
  Future<void> answer({required bool yes}) => _quietly(() async {
    final String? uid = _uid;
    await _prefs.setBool(PrefKeys.pushAsked, true);
    if (yes &&
        await _client.askPermission() == PushPermission.granted &&
        uid != null) {
      await _inOrder(() => _turnOn(uid));
    }
  });

  static Future<void> _quietly(Future<void> Function() action) async {
    try {
      await action();
    } on Object catch (e) {
      // The type only: the message could hold the installation id.
      if (kDebugMode) debugPrint('Bilmarra push: ${e.runtimeType}');
    }
  }
}

final pushServiceProvider = Provider<PushService>((ref) {
  final PushService service = PushService(ref);
  ref.onDispose(service.dispose);
  return service;
});
