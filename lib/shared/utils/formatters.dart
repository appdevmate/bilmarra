import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/localization/generated/app_localizations.dart';

/// Locale-aware formatting. Amounts are information only (no payments).
abstract final class Formatters {
  /// Call once at startup. Uses Western digits (0-9) for Arabic dates too,
  /// so dates match numbers, fees and distances (common in Qatar).
  static void init() {
    DateFormat.useNativeDigitsByDefaultFor('ar', false);
  }

  static String _locale(BuildContext context) =>
      Localizations.localeOf(context).toLanguageTag();

  /// "15 QAR" / "15 ر.ق".
  static String qar(BuildContext context, int amount) =>
      AppLocalizations.of(context).currencyAmount(
        NumberFormat.decimalPattern(_locale(context)).format(amount),
      );

  static String decimal(BuildContext context, double value) =>
      NumberFormat('#,##0.#', _locale(context)).format(value);

  /// Short day + time, for example "Mon 14 Dec, 5:30 PM".
  static String dayTime(BuildContext context, DateTime value) =>
      DateFormat.MMMEd(_locale(context)).add_jm().format(value);

  static String time(BuildContext context, DateTime value) =>
      DateFormat.jm(_locale(context)).format(value);

  static String date(BuildContext context, DateTime value) =>
      DateFormat.yMMMEd(_locale(context)).format(value);
}
