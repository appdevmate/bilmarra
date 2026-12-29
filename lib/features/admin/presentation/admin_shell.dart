import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/locale_controller.dart';
import '../../../core/theme/theme_mode_controller.dart';
import '../application/admin_providers.dart';
import '../domain/admin_query.dart';
import '../l10n/generated/admin_localizations.dart';
import 'admin_routes.dart';
import 'admin_widgets.dart';

/// The menu beside the page (PC), or in a drawer (tablet).
class AdminShell extends StatelessWidget {
  const AdminShell({required this.path, required this.child, super.key});

  final String path;
  final Widget child;

  static const double wide = 1000;

  @override
  Widget build(BuildContext context) {
    final bool isWide = MediaQuery.sizeOf(context).width >= wide;
    final Widget page = SafeArea(
      child: Column(
        children: <Widget>[
          const AdminTestBanner(),
          Expanded(child: child),
        ],
      ),
    );
    if (!isWide) {
      return Scaffold(
        appBar: AppBar(title: Text(context.l.appTitle)),
        drawer: Drawer(child: _Menu(path: path, inDrawer: true)),
        body: page,
      );
    }
    return Scaffold(
      body: Row(
        children: <Widget>[
          SizedBox(
            width: 264,
            child: Material(
              color: Theme.of(context).colorScheme.surface,
              child: _Menu(path: path),
            ),
          ),
          const VerticalDivider(width: 1),
          Expanded(child: page),
        ],
      ),
    );
  }
}

/// Always visible, also before signing in.
class AdminTestBanner extends StatelessWidget {
  const AdminTestBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      color: colors.tertiaryContainer,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.science_outlined,
            size: 18,
            color: colors.onTertiaryContainer,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              context.l.testBanner,
              style: TextStyle(color: colors.onTertiaryContainer),
            ),
          ),
        ],
      ),
    );
  }
}

class _Menu extends ConsumerWidget {
  const _Menu({required this.path, this.inDrawer = false});

  final String path;
  final bool inDrawer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AdminLocalizations l = context.l;
    Widget item(String location, IconData icon, String label) {
      final bool selected = path == location || path.startsWith('$location/');
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        child: ListTile(
          selected: selected,
          selectedTileColor: Theme.of(context).colorScheme.primaryContainer,
          selectedColor: Theme.of(context).colorScheme.onPrimaryContainer,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          leading: Icon(icon),
          title: Text(label),
          onTap: () {
            if (inDrawer) Navigator.of(context).pop();
            // The menu opens a fresh list.
            ref.read(adminSearchProvider.notifier).set(null);
            context.go(location);
          },
        ),
      );
    }

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: 12),
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 8, 28, 16),
            child: Text(
              l.appTitle,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          item(AdminRoutes.overview, Icons.dashboard_outlined, l.navOverview),
          for (final AdminListKind k in AdminListKind.values)
            if (k != AdminListKind.log)
              item(AdminRoutes.list(k), k.icon, k.label(l)),
          item(AdminRoutes.settings, Icons.settings_outlined, l.navSettings),
          item(
            AdminRoutes.list(AdminListKind.log),
            AdminListKind.log.icon,
            l.navLog,
          ),
          const Divider(height: 24),
          const DisplayControls(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: ListTile(
              leading: const Icon(Icons.logout),
              title: Text(l.signOut),
              onTap: () => ref.read(adminAuthRepositoryProvider).signOut(),
            ),
          ),
        ],
      ),
    );
  }
}

/// Language and light or dark. Also on the sign-in page.
class DisplayControls extends ConsumerWidget {
  const DisplayControls({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AdminLocalizations l = context.l;
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        children: <Widget>[
          ListTile(
            leading: const Icon(Icons.language),
            title: Text(l.language),
            onTap: () => ref
                .read(localeControllerProvider.notifier)
                .setLocale(Locale(context.language == 'ar' ? 'en' : 'ar')),
          ),
          ListTile(
            leading: Icon(
              dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            ),
            title: Text(dark ? l.themeLight : l.themeDark),
            onTap: () => ref
                .read(themeModeControllerProvider.notifier)
                .setThemeMode(dark ? ThemeMode.light : ThemeMode.dark),
          ),
        ],
      ),
    );
  }
}
