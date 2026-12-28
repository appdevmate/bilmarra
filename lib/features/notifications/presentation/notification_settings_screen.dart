import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/push/push_client.dart';
import '../../../core/push/push_service.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/notifications_providers.dart';
import '../domain/app_notification.dart';

final _permissionProvider = FutureProvider.autoDispose<PushPermission>(
  (ref) => ref.watch(pushClientProvider).permission(),
);

/// Settings > Notifications: what may be sent to the phone (SPEC 18). The
/// list inside the app is not changed by the switches.
class NotificationSettingsScreen extends ConsumerStatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  ConsumerState<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends ConsumerState<NotificationSettingsScreen> {
  /// The switches as tapped, until the backend has them.
  NotificationPrefs? _saving;
  bool _asking = false;

  Future<void> _save(NotificationPrefs next) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    setState(() => _saving = next);
    try {
      await ref.read(notificationActionsProvider).savePrefs(next);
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
      if (mounted) setState(() => _saving = null);
    }
  }

  Future<void> _turnOn() async {
    setState(() => _asking = true);
    await ref.read(pushServiceProvider).answer(yes: true);
    if (!mounted) return;
    ref.invalidate(_permissionProvider);
    setState(() => _asking = false);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<NotificationPrefs> stored = ref.watch(
      notificationPrefsProvider,
    );
    final bool busy = _saving != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.notificationSettingsTitle),
        bottom: busy
            ? const PreferredSize(
                preferredSize: Size.fromHeight(4),
                child: LinearProgressIndicator(),
              )
            : null,
      ),
      body: SafeArea(
        child: switch (stored) {
          AsyncData(:final NotificationPrefs value) => _list(
            l10n,
            _saving ?? value,
            busy,
          ),
          AsyncError() => ErrorView(
            onRetry: () => ref.invalidate(notificationPrefsProvider),
          ),
          _ => const LoadingView(),
        },
      ),
    );
  }

  Widget _list(AppLocalizations l10n, NotificationPrefs p, bool busy) {
    Widget line(
      String group,
      bool value,
      NotificationPrefs Function(bool) next,
    ) => SwitchListTile(
      title: Text(l10n.notificationGroup(group)),
      subtitle: Text(l10n.notificationGroupHint(group)),
      value: value,
      onChanged: busy ? null : (bool v) => _save(next(v)),
    );
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(l10n.notificationSettingsBody),
        ),
        _phone(l10n),
        line('orders', p.orders, (bool v) => p.copyWith(orders: v)),
        line('messages', p.messages, (bool v) => p.copyWith(messages: v)),
        line('reviews', p.reviews, (bool v) => p.copyWith(reviews: v)),
        line('tripAlerts', p.tripAlerts, (bool v) => p.copyWith(tripAlerts: v)),
      ],
    );
  }

  /// What the phone itself allows.
  Widget _phone(AppLocalizations l10n) {
    final bool supported = ref.watch(pushClientProvider).isSupported;
    final PushPermission? permission = ref.watch(_permissionProvider).value;
    if (supported &&
        (permission == null || permission == PushPermission.granted)) {
      return const SizedBox(height: 12);
    }
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.all(16),
      color: colors.tertiaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: <Widget>[
            Text(
              !supported
                  ? l10n.notificationsNotConnected
                  : permission == PushPermission.notAsked
                  ? l10n.notificationsAskBody
                  : l10n.notificationsPhoneOff,
              style: TextStyle(color: colors.onTertiaryContainer),
            ),
            if (supported && permission == PushPermission.notAsked)
              BusyButton(
                label: l10n.notificationsTurnOn,
                busy: _asking,
                onPressed: _turnOn,
              ),
          ],
        ),
      ),
    );
  }
}
