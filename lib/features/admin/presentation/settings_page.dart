import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/state_views.dart';
import '../application/admin_providers.dart';
import '../domain/admin_command.dart';
import '../domain/admin_data.dart';
import '../domain/admin_query.dart';
import '../l10n/generated/admin_localizations.dart';
import 'admin_widgets.dart';
import 'command_dialog.dart';

class AdminSettingsPage extends StatelessWidget {
  const AdminSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AdminLocalizations l = context.l;
    return AdminDetail(
      kind: AdminPageKind.settings,
      id: 'public',
      title: l.navSettings,
      builder: (BuildContext context, AdminData d) => <Widget>[
        AdminSection(
          title: l.inviteSwitch,
          children: <Widget>[_InviteSwitch(enabled: d.flag('referralEnabled'))],
        ),
        AdminSection(
          title: l.wordsTitle,
          help: l.wordsHelp,
          children: <Widget>[
            _WordsForm(refuse: d.strings('refuse'), check: d.strings('check')),
          ],
        ),
        AdminSection(
          title: l.rejoinTitle,
          help: l.rejoinHelp,
          children: const <Widget>[_RejoinForm()],
        ),
        // No callable can switch these on.
        AdminSection(
          title: l.offTitle,
          children: <Widget>[
            InfoRow(l.offInternational, l.offValue),
            InfoRow(l.offRestricted, l.offValue),
          ],
        ),
        AdminSection(
          title: l.policiesTitle,
          children: <Widget>[
            for (final MapEntry<String, Object?> e
                in d.child('policyVersions')?.json.entries ??
                    const <MapEntry<String, Object?>>[])
              InfoRow(l.policyName(e.key), '${e.value}'),
          ],
        ),
      ],
    );
  }
}

class _InviteSwitch extends ConsumerStatefulWidget {
  const _InviteSwitch({required this.enabled});

  final bool enabled;

  @override
  ConsumerState<_InviteSwitch> createState() => _InviteSwitchState();
}

class _InviteSwitchState extends ConsumerState<_InviteSwitch> {
  bool _busy = false;
  Object? _error;

  Future<void> _set(bool on) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final ProviderContainer container = ProviderScope.containerOf(
      context,
      listen: false,
    );
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final String saved = context.l.saved;
    try {
      await ref
          .read(adminRepositoryProvider)
          .run(AdminCommand.setInvites(enabled: on));
      reloadAll(container);
      await container.read(
        adminPageProvider((kind: AdminPageKind.settings, id: 'public')).future,
      );
      messenger.showSnackBar(SnackBar(content: Text(saved)));
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AdminLocalizations l = context.l;
    return Column(
      children: <Widget>[
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l.inviteSwitch),
          subtitle: Text(l.inviteSwitchHelp),
          secondary: _busy ? const SmallLoader() : null,
          value: widget.enabled,
          onChanged: _busy ? null : _set,
        ),
        InlineError(_error == null ? null : failureText(l, _error!)),
      ],
    );
  }
}

class _WordsForm extends ConsumerStatefulWidget {
  const _WordsForm({required this.refuse, required this.check});

  final List<String> refuse;
  final List<String> check;

  @override
  ConsumerState<_WordsForm> createState() => _WordsFormState();
}

class _WordsFormState extends ConsumerState<_WordsForm> {
  late final TextEditingController _refuse = TextEditingController(
    text: widget.refuse.join('\n'),
  );
  late final TextEditingController _check = TextEditingController(
    text: widget.check.join('\n'),
  );
  bool _busy = false;
  String? _error;
  String? _refuseError;
  String? _checkError;

  @override
  void dispose() {
    _refuse.dispose();
    _check.dispose();
    super.dispose();
  }

  /// Says which line is wrong.
  static String? _problem(AdminLocalizations l, String text) {
    final int? line = AdminRules.badWordLine(text);
    if (line != null) return l.wordsBadLine(line);
    return AdminRules.parseWords(text) == null ? l.wordsTooMany : null;
  }

  Future<void> _save() async {
    final AdminLocalizations l = context.l;
    final List<String>? refuse = AdminRules.parseWords(_refuse.text);
    final List<String>? check = AdminRules.parseWords(_check.text);
    setState(() {
      _error = null;
      _refuseError = _problem(l, _refuse.text);
      _checkError = _problem(l, _check.text);
    });
    if (refuse == null || check == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(adminRepositoryProvider)
          .run(AdminCommand.updateWords(refuse: refuse, check: check));
      messenger.showSnackBar(SnackBar(content: Text(l.saved)));
    } on Object catch (e) {
      if (mounted) setState(() => _error = failureText(l, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AdminLocalizations l = context.l;
    Widget field(TextEditingController c, String label, String? error) =>
        Padding(
          padding: const EdgeInsetsDirectional.only(bottom: 16),
          child: TextField(
            controller: c,
            enabled: !_busy,
            minLines: 6,
            maxLines: 14,
            decoration: InputDecoration(
              labelText: label,
              alignLabelWithHint: true,
              errorText: error,
            ),
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const SizedBox(height: 8),
        field(_refuse, l.wordsRefuse, _refuseError),
        field(_check, l.wordsCheck, _checkError),
        InlineError(_error),
        ActionButton(
          icon: Icons.save_outlined,
          label: l.save,
          busy: _busy,
          onPressed: _save,
        ),
      ],
    );
  }
}

/// Takes the block off a phone number or email (Phase 10, decision D3).
class _RejoinForm extends StatefulWidget {
  const _RejoinForm();

  @override
  State<_RejoinForm> createState() => _RejoinFormState();
}

class _RejoinFormState extends State<_RejoinForm> {
  final TextEditingController _contact = TextEditingController();
  String? _error;
  bool _all = false;

  @override
  void dispose() {
    _contact.dispose();
    super.dispose();
  }

  Future<void> _remove() async {
    final AdminLocalizations l = context.l;
    final String contact = _contact.text;
    final bool ok = AdminRules.isContact(contact);
    setState(() => _error = ok ? null : l.rejoinInvalid);
    if (!ok) return;
    await askAndRun(
      context,
      title: l.rejoinRemove,
      help: _all ? l.rejoinRemoveAllHelp : l.rejoinRemoveHelp,
      noteRequired: true,
      command: (_, String? note) =>
          AdminCommand.removeRejoinBlock(contact, all: _all, note: note),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AdminLocalizations l = context.l;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const SizedBox(height: 8),
        TextField(
          controller: _contact,
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(
            labelText: l.rejoinContact,
            errorText: _error,
          ),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l.rejoinAll),
          subtitle: Text(l.rejoinAllHelp),
          value: _all,
          onChanged: (bool v) => setState(() => _all = v),
        ),
        const SizedBox(height: 12),
        ActionButton(
          icon: Icons.lock_open_outlined,
          label: l.rejoinRemove,
          onPressed: _remove,
        ),
      ],
    );
  }
}
