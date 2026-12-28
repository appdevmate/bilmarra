import 'package:material_ui/material_ui.dart';

/// Brand colors from SPEC section 2.
abstract final class AppColors {
  static const Color primary = Color(0xFF16A085);
  static const Color secondary = Color(0xFF173B45);
  static const Color accent = Color(0xFFFFB84D);

  /// Filled stars on a light page.
  static const Color starOnLight = Color(0xFFB26A00);
  static const Color background = Color(0xFFF7F9FA);
  static const Color white = Color(0xFFFFFFFF);

  /// Dark mode surfaces, derived from the secondary brand color.
  static const Color darkBackground = Color(0xFF0E2329);
  static const Color darkSurface = Color(0xFF173B45);
}
