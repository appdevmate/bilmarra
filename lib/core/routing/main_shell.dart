import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/chat/application/chat_providers.dart';
import '../../features/chat/domain/chat.dart';
import '../localization/generated/app_localizations.dart';

/// Bottom navigation with the five tabs from SPEC section 25.
/// The Orders tab shows the number of unread chat messages (Phase 6).
class MainShell extends ConsumerWidget {
  const MainShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final int unread = ref.watch(chatUnreadProvider).value?.total ?? 0;
    Widget badged(IconData icon) => Badge(
      isLabelVisible: unread > 0,
      label: Text(unreadBadgeText(unread)),
      child: Icon(icon),
    );
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (int index) => navigationShell.goBranch(
          index,
          initialLocation: index == navigationShell.currentIndex,
        ),
        destinations: <NavigationDestination>[
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home),
            label: l10n.navHome,
          ),
          NavigationDestination(
            icon: const Icon(Icons.explore_outlined),
            selectedIcon: const Icon(Icons.explore),
            label: l10n.navTrips,
          ),
          NavigationDestination(
            icon: const Icon(Icons.add_circle_outline),
            selectedIcon: const Icon(Icons.add_circle),
            label: l10n.navPostTrip,
          ),
          NavigationDestination(
            icon: badged(Icons.receipt_long_outlined),
            selectedIcon: badged(Icons.receipt_long),
            label: l10n.navOrders,
            tooltip: unread > 0
                ? l10n.chatUnreadTab(l10n.navOrders, unread)
                : null,
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline),
            selectedIcon: const Icon(Icons.person),
            label: l10n.navProfile,
          ),
        ],
      ),
    );
  }
}
