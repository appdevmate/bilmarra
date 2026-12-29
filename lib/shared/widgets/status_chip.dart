import 'package:material_ui/material_ui.dart';

/// What a status means for the user. Each has its own easy-to-read colors.
enum StatusTone { waiting, good, closed, problem }

/// Small colored status label with an icon, for lists and detail pages.
class StatusChip extends StatelessWidget {
  const StatusChip({
    required this.tone,
    required this.icon,
    required this.label,
    super.key,
  });

  final StatusTone tone;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    // Text and background as Material pairs: the brand colors are too light
    // for small text on a tint of themselves.
    final (Color text, Color back) = switch (tone) {
      StatusTone.waiting => (
        colors.onTertiaryContainer,
        colors.tertiaryContainer,
      ),
      StatusTone.good => (colors.onPrimaryContainer, colors.primaryContainer),
      StatusTone.closed => (
        colors.onSurfaceVariant,
        colors.surfaceContainerHighest,
      ),
      StatusTone.problem => (colors.onErrorContainer, colors.errorContainer),
    };
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 10,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: back,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 16, color: text),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                color: text,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
