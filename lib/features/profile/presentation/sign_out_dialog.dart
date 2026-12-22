import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../shared/widgets/state_views.dart';
import '../../authentication/application/auth_providers.dart';

/// Asks "Sign out?" and signs out when confirmed. A loader shows while the
/// private data saved on the phone is cleared.
Future<void> confirmSignOut(BuildContext context, WidgetRef ref) async {
  final AppLocalizations l10n = AppLocalizations.of(context);
  final bool? ok = await showDialog<bool>(
    context: context,
    builder: (BuildContext dialog) => AlertDialog(
      title: Text(l10n.signOutConfirmTitle),
      content: Text(l10n.signOutConfirmBody),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(dialog).pop(false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialog).pop(true),
          child: Text(l10n.signOut),
        ),
      ],
    ),
  );
  if (ok != true || !context.mounted) return;
  final NavigatorState navigator = Navigator.of(context, rootNavigator: true);
  final SignOutController controller = ref.read(signOutControllerProvider);
  final DialogRoute<void> loader = DialogRoute<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const PopScope(canPop: false, child: LoadingView()),
  );
  unawaited(navigator.push(loader));
  try {
    await controller.signOut();
  } finally {
    // Signing out may already have replaced the page under the loader.
    if (loader.isActive) navigator.removeRoute(loader);
  }
}
