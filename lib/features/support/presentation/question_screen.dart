import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/user_text.dart';
import '../application/support_providers.dart';
import '../domain/support_request.dart';
import 'support_labels.dart';

/// One question with the answers of the team, and a reply.
class QuestionScreen extends ConsumerWidget {
  const QuestionScreen({required this.id, super.key});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<SupportRequest?> request = ref.watch(
      supportRequestProvider(id),
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(switch (request.value) {
          final SupportRequest r => l10n.helpTopicName(r.topic.name),
          null => l10n.helpTitle,
        }),
      ),
      body: SafeArea(
        child: switch (request) {
          AsyncData(value: final SupportRequest r) => _Thread(request: r),
          AsyncData() => EmptyView(
            icon: Icons.help_outline,
            title: l10n.helpGone,
          ),
          AsyncError() => ErrorView(
            onRetry: () => ref.invalidate(supportRequestProvider(id)),
          ),
          _ => const LoadingView(),
        },
      ),
    );
  }
}

class _Thread extends ConsumerWidget {
  const _Thread({required this.request});

  final SupportRequest request;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final SupportRequest r = request;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: SupportStatusChip(status: r.status),
        ),
        const SizedBox(height: 12),
        ...switch (ref.watch(supportMessagesProvider(r.id))) {
          AsyncData(value: final List<SupportMessage> list) => <Widget>[
            for (final SupportMessage m in list) _Message(message: m),
          ],
          AsyncError() => <Widget>[
            ErrorView(
              onRetry: () => ref.invalidate(supportMessagesProvider(r.id)),
            ),
          ],
          _ => const <Widget>[LoadingView()],
        },
        const SizedBox(height: 12),
        if (r.status == SupportStatus.closed)
          Text(l10n.helpClosedNote)
        else if (r.isFull)
          Text(l10n.helpFull)
        else
          _Reply(id: r.id),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.message});

  final SupportMessage message;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final bool team = message.fromTeam;
    final Color on = team ? colors.onPrimaryContainer : colors.onSurface;
    return MergeSemantics(
      child: Container(
        margin: const EdgeInsetsDirectional.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: team
              ? colors.primaryContainer
              : colors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              team ? l10n.helpFromUs : l10n.helpFromYou,
              style: theme.textTheme.labelLarge?.copyWith(color: on),
            ),
            const SizedBox(height: 4),
            UserText(message.text, style: TextStyle(color: on)),
            const SizedBox(height: 4),
            Text(
              Formatters.dayTime(context, message.createdAt),
              style: theme.textTheme.bodySmall?.copyWith(color: on),
            ),
          ],
        ),
      ),
    );
  }
}

class _Reply extends ConsumerStatefulWidget {
  const _Reply({required this.id});

  final String id;

  @override
  ConsumerState<_Reply> createState() => _ReplyState();
}

class _ReplyState extends ConsumerState<_Reply> {
  final TextEditingController _text = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    if (!SupportRules.validText(_text.text, reply: true)) {
      setState(() => _error = l10n.requestErrorRequired);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    String? error;
    try {
      await ref.read(supportRepositoryProvider).reply(widget.id, _text.text);
      _text.clear();
    } on Object catch (e) {
      error = e is SupportFailure ? e.message(l10n) : l10n.errorGeneric;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TextField(
          controller: _text,
          enabled: !_busy,
          minLines: 2,
          maxLines: 8,
          maxLength: SupportRules.textMax,
          decoration: InputDecoration(
            labelText: l10n.helpReply,
            alignLabelWithHint: true,
          ),
        ),
        InlineError(_error),
        const SizedBox(height: 8),
        BusyButton(
          label: l10n.helpSend,
          busy: _busy,
          icon: Icons.send_outlined,
          onPressed: _send,
        ),
      ],
    );
  }
}
