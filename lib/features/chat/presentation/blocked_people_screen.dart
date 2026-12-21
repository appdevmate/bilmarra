import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/chat_providers.dart';
import '../domain/chat.dart';
import '../domain/chat_failure.dart';
import 'chat_labels.dart';

/// Settings > Blocked people (D3). Unblocking reopens nothing: closed
/// requests and chats stay closed.
class BlockedPeopleScreen extends ConsumerWidget {
  const BlockedPeopleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<List<BlockedPerson>> blocked = ref.watch(
      blockedPeopleProvider,
    );
    return Scaffold(
      appBar: AppBar(title: Text(l10n.blockedTitle)),
      body: switch (blocked) {
        AsyncData(value: final List<BlockedPerson> list) when list.isEmpty =>
          EmptyView(
            icon: Icons.block,
            title: l10n.blockedEmptyTitle,
            message: l10n.blockedEmptyBody,
          ),
        AsyncData(value: final List<BlockedPerson> list) => ListView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: <Widget>[
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 8),
              child: Text(
                l10n.blockedHint,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            for (final BlockedPerson p in list) _BlockedTile(person: p),
          ],
        ),
        AsyncError() => ErrorView(
          onRetry: () => ref.invalidate(blockedPeopleProvider),
        ),
        _ => const LoadingView(),
      },
    );
  }
}

class _BlockedTile extends ConsumerStatefulWidget {
  const _BlockedTile({required this.person});

  final BlockedPerson person;

  @override
  ConsumerState<_BlockedTile> createState() => _BlockedTileState();
}

class _BlockedTileState extends ConsumerState<_BlockedTile> {
  bool _busy = false;

  Future<void> _unblock() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final String name = widget.person.displayName.isEmpty
        ? l10n.requestDeletedUser
        : widget.person.displayName;
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext d) => AlertDialog(
        title: Text(l10n.blockedUnblockTitle(name)),
        content: Text(l10n.blockedUnblockBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(d).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(d).pop(true),
            child: Text(l10n.blockedUnblock),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(chatActionsProvider).unblock(widget.person.blockId);
      messenger.showSnackBar(SnackBar(content: Text(l10n.blockedUnblocked)));
    } on ChatFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message(l10n))));
    } on Object {
      messenger.showSnackBar(SnackBar(content: Text(l10n.errorGeneric)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String name = widget.person.displayName.isEmpty
        ? l10n.requestDeletedUser
        : widget.person.displayName;
    return ListTile(
      leading: const Icon(Icons.person_off_outlined),
      title: Text(name),
      trailing: _busy
          ? const SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : TextButton(onPressed: _unblock, child: Text(l10n.blockedUnblock)),
    );
  }
}
