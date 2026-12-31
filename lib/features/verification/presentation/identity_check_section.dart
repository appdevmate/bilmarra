import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/identity_providers.dart';
import '../domain/identity_check.dart';

/// "Confirm your identity" (Level 2). MOCK, labelled "Test version": it asks
/// for no document and no photo.
class IdentityCheckSection extends ConsumerStatefulWidget {
  const IdentityCheckSection({super.key});

  @override
  ConsumerState<IdentityCheckSection> createState() =>
      _IdentityCheckSectionState();
}

class _IdentityCheckSectionState extends ConsumerState<IdentityCheckSection> {
  bool _busy = false;

  Future<void> _ask() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    String text = l10n.identitySent;
    try {
      await ref.read(identityRepositoryProvider).request();
    } on Object catch (e) {
      if (kDebugMode) debugPrint('Bilmarra identity check: ${e.runtimeType}');
      text = l10n.errorGeneric;
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Divider(height: 32),
        Text(l10n.identityTitle, style: theme.textTheme.titleSmall),
        const SizedBox(height: 4),
        Text(l10n.identityTestNote, style: theme.textTheme.bodySmall),
        const SizedBox(height: 8),
        switch (ref.watch(myIdentityCheckProvider)) {
          AsyncData(value: IdentityCheck(status: IdentityStatus.pending)) =>
            Text(l10n.identityPending),
          AsyncData(value: final IdentityCheck? check) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (check?.status == IdentityStatus.rejected)
                Text(l10n.identityRejected(check!.reason ?? 'other')),
              if (check?.status == IdentityStatus.revoked)
                Text(l10n.identityRevoked),
              const SizedBox(height: 8),
              BusyButton(
                label: l10n.identityAsk,
                outlined: true,
                busy: _busy,
                onPressed: _ask,
              ),
            ],
          ),
          AsyncError() => ErrorView(
            onRetry: () => ref.invalidate(myIdentityCheckProvider),
          ),
          _ => const LoadingView(),
        },
      ],
    );
  }
}
