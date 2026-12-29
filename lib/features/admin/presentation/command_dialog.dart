import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/state_views.dart';
import '../application/admin_providers.dart';
import '../domain/admin_command.dart';
import '../l10n/generated/admin_localizations.dart';
import 'admin_widgets.dart';

typedef CommandBuilder = AdminCommand Function(String? reason, String? note);

/// Asks for the reason and the note, runs the command with a loader, and
/// loads the open pages again. An error stays in the dialog.
Future<void> askAndRun(
  BuildContext context, {
  required String title,
  required String help,
  required CommandBuilder command,
  List<String> reasons = const <String>[],
  bool noteRequired = false,
  bool hasNote = true,
  bool danger = false,
}) async {
  final ProviderContainer container = ProviderScope.containerOf(
    context,
    listen: false,
  );
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
  final String done = context.l.done;
  final bool? ok = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => CommandDialog(
      title: title,
      help: help,
      command: command,
      reasons: reasons,
      noteRequired: noteRequired,
      hasNote: hasNote,
      danger: danger,
    ),
  );
  if (ok != true) return;
  reloadAll(container);
  messenger.showSnackBar(SnackBar(content: Text(done)));
}

void reloadAll(ProviderContainer container) => container
  ..invalidate(adminPageProvider)
  ..invalidate(adminListProvider)
  ..invalidate(adminOverviewProvider);

class CommandDialog extends ConsumerStatefulWidget {
  const CommandDialog({
    required this.title,
    required this.help,
    required this.command,
    required this.reasons,
    required this.noteRequired,
    required this.hasNote,
    required this.danger,
    super.key,
  });

  final String title;
  final String help;
  final CommandBuilder command;
  final List<String> reasons;
  final bool noteRequired;
  final bool hasNote;
  final bool danger;

  @override
  ConsumerState<CommandDialog> createState() => _CommandDialogState();
}

class _CommandDialogState extends ConsumerState<CommandDialog> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _note = TextEditingController();
  String? _reason;
  bool _busy = false;
  Object? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final String note = _note.text.trim();
    try {
      await ref
          .read(adminRepositoryProvider)
          .run(widget.command(_reason, note.isEmpty ? null : note));
      if (mounted) Navigator.of(context).pop(true);
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AdminLocalizations l = context.l;
    final ColorScheme colors = Theme.of(context).colorScheme;
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        title: Text(widget.title),
        scrollable: true,
        content: SizedBox(
          width: 460,
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(widget.help),
                if (widget.reasons.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _reason,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: l.reason),
                    items: <DropdownMenuItem<String>>[
                      for (final String r in widget.reasons)
                        DropdownMenuItem<String>(
                          value: r,
                          child: Text(l.reasonName(r)),
                        ),
                    ],
                    onChanged: _busy
                        ? null
                        : (String? r) => setState(() => _reason = r),
                    validator: (String? r) => r == null ? l.chooseReason : null,
                  ),
                ],
                if (widget.hasNote) ...<Widget>[
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _note,
                    enabled: !_busy,
                    minLines: 2,
                    maxLines: 5,
                    maxLength: AdminRules.noteMax,
                    decoration: InputDecoration(
                      labelText: widget.noteRequired
                          ? l.noteRequired
                          : l.noteOptional,
                      helperText: l.noteWarning,
                      helperMaxLines: 4,
                    ),
                    validator: (String? v) =>
                        widget.noteRequired &&
                            (v ?? '').trim().length < AdminRules.noteMin
                        ? l.noteInvalid
                        : null,
                  ),
                ],
                InlineError(_error == null ? null : failureText(l, _error!)),
              ],
            ),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: _busy ? null : () => Navigator.of(context).pop(false),
            child: Text(l.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(96, 48),
              backgroundColor: widget.danger ? colors.error : null,
              foregroundColor: widget.danger ? colors.onError : null,
            ),
            onPressed: _busy ? null : _run,
            child: _busy
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(widget.title),
          ),
        ],
      ),
    );
  }
}
