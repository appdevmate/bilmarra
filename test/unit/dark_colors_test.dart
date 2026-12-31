import 'package:bilmarra/core/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

double contrast(Color a, Color b) {
  final double x = a.computeLuminance() + 0.05;
  final double y = b.computeLuminance() + 0.05;
  return x > y ? x / y : y / x;
}

void main() {
  test('dark mode: text is readable on every surface (4.5:1)', () {
    final ColorScheme c = AppTheme.dark().colorScheme;
    for (final Color surface in <Color>[
      c.surface,
      c.surfaceContainerLowest,
      c.surfaceContainerLow,
      c.surfaceContainer,
      c.surfaceContainerHigh,
      c.surfaceContainerHighest,
    ]) {
      expect(contrast(c.onSurface, surface), greaterThan(4.5));
      expect(contrast(c.onSurfaceVariant, surface), greaterThan(4.5));
    }
    expect(
      contrast(c.onSecondaryContainer, c.secondaryContainer),
      greaterThan(4.5),
    );
    expect(contrast(c.secondary, c.surface), greaterThan(4.5));
  });
}
