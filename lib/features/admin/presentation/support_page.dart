import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/user_text.dart';
import '../application/admin_providers.dart';
import '../domain/admin_command.dart';
import '../domain/admin_data.dart';
import '../domain/admin_query.dart';
import '../l10n/generated/admin_localizations.dart';
import 'admin_routes.dart';
import 'admin_widgets.dart';
import 'command_dialog.dart';
import 'user_page.dart';

class SupportPage extends StatelessWidget {
  const SupportPage(this.id, {super.key});

  final String id;

  @override
  Widget build(BuildContext context) {
    final AdminLocalizations l = context.l;
    return AdminDetail(
      kind: AdminPageKind.support,
      id: id,
      title: l.supportTitle,
      builder: (BuildContext context, AdminData d) {
        final String name =
            d.child('person')?.text('displayName') ?? l.deletedPerson;
        final String? order = d.text('orderId');
        final bool closed = d.text('status') == 'closed';
        return <Widget>[
          AdminSection(
            title: l.topicName(d.text('topic') ?? ''),
            children: <Widget>[
              AdminStatus(d.text('status') ?? ''),
              PersonTile(label: l.userTitle, person: d.child('person')),
              // Someone who cannot make a profile can ask too (Phase 10):
              // the admin needs to see which phone or email it is about.
              if (d.child('person')?.flag('deleted') ?? false) ...<Widget>[
                Text(l.supportNoProfile),
                const SizedBox(height: 8),
                ContactDetails(d.child('person')?.text('uid') ?? ''),
              ],
              if (order != null)
                ActionButton(
                  icon: Icons.open_in_new,
                  label: l.openRequest,
                  onPressed: () => context.go(
                    AdminRoutes.page(AdminPageKind.request, order),
                  ),
                ),
            ],
          ),
          Card(
            child: Column(
              children: <Widget>[
                for (final AdminData m in d.list('messages'))
                  ListTile(
                    leading: Icon(
                      m.text('byRole') == 'admin'
                          ? Icons.support_agent
                          : Icons.person_outline,
                    ),
                    title: Text(
                      '${m.text('byRole') == 'admin' ? l.team : UserText.isolate(name)} · '
                      '${context.when(m.time('at'))}',
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                    subtitle: SelectionArea(
                      child: UserText(
                        m.text('text') ?? '',
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (!closed) ...<Widget>[
            AdminSection(
              title: l.answer,
              help: l.answerHelp,
              children: <Widget>[_AnswerForm(id)],
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: ActionButton(
                icon: Icons.lock_outline,
                label: l.closeQuestion,
                onPressed: () => askAndRun(
                  context,
                  title: l.closeQuestion,
                  help: l.closeQuestionHelp,
                  hasNote: false,
                  command: (_, _) => AdminCommand.closeSupport(id),
                ),
              ),
            ),
          ],
        ];
      },
    );
  }
}

class _AnswerForm extends ConsumerStatefulWidget {
  const _AnswerForm(this.id);

  final String id;

  @override
  ConsumerState<_AnswerForm> createState() => _AnswerFormState();
}

class _AnswerFormState extends ConsumerState<_AnswerForm> {
  final TextEditingController _text = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final AdminLocalizations l = context.l;
    if (_busy) return;
    if (_text.text.trim().isEmpty) {
      setState(() => _error = l.fieldRequired);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final ProviderContainer container = ProviderScope.containerOf(
      context,
      listen: false,
    );
    try {
      await ref
          .read(adminRepositoryProvider)
          .run(AdminCommand.answerSupport(widget.id, _text.text));
      if (mounted) _text.clear();
      reloadAll(container);
    } on Object catch (e) {
      if (mounted) setState(() => _error = failureText(l, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AdminLocalizations l = context.l;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        TextField(
          controller: _text,
          enabled: !_busy,
          minLines: 3,
          maxLines: 8,
          maxLength: AdminRules.answerMax,
          decoration: InputDecoration(labelText: l.answer),
        ),
        InlineError(_error),
        const SizedBox(height: 8),
        ActionButton(
          icon: Icons.send_outlined,
          label: l.send,
          busy: _busy,
          onPressed: _send,
        ),
      ],
    );
  }
}
