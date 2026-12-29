import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/errors/app_failure.dart';
import '../../authentication/domain/auth_user.dart';
import '../../authentication/presentation/auth_messages.dart';
import '../../profile/application/profile_providers.dart';
import '../../trips/presentation/widgets/trip_card.dart' show VerificationBadge;
import '../application/identity_providers.dart';
import '../domain/verification_steps.dart';
import 'identity_check_section.dart';

/// Shows the verification level (set by the backend) and the steps left
/// for Level 1 (verified email + verified phone).
class VerificationStatusCard extends ConsumerStatefulWidget {
  const VerificationStatusCard({
    required this.user,
    required this.level,
    super.key,
  });

  final AuthUser user;
  final int level;

  @override
  ConsumerState<VerificationStatusCard> createState() =>
      _VerificationStatusCardState();
}

class _VerificationStatusCardState
    extends ConsumerState<VerificationStatusCard> {
  bool _busy = false;

  Future<void> _refresh() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final int level = await ref
          .read(profileRepositoryProvider)
          .refreshVerification();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            level > 0 ? l10n.verifiedLevel(level) : l10n.notVerified,
          ),
        ),
      );
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.authFailure(e.code))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final VerificationSteps steps = VerificationSteps.of(widget.user);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                VerificationBadge(level: widget.level),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.level > 0
                        ? l10n.verifiedLevel(widget.level)
                        : l10n.notVerified,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              l10n.verificationLevel1Help,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            _Step(done: steps.emailVerified, label: l10n.verificationStepEmail),
            _Step(done: steps.phoneVerified, label: l10n.verificationStepPhone),
            if (widget.level < 1 && steps.level1Ready) ...<Widget>[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _busy ? null : _refresh,
                icon: _busy
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh),
                label: Text(l10n.verificationCheckAgain),
              ),
            ],
            if (widget.level == 1 && ref.watch(identityCheckAvailableProvider))
              const IdentityCheckSection(),
          ],
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.done, required this.label});

  final bool done;
  final String label;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: AppLocalizations.of(context).verificationStepStatus(
        label,
        done
            ? AppLocalizations.of(context).stepDone
            : AppLocalizations.of(context).stepNotDone,
      ),
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: <Widget>[
            Icon(
              done ? Icons.check_circle : Icons.radio_button_unchecked,
              size: 20,
              color: done ? scheme.primary : scheme.outline,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(label)),
          ],
        ),
      ),
    );
  }
}
