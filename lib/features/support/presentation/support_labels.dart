import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../shared/widgets/status_chip.dart';
import '../domain/support_request.dart';

extension SupportFailureMessage on SupportFailure {
  String message(AppLocalizations l10n) => switch (code) {
    SupportFailureCode.openLimit => l10n.helpOpenLimit,
    SupportFailureCode.confirmFirst => l10n.helpConfirmFirst,
    SupportFailureCode.rateLimited => l10n.helpRateLimit,
    SupportFailureCode.closed => l10n.helpClosedNote,
    SupportFailureCode.full => l10n.helpFull,
    SupportFailureCode.invalidText => l10n.helpTextInvalid,
    SupportFailureCode.notFound => l10n.helpGone,
    SupportFailureCode.network => l10n.authErrorNetwork,
    SupportFailureCode.unknown => l10n.errorGeneric,
  };
}

class SupportStatusChip extends StatelessWidget {
  const SupportStatusChip({required this.status, super.key});

  final SupportStatus status;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return switch (status) {
      SupportStatus.waiting => StatusChip(
        tone: StatusTone.waiting,
        icon: Icons.hourglass_empty,
        label: l10n.helpStatusWaiting,
      ),
      SupportStatus.answered => StatusChip(
        tone: StatusTone.good,
        icon: Icons.mark_chat_read_outlined,
        label: l10n.helpStatusAnswered,
      ),
      SupportStatus.closed => StatusChip(
        tone: StatusTone.closed,
        icon: Icons.lock_outline,
        label: l10n.helpStatusClosed,
      ),
    };
  }
}
