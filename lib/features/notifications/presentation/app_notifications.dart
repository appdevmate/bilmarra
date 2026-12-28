import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/clock_provider.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/localization/locale_controller.dart';
import '../../../core/push/push_service.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/routing/app_routes.dart';
import '../../profile/application/profile_providers.dart';
import '../application/notifications_providers.dart';
import '../domain/app_notification.dart';

/// The notification work that belongs to no page (Phase 8, ADR 0012):
/// - a small banner when an entry arrives while the app is open;
/// - push on for the signed-in user;
/// - opening the page of a tapped push, once the session is known and the
///   splash screen is over;
/// - the question about phone notifications.
class AppNotifications extends ConsumerStatefulWidget {
  const AppNotifications({
    required this.messenger,
    required this.child,
    super.key,
  });

  final GlobalKey<ScaffoldMessengerState> messenger;
  final Widget child;

  @override
  ConsumerState<AppNotifications> createState() => _AppNotificationsState();
}

class _AppNotificationsState extends ConsumerState<AppNotifications> {
  late final GoRouter _router = ref.read(routerProvider);

  /// The newest entry already seen in this session. Null: nothing loaded
  /// yet, so the first list never shows a banner.
  DateTime? _newest;

  /// Older entries show no banner (like the push, which is not sent then).
  static const Duration _fresh = Duration(hours: 1);
  bool _opening = false;

  @override
  void initState() {
    super.initState();
    ref
      ..listenManual(currentUidProvider, (_, _) => _newest = null)
      ..listenManual(notificationsProvider, (_, next) => _onList(next))
      ..listenManual(sessionStatusProvider, (_, SessionStatus s) {
        final PushService push = ref.read(pushServiceProvider);
        final String? uid = ref.read(currentUidProvider);
        if (s == SessionStatus.ready && uid != null) {
          unawaited(push.onSessionReady(uid));
        } else if (s == SessionStatus.signedOut ||
            s == SessionStatus.needsProfile) {
          unawaited(push.onSignedOut());
        }
        _openTarget();
      }, fireImmediately: true)
      ..listenManual(pushTargetProvider, (_, _) => _openTarget())
      ..listenManual(pushAskProvider, (_, _) => unawaited(_ask()));
    _router.routerDelegate.addListener(_openTarget);
    unawaited(ref.read(pushServiceProvider).start());
  }

  @override
  void dispose() {
    _router.routerDelegate.removeListener(_openTarget);
    super.dispose();
  }

  /// The path of the page on top (a pushed page too).
  String? get _path {
    final RouteMatchList pages = _router.routerDelegate.currentConfiguration;
    return pages.isEmpty ? null : pages.last.matchedLocation;
  }

  AppLocalizations get _l10n => lookupAppLocalizations(
    ref.read(localeControllerProvider) ?? kSupportedLocales.first,
  );

  void _onList(AsyncValue<List<AppNotification>> next) {
    final List<AppNotification>? list = next.value;
    if (list == null || next.isLoading || next.hasError) return;
    final DateTime? before = _newest;
    final DateTime start = DateTime.fromMillisecondsSinceEpoch(0);
    _newest = list.isEmpty ? before ?? start : list.first.createdAt;
    if (before == null || list.isEmpty) return;
    final AppNotification n = list.first;
    if (n.isRead || !n.createdAt.isAfter(before)) return;
    // The first list can be the empty one saved on the phone: what comes
    // after it is not always new.
    if (ref.read(clockProvider)().difference(n.createdAt) > _fresh) return;
    final String? path = _path;
    final String? route = n.route;
    // Already looking at it.
    if (path == null || path == AppRoutes.notifications || path == route) {
      return;
    }
    final AppLocalizations l10n = _l10n;
    widget.messenger.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          persist: false,
          content: Text(
            '${l10n.notificationTitle(n.type.name)}\n'
            '${l10n.notificationBody(n.type.name)}',
          ),
          action: route == null
              ? null
              : SnackBarAction(
                  label: l10n.notificationOpen,
                  onPressed: () {
                    unawaited(ref.read(notificationActionsProvider).opened(n));
                    unawaited(_router.push(route));
                  },
                ),
        ),
      );
  }

  /// Opens the page of a tapped push. Waits for the session, so the sign-in
  /// guard decides with the real user, and for the splash screen, which
  /// would replace the page.
  void _openTarget() {
    if (_opening || ref.read(pushTargetProvider) == null) return;
    final String? path = _path;
    if (path == null || path == AppRoutes.splash) return;
    final SessionStatus status = ref.read(sessionStatusProvider);
    // Without a profile (no connection) the guard would send it to Home.
    if (status == SessionStatus.loading ||
        status == SessionStatus.unavailable) {
      return;
    }
    _opening = true;
    // Not while the router or a provider is still changing.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _opening = false;
      if (!mounted) return;
      final PushTarget? target = ref.read(pushTargetProvider.notifier).take();
      if (target == null || target.route == _path) return;
      // With a page open, "back" returns to it (a form may be half filled).
      if (target.coldStart || status != SessionStatus.ready) {
        _router.go(target.route);
      } else {
        unawaited(_router.push(target.route));
      }
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  Future<void> _ask() async {
    final PushService push = ref.read(pushServiceProvider);
    if (!await push.shouldAsk()) return;
    // The form that asked opens its result page now. A dialog opened on the
    // old page would close with it: wait until the new page is there.
    for (int i = 0; i < 3; i++) {
      WidgetsBinding.instance.scheduleFrame();
      await WidgetsBinding.instance.endOfFrame;
    }
    if (!mounted) return;
    final BuildContext? context =
        _router.routerDelegate.navigatorKey.currentContext;
    if (context == null || !context.mounted) return;
    final AppLocalizations l10n = _l10n;
    final bool? yes = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialog) => AlertDialog(
        scrollable: true,
        icon: const Icon(Icons.notifications_active_outlined),
        title: Text(l10n.notificationsAskTitle),
        content: Text(l10n.notificationsAskBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(false),
            child: Text(l10n.requestNotNow),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialog).pop(true),
            child: Text(l10n.notificationsTurnOn),
          ),
        ],
      ),
    );
    // Closed without an answer (its page went away): ask another time.
    if (yes != null) await push.answer(yes: yes);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
