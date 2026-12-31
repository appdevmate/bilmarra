import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/localization/locale_controller.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/theme_mode_controller.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/trust_widgets.dart';
import '../../../shared/widgets/user_text.dart';
import '../../support/presentation/suspended_banner.dart';
import '../../trips/presentation/widgets/trip_card.dart' show VerificationBadge;
import '../application/profile_providers.dart';
import '../application/view_mode_controller.dart';
import '../domain/user_profile.dart';
import 'sign_out_dialog.dart';
import 'widgets/profile_widgets.dart';

/// Profile tab. Guests see a sign-in card; signed-in users see their
/// profile, view mode, account links and settings. Language and theme work
/// for everyone.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final SessionStatus status = ref.watch(sessionStatusProvider);
    final AsyncValue<PublicProfile?> profile = ref.watch(myProfileProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.profileTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          const SuspendedBanner(),
          switch (status) {
            SessionStatus.ready when profile.value != null => _ProfileHeader(
              profile: profile.value!,
            ),
            SessionStatus.loading => const Card(
              child: Padding(padding: EdgeInsets.all(24), child: LoadingView()),
            ),
            SessionStatus.unavailable => Card(
              child: ErrorView(
                onRetry: () => ref.invalidate(myProfileProvider),
              ),
            ),
            SessionStatus.needsProfile => const _FinishProfileCard(),
            _ => const _GuestCard(),
          },
          if (status == SessionStatus.ready) ...<Widget>[
            const SizedBox(height: 16),
            const _ViewModeSwitch(),
            const SizedBox(height: 16),
            Card(
              child: Column(
                children: <Widget>[
                  ListTile(
                    leading: const Icon(Icons.edit_outlined),
                    title: Text(l10n.profileEdit),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push(AppRoutes.profileEdit),
                  ),
                  ListTile(
                    leading: const Icon(Icons.star_outline_rounded),
                    title: Text(l10n.reviewsMine),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () =>
                        context.push(AppRoutes.traveler(profile.value!.uid)),
                  ),
                  ListTile(
                    leading: const Icon(Icons.notifications_none),
                    title: Text(l10n.notificationSettingsTitle),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push(AppRoutes.notificationSettings),
                  ),
                  ListTile(
                    leading: const Icon(Icons.group_add_outlined),
                    title: Text(l10n.inviteTitle),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push(AppRoutes.invite),
                  ),
                  ListTile(
                    leading: const Icon(Icons.favorite_border),
                    title: Text(l10n.favoritesTitle),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push(AppRoutes.favorites),
                  ),
                  ListTile(
                    leading: const Icon(Icons.bookmark_border),
                    title: Text(l10n.addressesTitle),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push(AppRoutes.savedAddresses),
                  ),
                  ListTile(
                    leading: const Icon(Icons.block),
                    title: Text(l10n.blockedTitle),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push(AppRoutes.blockedPeople),
                  ),
                  ListTile(
                    leading: const Icon(Icons.folder_shared_outlined),
                    title: Text(l10n.yourDataTitle),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push(AppRoutes.yourData),
                  ),
                  ListTile(
                    leading: const Icon(Icons.shield_outlined),
                    title: Text(l10n.accountTitle),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push(AppRoutes.account),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          const _Settings(),
          const SizedBox(height: 16),
          // For everyone, also guests.
          Card(
            child: ListTile(
              leading: const Icon(Icons.help_outline),
              title: Text(l10n.helpTitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(AppRoutes.help),
            ),
          ),
          if (status == SessionStatus.ready ||
              status == SessionStatus.needsProfile) ...<Widget>[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => confirmSignOut(context, ref),
              icon: const Icon(Icons.logout),
              label: Text(l10n.signOut),
            ),
          ],
        ],
      ),
    );
  }
}

class _GuestCard extends StatelessWidget {
  const _GuestCard();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const CircleAvatar(child: Icon(Icons.person)),
              title: Text(l10n.profileGuest),
              subtitle: Text(l10n.profileGuestBody),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: () =>
                  context.go(AppRoutes.signInFrom(AppRoutes.profile)),
              child: Text(l10n.authSignInOrCreate),
            ),
          ],
        ),
      ),
    );
  }
}

