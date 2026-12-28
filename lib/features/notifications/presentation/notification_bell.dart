import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/routing/app_routes.dart';
import '../../chat/domain/chat.dart' show unreadBadgeText;
import '../../profile/application/profile_providers.dart';
import '../application/notifications_providers.dart';

/// The bell on Home with the unread number. Guests are asked to sign in.
class NotificationBell extends ConsumerWidget {
  const NotificationBell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final int unread = ref.watch(unreadNotificationsProvider);
    final bool guest =
        ref.watch(sessionStatusProvider) == SessionStatus.signedOut;
    return IconButton(
      tooltip: AppLocalizations.of(context).notificationsUnread(unread),
      onPressed: () => guest
          ? context.go(AppRoutes.signInFrom(AppRoutes.notifications))
          : context.push(AppRoutes.notifications),
      icon: ExcludeSemantics(
        child: Badge(
          isLabelVisible: unread > 0,
          label: Text(unreadBadgeText(unread)),
          child: Icon(
            unread > 0 ? Icons.notifications : Icons.notifications_none,
          ),
        ),
      ),
    );
  }
}
