import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../shared/utils/formatters.dart';
import '../application/requests_providers.dart';
import '../domain/item_request.dart';
import '../domain/request_form.dart';
import '../../trips/domain/trip_draft.dart' show parseWholeNumber;
import 'request_details_screen.dart';
import 'request_labels.dart';

/// Accept, counter-offer, decline and cancel on a request. Every action
/// asks first (accept shows the fee and the payment reminder) and goes
/// through a callable; the backend decides in the end.
class RequestActionsBar extends ConsumerStatefulWidget {
  const RequestActionsBar({
    required this.request,
    required this.options,
    super.key,
  });

  final ItemRequest request;
  final RequestOptions options;

  @override
  ConsumerState<RequestActionsBar> createState() => _RequestActionsBarState();
}

class _RequestActionsBarState extends ConsumerState<RequestActionsBar> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action, String done) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await action();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(done)));
    } on Object catch (e) {
      if (mounted) showRequestFailure(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirm(
    String title,
    String body,
    String yes, {
    required String no,
    bool destructive = false,
  }) async {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Text(body)),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(no),
          ),
          FilledButton(
            style: destructive
                ? FilledButton.styleFrom(
                    backgroundColor: colors.error,
                    foregroundColor: colors.onError,
                  )
                : null,
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(yes),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  Future<void> _accept() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ItemRequest r = widget.request;
    final String amount = Formatters.qar(context, r.currentFeeQar);
    final bool ok = await _confirm(
      l10n.requestAcceptTitle(amount),
      l10n.requestAcceptBody(Formatters.qar(context, r.totalEstimateQar)),
      l10n.requestAcceptYes,
      no: l10n.requestNotNow,
    );
    if (!ok || !mounted) return;
    await _run(
      () => ref.read(requestActionsProvider).accept(r),
      l10n.requestAcceptedMessage,
    );
  }

  Future<void> _counter() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ItemRequest r = widget.request;
    final ({int fee, String note})? offer =
        await showDialog<({int fee, String note})>(
          context: context,
          builder: (_) => _CounterDialog(
            offersLeft: RequestRules.maxOffers - r.offerCount,
            initialFee: r.currentFeeQar,
          ),
        );
    if (offer == null || !mounted) return;
    await _run(
      () => ref
          .read(requestActionsProvider)
          .counter(r, offer.fee, note: offer.note),
      l10n.requestCounterSentMessage,
    );
  }

  Future<void> _decline() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ({DeclineReason? reason})? answer =
        await showDialog<({DeclineReason? reason})>(
          context: context,
          builder: (_) => const _DeclineDialog(),
        );
    if (answer == null || !mounted) return;
    await _run(
      () => ref
          .read(requestActionsProvider)
          .decline(widget.request, reason: answer.reason),
      l10n.requestDeclinedMessage,
    );
  }

  Future<void> _cancel() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ItemRequest r = widget.request;
    final bool ok = await _confirm(
      l10n.requestCancelTitle,
      r.status == RequestStatus.quoteAccepted
          ? l10n.requestCancelAgreedBody
          : l10n.requestCancelBody,
      l10n.requestCancelAction,
      no: l10n.requestKeep,
      destructive: true,
    );
    if (!ok || !mounted) return;
    await _run(
      () => ref.read(requestActionsProvider).cancel(r),
      l10n.requestCancelledMessage,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final RequestOptions o = widget.options;
    final ColorScheme colors = Theme.of(context).colorScheme;
    if (_busy) {
      return const SizedBox(
        height: 48,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (o.canAccept)
          FilledButton.icon(
            icon: const Icon(Icons.handshake_outlined),
            label: Text(
              l10n.requestAccept(
                Formatters.qar(context, widget.request.currentFeeQar),
              ),
            ),
            onPressed: _accept,
          ),
        if (o.canCounter || o.canDecline || o.canCancel)
          Padding(
            padding: EdgeInsetsDirectional.only(top: o.canAccept ? 8 : 0),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: <Widget>[
                if (o.canCounter)
                  OutlinedButton(
                    onPressed: _counter,
                    child: Text(l10n.requestCounter),
                  ),
                if (o.canDecline)
                  TextButton(
                    style: TextButton.styleFrom(foregroundColor: colors.error),
                    onPressed: _decline,
                    child: Text(l10n.requestDecline),
                  ),
                if (o.canCancel)
                  TextButton(
                    style: TextButton.styleFrom(foregroundColor: colors.error),
                    onPressed: _cancel,
                    child: Text(l10n.requestCancelAction),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _CounterDialog extends StatefulWidget {
  const _CounterDialog({required this.offersLeft, required this.initialFee});

  final int offersLeft;
  final int initialFee;

  @override
  State<_CounterDialog> createState() => _CounterDialogState();
}

class _CounterDialogState extends State<_CounterDialog> {
  late final TextEditingController _fee = TextEditingController(
    text: '${widget.initialFee}',
  );
  final TextEditingController _note = TextEditingController();
  bool _showError = false;

  @override
  void dispose() {
    _fee.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final RequestFieldError? error = _showError
        ? RequestValidator.validateOffer(_fee.text, _note.text)
        : null;
    final bool noteError =
        error == RequestFieldError.contactInfo ||
        error == RequestFieldError.tooLong;
    return AlertDialog(
      title: Text(l10n.requestCounter),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            TextField(
              controller: _fee,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: <TextInputFormatter>[
                FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩۰-۹]')),
                LengthLimitingTextInputFormatter(4),
              ],
              decoration: InputDecoration(
                labelText: l10n.requestCounterFee,
                errorText: noteError
                    ? null
                    : requestFieldMessage(l10n, RequestField.fee, error),
                errorMaxLines: 2,
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _note,
              maxLength: RequestLimits.offerNoteMax,
              decoration: InputDecoration(
                labelText: l10n.requestCounterNote,
                errorText: noteError
                    ? requestFieldMessage(l10n, RequestField.note, error)
                    : null,
                errorMaxLines: 3,
              ),
              onChanged: (_) => setState(() {}),
            ),
            Text(
              l10n.requestOffersLeft(widget.offersLeft),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () {
            if (RequestValidator.validateOffer(_fee.text, _note.text) != null) {
              setState(() => _showError = true);
              return;
            }
            Navigator.of(
              context,
            ).pop((fee: parseWholeNumber(_fee.text)!, note: _note.text.trim()));
          },
          child: Text(l10n.requestCounterSend),
        ),
      ],
    );
  }
}

class _DeclineDialog extends StatefulWidget {
  const _DeclineDialog();

  @override
  State<_DeclineDialog> createState() => _DeclineDialogState();
}

class _DeclineDialogState extends State<_DeclineDialog> {
  DeclineReason? _reason;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    return AlertDialog(
      title: Text(l10n.requestDeclineTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(l10n.requestDeclineReason),
            const SizedBox(height: 8),
            RadioGroup<DeclineReason>(
              groupValue: _reason,
              onChanged: (DeclineReason? v) => setState(() => _reason = v),
              child: Column(
                children: <Widget>[
                  for (final DeclineReason r in DeclineReason.values)
                    RadioListTile<DeclineReason>(
                      contentPadding: EdgeInsets.zero,
                      value: r,
                      title: Text(r.label(l10n)),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.requestKeep),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: colors.error,
            foregroundColor: colors.onError,
          ),
          onPressed: () => Navigator.of(context).pop((reason: _reason)),
          child: Text(l10n.requestDecline),
        ),
      ],
    );
  }
}
