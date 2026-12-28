import 'package:material_ui/material_ui.dart';

import '../../core/localization/generated/app_localizations.dart';
import '../../core/theme/app_colors.dart';

/// The colour of a filled star. The brand amber is too light on a light
/// page (icons need a contrast of 3:1).
Color starColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? AppColors.accent
    : AppColors.starOnLight;

/// "Trusted traveler" (SPEC 6, Level 3): a small mark, or a label that
/// explains itself when tapped. The backend decides who has it.
class TrustedBadge extends StatelessWidget {
  const TrustedBadge({this.withLabel = false, super.key});

  final bool withLabel;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    if (!withLabel) {
      return Tooltip(
        message: l10n.trustedTraveler,
        child: Semantics(
          label: l10n.trustedTraveler,
          excludeSemantics: true,
          child: Icon(Icons.workspace_premium, color: colors.primary, size: 22),
        ),
      );
    }
    return ActionChip(
      avatar: Icon(Icons.workspace_premium, color: colors.primary),
      label: Text(l10n.trustedTraveler),
      onPressed: () => showDialog<void>(
        context: context,
        builder: (BuildContext dialog) => AlertDialog(
          scrollable: true,
          icon: Icon(Icons.workspace_premium, color: colors.primary),
          title: Text(l10n.trustedTraveler),
          content: Text(l10n.trustedTravelerBody),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialog).pop(),
              child: Text(l10n.ok),
            ),
          ],
        ),
      ),
    );
  }
}
