import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../shared/widgets/status_chip.dart';
import '../domain/item_request.dart';
import '../domain/request_failure.dart';
import '../domain/request_form.dart';

/// Maps request enums to localized labels, icons and colors.
extension RequestStatusLabel on RequestStatus {
  String label(AppLocalizations l10n) => l10n.requestStatus(name);

  IconData get icon => switch (this) {
    RequestStatus.submitted => Icons.outbox_outlined,
    RequestStatus.reviewing => Icons.visibility_outlined,
    RequestStatus.negotiating => Icons.swap_horiz,
    RequestStatus.quoteAccepted => Icons.handshake_outlined,
    RequestStatus.rejected => Icons.block,
    RequestStatus.cancelled => Icons.cancel_outlined,
    RequestStatus.expired => Icons.timer_off_outlined,
  };

  StatusTone get tone => switch (this) {
    RequestStatus.quoteAccepted => StatusTone.good,
    RequestStatus.rejected ||
    RequestStatus.cancelled ||
    RequestStatus.expired => StatusTone.closed,
    _ => StatusTone.waiting,
  };
}

extension DeclineReasonLabel on DeclineReason {
  String label(AppLocalizations l10n) => l10n.declineReasonLabel(name);
}

extension OfferStatusLabel on OfferStatus {
  String label(AppLocalizations l10n) => l10n.offerStatusLabel(name);
}

extension RequestFailureMessage on RequestFailure {
  String message(AppLocalizations l10n) => l10n.requestFailure(code.name);
}

/// Text for a backend close reason (`trip_full` -> "The trip became full.").
String closeReasonText(AppLocalizations l10n, String? reason) {
  final String camel = (reason ?? '').replaceAllMapped(
    RegExp(r'_([a-z])'),
    (Match m) => m[1]!.toUpperCase(),
  );
  return l10n.requestCloseReason(camel.isEmpty ? 'other' : camel);
}

/// Message for a form field error.
String? requestFieldMessage(
  AppLocalizations l10n,
  RequestField field,
  RequestFieldError? error,
) {
  if (error == null) return null;
  return switch (error) {
    RequestFieldError.required =>
      field == RequestField.delivery
          ? l10n.requestErrorDelivery
          : l10n.requestErrorRequired,
    RequestFieldError.tooShort => l10n.requestErrorTooShort,
    RequestFieldError.tooLong => l10n.requestErrorTooLong(switch (field) {
      RequestField.itemName => RequestLimits.itemNameMax,
      RequestField.brand => RequestLimits.brandMax,
      RequestField.description => RequestLimits.descriptionMax,
      RequestField.instructions => RequestLimits.instructionsMax,
      _ => RequestLimits.offerNoteMax,
    }),
    RequestFieldError.outOfRange => switch (field) {
      RequestField.quantity => l10n.requestErrorRange(
        RequestLimits.quantityMin,
        RequestLimits.quantityMax,
      ),
      RequestField.fee => l10n.requestErrorRange(
        RequestLimits.feeMinQar,
        RequestLimits.feeMaxQar,
      ),
      _ => l10n.requestErrorRange(
        RequestLimits.priceMinQar,
        RequestLimits.priceMaxQar,
      ),
    },
    RequestFieldError.budgetBelowPrice => l10n.requestErrorBudget,
    RequestFieldError.contactInfo => l10n.requestErrorContact,
    RequestFieldError.badLink => l10n.requestErrorLink,
    RequestFieldError.notConfirmed => l10n.requestErrorAllowed,
  };
}

/// Small colored status chip for lists and the request page.
class RequestStatusChip extends StatelessWidget {
  const RequestStatusChip({required this.status, super.key});

  final RequestStatus status;

  @override
  Widget build(BuildContext context) => StatusChip(
    tone: status.tone,
    icon: status.icon,
    label: status.label(AppLocalizations.of(context)),
  );
}
