import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../shared/utils/formatters.dart';
import '../domain/chat_failure.dart';

extension ChatFailureText on ChatFailure {
  String message(AppLocalizations l10n) => l10n.chatFailure(code.name);
}

/// "Today", "Yesterday" or the date, for a day header.
String chatDayLabel(BuildContext context, DateTime day, DateTime now) {
  final AppLocalizations l10n = AppLocalizations.of(context);
  final DateTime today = DateTime(now.year, now.month, now.day);
  final int diff = today.difference(day).inDays;
  if (diff == 0) return l10n.chatToday;
  if (diff == 1) return l10n.chatYesterday;
  return Formatters.date(context, day);
}
