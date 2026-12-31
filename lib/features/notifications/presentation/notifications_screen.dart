import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/routing/app_routes.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/state_views.dart';
import '../../requests/application/requests_providers.dart';
import '../application/notifications_providers.dart';
import '../domain/app_notification.dart';

extension NotificationIcon on NotificationType {
  IconData get icon => switch (this) {
    NotificationType.newRequest => Icons.shopping_bag_outlined,
    NotificationType.newOffer => Icons.swap_horiz,
    NotificationType.offerAccepted ||
    NotificationType.orderConfirmed => Icons.handshake_outlined,
    NotificationType.confirmOrder => Icons.touch_app_outlined,
    NotificationType.requestRejected ||
    NotificationType.requestClosed => Icons.cancel_outlined,
    NotificationType.requestExpired ||
    NotificationType.orderExpired => Icons.timer_off_outlined,
    NotificationType.itemPurchased => Icons.shopping_cart_checkout,
    NotificationType.travelerArriving ||
    NotificationType.meetingSuggested ||
    NotificationType.meetingAgreed => Icons.place_outlined,
    NotificationType.delivered => Icons.inventory_2_outlined,
    NotificationType.customerConfirmed => Icons.thumb_up_outlined,
    NotificationType.orderOnHold => Icons.pause_circle_outline,
    NotificationType.problemOpened ||
    NotificationType.problemUpdate => Icons.report_problem_outlined,
    NotificationType.tripStarting ||
    NotificationType.tripAlert => Icons.directions_car_outlined,
    NotificationType.offerReminder ||
    NotificationType.orderReminder => Icons.alarm,
    NotificationType.leaveReview ||
    NotificationType.newReview => Icons.star_outline_rounded,
    NotificationType.friendJoined => Icons.group_add_outlined,
    NotificationType.tripRemoved => Icons.block,
    NotificationType.supportReply => Icons.support_agent,
    NotificationType.identityResult => Icons.verified_user_outlined,
  };
}

/// The notification list (SPEC 18, screen "Notifications"). Texts are made
/// here from the type, so they follow the language of the app.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  bool _busy = false;

  Future<void> _markAll() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      await ref.read(notificationActionsProvider).markAllRead();
    } on Object catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                e is TimeoutException
                    ? l10n.savedWhenOnline
                    : l10n.errorGeneric,
              ),
            ),
          );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    // Read outside the list: its built items do not follow a theme change.
    final TextStyle? small = Theme.of(context).textTheme.bodySmall;
    final AsyncValue<List<AppNotification>> list = ref.watch(
      notificationsProvider,
    );
    final bool unread = ref.watch(unreadNotificationsProvider) > 0;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.homeNotifications),
        actions: <Widget>[
          IconButton(
            tooltip: l10n.notificationSettingsTitle,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push(AppRoutes.notificationSettings),
          ),
        ],
      ),
      body: SafeArea(
        child: switch (list) {
          AsyncData(value: final List<AppNotification> items)
              when items.isEmpty =>
            SingleChildScrollView(
              child: EmptyView(
                icon: Icons.notifications_none,
                title: l10n.notificationsEmpty,
                message: l10n.notificationsEmptyBody,
              ),
            ),
          AsyncData(value: final List<AppNotification> items) =>
            ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: items.length + 2,
              itemBuilder: (BuildContext context, int i) {
                if (i == 0) {
                  return unread
                      ? Padding(
                          padding: const EdgeInsetsDirectional.fromSTEB(
                            16,
                            0,
                            16,
                            12,
                          ),
                          child: BusyButton(
                            label: l10n.notificationsMarkAll,
                            outlined: true,
                            busy: _busy,
                            onPressed: _markAll,
                          ),
                        )
                      : const SizedBox.shrink();
                }
                if (i == items.length + 1) {
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      l10n.notificationsKept,
                      textAlign: TextAlign.center,
                      style: small,
                    ),
                  );
                }
                final AppNotification n = items[i - 1];
                return _Tile(key: ValueKey<String>(n.id), notification: n);
              },
            ),
          AsyncError() => ErrorView(
            onRetry: () => ref.invalidate(notificationsProvider),
          ),
          _ => const LoadingView(),
        },
      ),
    );
  }
}

class _Tile extends ConsumerWidget {
  const _Tile({required this.notification, super.key});

  final AppNotification notification;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final AppNotification n = notification;
    final String? request = n.requestId;
    // The item name comes from the request (only its two people can read
    // it), never from the entry.
    final String? item = request == null
        ? null
        : ref.watch(requestProvider(request)).value?.item.name;
    final String? route = n.route;
    final DateTime? before = n.deadlineAt;
    return MergeSemantics(
      child: ListTile(
        isThreeLine: true,
        tileColor: n.isRead
            ? null
            : theme.colorScheme.primaryContainer.withValues(alpha: 0.35),
        leading: Icon(n.type.icon, color: theme.colorScheme.primary),
        title: Text(
          l10n.notificationTitle(n.type.name),
          style: TextStyle(fontWeight: n.isRead ? null : FontWeight.w700),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(l10n.notificationBody(n.type.name)),
            if (item != null)
              Text(item, maxLines: 1, overflow: TextOverflow.ellipsis),
            if (before != null)
              Text(
                l10n.notificationBefore(Formatters.dayTime(context, before)),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            Text(
              Formatters.dayTime(context, n.createdAt),
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
        trailing: n.isRead
            ? null
            : Semantics(
                label: l10n.notificationUnread,
                child: Icon(
                  Icons.circle,
                  size: 12,
                  color: theme.colorScheme.primary,
                ),
              ),
        onTap: () {
          unawaited(ref.read(notificationActionsProvider).opened(n));
          if (route != null) context.push(route);
        },
      ),
    );
  }
}
