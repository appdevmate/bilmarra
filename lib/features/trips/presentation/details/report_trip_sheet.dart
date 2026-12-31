import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../application/trips_providers.dart';
import '../../domain/trip_report.dart';

/// Report a trip (reason + optional note). Sent through `reportContent`;
/// one report per trip per user. Returns true when sent.
Future<bool?> showReportTripSheet(BuildContext context, String tripId) =>
    showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => ReportTripSheet(tripId: tripId),
    );

/// Sends a report; throws [ReportException] or a feature failure.
typedef ReportSend = Future<void> Function(ReportReason reason, String? note);

/// The same sheet for another target (Phase 6: a conversation). [send]
/// does the call; a [ReportException] or any error with a `message`
/// shows as text. Returns true when sent.
Future<bool?> showReportSheet(
  BuildContext context, {
  required String title,
  required String body,
  required ReportSend send,
  String? Function(Object error)? failureText,
}) => showModalBottomSheet<bool>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  builder: (_) => ReportTripSheet(
    tripId: '',
    title: title,
    body: body,
    send: send,
    failureText: failureText,
  ),
);

class ReportTripSheet extends ConsumerStatefulWidget {
  const ReportTripSheet({
    required this.tripId,
    this.title,
    this.body,
    this.send,
    this.failureText,
    super.key,
  });

  final String tripId;

  /// Phase 6: another target (title, text and the call that sends it).
  final String? title;
  final String? body;
  final ReportSend? send;

  /// Text for an error that is not a [ReportException].
  final String? Function(Object error)? failureText;

  @override
  ConsumerState<ReportTripSheet> createState() => _ReportTripSheetState();
}

class _ReportTripSheetState extends ConsumerState<ReportTripSheet> {
  final TextEditingController _note = TextEditingController();
  ReportReason? _reason;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  String _label(AppLocalizations l10n, ReportReason r) => switch (r) {
    ReportReason.prohibitedItem => l10n.reportReasonProhibited,
    ReportReason.scam => l10n.reportReasonScam,
    ReportReason.contactInfo => l10n.reportReasonContact,
    ReportReason.offensive => l10n.reportReasonOffensive,
    ReportReason.other => l10n.reportReasonOther,
  };

  Future<void> _send() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ReportReason? reason = _reason;
    if (reason == null) {
      setState(() => _error = l10n.reportChooseReason);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final ReportSend? send = widget.send;
      if (send != null) {
        await send(reason, _note.text);
      } else {
        await ref
            .read(reportRepositoryProvider)
            .reportTrip(widget.tripId, reason, _note.text);
      }
      if (mounted) Navigator.of(context).pop(true);
    } on ReportException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = switch (e.failure) {
          ReportFailure.alreadyReported =>
            widget.send == null ? l10n.reportAlready : l10n.reportAlreadyThis,
          ReportFailure.tooManyRequests => l10n.authErrorTooManyRequests,
          ReportFailure.network => l10n.authErrorNetwork,
          ReportFailure.notFound =>
            widget.send == null ? l10n.tripNotFound : l10n.reportGone,
          ReportFailure.unknown => l10n.errorGeneric,
        };
      });
    } catch (e) {
      if (kDebugMode) debugPrint('Bilmarra report error: ${e.runtimeType}');
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = widget.failureText?.call(e) ?? l10n.errorGeneric;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsetsDirectional.only(
        start: 24,
        end: 24,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 16,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              widget.title ?? l10n.reportTripTitle,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              widget.body ?? l10n.reportTripBody,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            RadioGroup<ReportReason>(
              groupValue: _reason,
              onChanged: (ReportReason? r) => setState(() => _reason = r),
              child: Column(
                children: <Widget>[
                  for (final ReportReason r in ReportReason.values)
                    RadioListTile<ReportReason>(
                      contentPadding: EdgeInsets.zero,
                      value: r,
                      title: Text(_label(l10n, r)),
                    ),
                ],
              ),
            ),
            TextField(
              controller: _note,
              maxLength: reportNoteMax,
              maxLines: 3,
              decoration: InputDecoration(labelText: l10n.reportNoteLabel),
            ),
            InlineError(_error),
            const SizedBox(height: 12),
            BusyButton(
              label: l10n.reportSend,
              busy: _busy,
              icon: Icons.flag_outlined,
              onPressed: _send,
            ),
          ],
        ),
      ),
    );
  }
}