/// Signed in, but the profile is not finished yet.
class _FinishProfileCard extends StatelessWidget {
  const _FinishProfileCard();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const CircleAvatar(child: Icon(Icons.person_outline)),
              title: Text(l10n.profileFinishTitle),
              subtitle: Text(l10n.profileFinishBody),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: () => context.push(AppRoutes.completeProfile),
              child: Text(l10n.profileFinishButton),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.profile});

  final PublicProfile profile;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final TextTheme text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: <Widget>[
            ProfileAvatar(
              name: profile.displayName,
              photoPath: profile.photoPath,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Flexible(
                        child: UserText(
                          profile.displayName,
                          style: text.titleLarge,
                        ),
                      ),
                      const SizedBox(width: 6),
                      if (profile.isTrustedTraveler) ...const <Widget>[
                        TrustedBadge(),
                        SizedBox(width: 4),
                      ],
                      VerificationBadge(level: profile.verificationLevel),
                    ],
                  ),
                  if (profile.city != null)
                    Text(l10n.area(profile.city!), style: text.bodyMedium),
                  Text(
                    profile.verificationLevel > 0
                        ? l10n.verifiedLevel(profile.verificationLevel)
                        : l10n.notVerified,
                    style: text.bodySmall,
                  ),
                  if (profile.ratingCount > 0)
                    Text(
                      l10n.ratingWithCount(
                        Formatters.decimal(context, profile.ratingAvg),
                        profile.ratingCount,
                      ),
                      style: text.bodySmall,
                    ),
                  if (profile.bio != null) ...<Widget>[
                    const SizedBox(height: 6),
                    UserText(profile.bio!, style: text.bodySmall),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ViewModeSwitch extends ConsumerWidget {
  const _ViewModeSwitch();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ViewMode mode = ref.watch(viewModeControllerProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(l10n.viewModeTitle, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        SegmentedButton<ViewMode>(
          segments: <ButtonSegment<ViewMode>>[
            ButtonSegment<ViewMode>(
              value: ViewMode.customer,
              icon: const Icon(Icons.shopping_bag_outlined),
              label: Text(l10n.viewModeCustomer),
            ),
            ButtonSegment<ViewMode>(
              value: ViewMode.traveler,
              icon: const Icon(Icons.directions_car_outlined),
              label: Text(l10n.viewModeTraveler),
            ),
          ],
          selected: <ViewMode>{mode},
          onSelectionChanged: (Set<ViewMode> s) =>
              ref.read(viewModeControllerProvider.notifier).setMode(s.first),
        ),
        const SizedBox(height: 4),
        Text(l10n.viewModeHelp, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _Settings extends ConsumerWidget {
  const _Settings();

  Future<void> _setLanguage(WidgetRef ref, String code) async {
    await ref.read(localeControllerProvider.notifier).setLocale(Locale(code));
    final String? uid = ref.read(currentUidProvider);
    if (uid != null && ref.read(sessionStatusProvider) == SessionStatus.ready) {
      try {
        await ref
            .read(profileRepositoryProvider)
            .updatePreferredLanguage(uid: uid, languageCode: code);
      } on Exception {
        // Best effort: the device setting already changed. The account
        // setting (used for notifications later) syncs next time.
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Locale current =
        ref.watch(localeControllerProvider) ?? kSupportedLocales.first;
    final ThemeMode mode = ref.watch(themeModeControllerProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          l10n.settingsLanguage,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        SegmentedButton<String>(
          segments: <ButtonSegment<String>>[
            ButtonSegment<String>(
              value: 'ar',
              label: Text(l10n.languageArabic),
            ),
            ButtonSegment<String>(
              value: 'en',
              label: Text(l10n.languageEnglish),
            ),
          ],
          selected: <String>{current.languageCode},
          onSelectionChanged: (Set<String> s) => _setLanguage(ref, s.first),
        ),
        const SizedBox(height: 24),
        Text(l10n.settingsTheme, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        SegmentedButton<ThemeMode>(
          segments: <ButtonSegment<ThemeMode>>[
            ButtonSegment<ThemeMode>(
              value: ThemeMode.system,
              icon: const Icon(Icons.brightness_auto),
              label: Text(l10n.themeSystem),
            ),
            ButtonSegment<ThemeMode>(
              value: ThemeMode.light,
              icon: const Icon(Icons.light_mode),
              label: Text(l10n.themeLight),
            ),
            ButtonSegment<ThemeMode>(
              value: ThemeMode.dark,
              icon: const Icon(Icons.dark_mode),
              label: Text(l10n.themeDark),
            ),
          ],
          selected: <ThemeMode>{mode},
          onSelectionChanged: (Set<ThemeMode> s) => ref
              .read(themeModeControllerProvider.notifier)
              .setThemeMode(s.first),
        ),
      ],
    );
  }
}
