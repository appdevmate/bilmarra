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

  /// Fields, chips, menus and sheets in dark mode: the same blue-green in
  /// steps. The greys that Material makes from the brand green look brown
  /// beside it (BLM-T-0106).
  static const Color darkLowest = Color(0xFF0A1B20);
  static const Color darkLow = Color(0xFF13323B);
  static const Color darkContainer = Color(0xFF1A414C);
  static const Color darkHigh = Color(0xFF1F4853);
  static const Color darkHighest = Color(0xFF254F5B);
  static const Color darkOutline = Color(0xFF3D616C);

  /// Chosen chips, second buttons and notes in dark mode, and text on them.
  static const Color darkChosen = Color(0xFF2B5866);
  static const Color darkOnChosen = Color(0xFFD3EAF1);
  static const Color darkSecondary = Color(0xFF9CCBD8);
}
