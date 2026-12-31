import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/user_text.dart';
import '../../profile/application/profile_providers.dart';
import '../application/chat_providers.dart';
import '../domain/chat.dart';
import '../../../shared/widgets/screen_image.dart';

/// Short safety reminder at the top of every chat (information only).
class ChatSafetyBar extends StatelessWidget {
  const ChatSafetyBar({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.secondaryContainer,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 12, 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(
              Icons.health_and_safety_outlined,
              size: 20,
              color: colors.onSecondaryContainer,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: colors.onSecondaryContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Today", "Yesterday" or a date between messages.
class ChatDayHeader extends StatelessWidget {
  const ChatDayHeader({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Center(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              child: Text(
                label,
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Load older messages" at the top of the list.
class ChatLoadOlder extends StatelessWidget {
  const ChatLoadOlder({
    required this.visible,
    required this.loading,
    required this.failed,
    required this.onPressed,
    super.key,
  });

  final bool visible;
  final bool loading;
  final bool failed;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    if (!visible) return const SizedBox(height: 8);
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Center(
        child: loading
            ? const SizedBox.square(
                dimension: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : TextButton.icon(
                onPressed: onPressed,
                icon: Icon(failed ? Icons.refresh : Icons.history),
                label: Text(
                  failed ? l10n.chatLoadOlderFailed : l10n.chatLoadOlder,
                ),
              ),
      ),
    );
  }
}

/// One message. The user's own messages sit at the end side, the other
/// person's at the start side (never left/right: RTL-safe).
class ChatBubble extends ConsumerWidget {
  const ChatBubble({
    required this.message,
    required this.mine,
    required this.seen,
    required this.requestId,
    required this.showsNumber,
    required this.senderName,
    required this.onRetry,
    required this.onDiscard,
    super.key,
  });

  final ChatMessage message;
  final bool mine;
  final bool seen;
  final String requestId;

  /// This is the sender's newest "phone" message: it shows the number
  /// while it is still shared.
  final bool showsNumber;
  final String senderName;
  final VoidCallback onRetry;
  final VoidCallback onDiscard;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final ChatMessage m = message;
    final Color bg = mine
        ? colors.primaryContainer
        : colors.surfaceContainerHighest;
    final Color fg = mine ? colors.onPrimaryContainer : colors.onSurface;
    final String time = m.createdAt == null
        ? ''
        : Formatters.time(context, m.createdAt!.toLocal());

    final Widget content = switch (m) {
      ChatMessage(deleted: true) => Text(
        l10n.chatMessageDeleted,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: fg,
          fontStyle: FontStyle.italic,
        ),
      ),
      ChatMessage(kind: MessageKind.phone) => _PhoneCard(
        requestId: requestId,
        senderId: m.senderId,
        mine: mine,
        current: showsNumber,
        color: fg,
      ),
      ChatMessage(isPhoto: true) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (m.kind == MessageKind.receipt)
            Padding(
              padding: const EdgeInsetsDirectional.only(bottom: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(Icons.receipt_long_outlined, size: 16, color: fg),
                  const SizedBox(width: 4),
                  Text(
                    l10n.chatReceiptTag,
                    style: theme.textTheme.labelMedium?.copyWith(color: fg),
                  ),
                ],
              ),
            ),
          _ChatPhoto(
            path: m.photoPath,
            local: m.localPhoto,
            label: m.kind == MessageKind.receipt
                ? l10n.chatReceiptTag
                : l10n.chatPhotoLabel,
          ),
          if (m.text != null) ...<Widget>[
            const SizedBox(height: 6),
            UserText(
              m.text!,
              style: theme.textTheme.bodyLarge?.copyWith(color: fg),
            ),
          ],
        ],
      ),
      ChatMessage(kind: MessageKind.unknown) => Text(
        l10n.chatMessageUnsupported,
        style: theme.textTheme.bodyMedium?.copyWith(color: fg),
      ),
      _ => UserText(
        m.text ?? '',
        style: theme.textTheme.bodyLarge?.copyWith(color: fg),
      ),
    };

    final List<String> status = <String>[
      if (time.isNotEmpty) time,
      if (mine && m.sendState == SendState.sending) l10n.chatSending,
      if (mine && seen) l10n.chatSeen,
    ];

    return Semantics(
      container: true,
      label: l10n.chatMessageSemantics(senderName, time),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Align(
          alignment: mine
              ? AlignmentDirectional.centerEnd
              : AlignmentDirectional.centerStart,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * 0.8,
            ),
            child: Column(
              crossAxisAlignment: mine
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: <Widget>[
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadiusDirectional.only(
                      topStart: const Radius.circular(16),
                      topEnd: const Radius.circular(16),
                      bottomStart: Radius.circular(mine ? 16 : 4),
                      bottomEnd: Radius.circular(mine ? 4 : 16),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: content,
                  ),
                ),
                if (m.sendState == SendState.failed)
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Icon(Icons.error_outline, size: 16, color: colors.error),
                      const SizedBox(width: 4),
                      // Said in words too, not only by colour.
                      Text(
                        l10n.chatNotSent,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.error,
                        ),
                      ),
                      TextButton(
                        onPressed: onRetry,
                        child: Text(l10n.chatRetry),
                      ),
                      TextButton(
                        onPressed: onDiscard,
                        child: Text(l10n.chatDiscard),
                      ),
                    ],
                  )
                else if (status.isNotEmpty)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(top: 2),
                    child: Text(
                      status.join(' · '),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ChatPhoto extends ConsumerWidget {
  const _ChatPhoto({
    required this.path,
    required this.local,
    required this.label,
  });

  final String? path;
  final List<int>? local;
  final String label;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final List<int>? bytes = local;
    final String? url = path == null
        ? null
        : ref.watch(photoUrlProvider(path!)).value;
    final Widget placeholder = ColoredBox(
      color: colors.surfaceContainerHigh,
      child: const Center(child: Icon(Icons.image_outlined, size: 40)),
    );
    final Widget image = bytes != null
        ? Image.memory(
            Uint8List.fromList(bytes),
            fit: BoxFit.cover,
            semanticLabel: label,
          )
        : url != null
        ? Image(
            image: screenImage(context, url, width: 220),
            fit: BoxFit.cover,
            semanticLabel: label,
            errorBuilder: (_, _, _) => const Icon(Icons.broken_image),
          )
        : placeholder;
    return Semantics(
      button: url != null,
      label: label,
      child: InkWell(
        onTap: url == null
            ? null
            : () => showDialog<void>(
                context: context,
                builder: (BuildContext d) => Dialog.fullscreen(
                  child: Stack(
                    children: <Widget>[
                      Center(
                        child: InteractiveViewer(
                          child: Image.network(url, semanticLabel: label),
                        ),
                      ),
                      PositionedDirectional(
                        top: 8,
                        end: 8,
                        child: SafeArea(
                          child: IconButton.filledTonal(
                            tooltip: MaterialLocalizations.of(d)
                                .closeButtonTooltip,
                            onPressed: () => Navigator.of(d).pop(),
                            icon: const Icon(Icons.close),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(width: 220, height: 180, child: image),
        ),
      ),
    );
  }
}

/// A "phone" message. The number shows only on the sender's newest phone
/// message and only while they still share it (owner rule).
class _PhoneCard extends ConsumerWidget {
  const _PhoneCard({
    required this.requestId,
    required this.senderId,
    required this.mine,
    required this.current,
    required this.color,
  });

  final String requestId;
  final String senderId;
  final bool mine;
  final bool current;
  final Color color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final TextTheme text = Theme.of(context).textTheme;
    final String? phone = current
        ? ref
              .watch(sharedPhoneProvider((requestId: requestId, uid: senderId)))
              .value
        : null;
    final String title = mine
        ? l10n.chatYouSharedNumber
        : l10n.chatTheySharedNumber;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.phone_outlined, size: 18, color: color),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                title,
                style: text.labelLarge?.copyWith(color: color),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        if (phone == null)
          Text(
            l10n.chatNumberNotShared,
            style: text.bodyMedium?.copyWith(
              color: color,
              fontStyle: FontStyle.italic,
            ),
          )
        else ...<Widget>[
          // Phone numbers read left to right in Arabic too.
          Directionality(
            textDirection: TextDirection.ltr,
            child: SelectableText(
              phone,
              style: text.titleMedium?.copyWith(color: color),
            ),
          ),
          Wrap(
            spacing: 4,
            children: <Widget>[
              if (!mine)
                TextButton.icon(
                  icon: const Icon(Icons.call_outlined),
                  label: Text(l10n.chatCall),
                  onPressed: () async {
                    final ScaffoldMessengerState messenger =
                        ScaffoldMessenger.of(context);
                    // Only the tel: scheme; the app never opens web links.
                    final bool ok = await launchUrl(
                      Uri(scheme: 'tel', path: phone),
                    );
                    if (!ok) {
                      messenger.showSnackBar(
                        SnackBar(content: Text(l10n.chatCallFailed)),
                      );
                    }
                  },
                ),
              TextButton.icon(
                icon: const Icon(Icons.copy),
                label: Text(l10n.chatCopy),
                onPressed: () => copyWithSnack(context, phone),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// The text field, photo button and send button.
class ChatInputBar extends StatefulWidget {
  const ChatInputBar({
    required this.controller,
    required this.focusNode,
    required this.photoBusy,
    required this.canSendReceipt,
    required this.onSend,
    required this.onPhoto,
    required this.onReceipt,
    super.key,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool photoBusy;
  final bool canSendReceipt;
  final VoidCallback onSend;
  final VoidCallback onPhoto;
  final VoidCallback onReceipt;

  @override
  State<ChatInputBar> createState() => _ChatInputBarState();
}

class _ChatInputBarState extends State<ChatInputBar> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_changed);
  }

  @override
  void didUpdateWidget(ChatInputBar old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_changed);
      widget.controller.addListener(_changed);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    super.dispose();
  }

  void _changed() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool hasText = widget.controller.text.trim().isNotEmpty;
    return Material(
      elevation: 2,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(4, 6, 8, 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              if (widget.photoBusy)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox.square(
                    dimension: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              else if (widget.canSendReceipt)
                PopupMenuButton<bool>(
                  tooltip: l10n.chatAddPhoto,
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  onSelected: (bool receipt) =>
                      receipt ? widget.onReceipt() : widget.onPhoto(),
                  itemBuilder: (_) => <PopupMenuEntry<bool>>[
                    PopupMenuItem<bool>(
                      value: false,
                      child: Text(l10n.chatSendPhoto),
                    ),
                    PopupMenuItem<bool>(
                      value: true,
                      child: Text(l10n.chatSendReceipt),
                    ),
                  ],
                )
              else
                IconButton(
                  tooltip: l10n.chatAddPhoto,
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  onPressed: widget.onPhoto,
                ),
              Expanded(
                child: TextField(
                  controller: widget.controller,
                  focusNode: widget.focusNode,
                  minLines: 1,
                  maxLines: 5,
                  maxLength: ChatLimits.textMax,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.newline,
                  decoration: InputDecoration(
                    hintText: l10n.chatInputHint,
                    counterText: '',
                    border: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(24)),
                    ),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              IconButton.filled(
                tooltip: l10n.chatSend,
                onPressed: hasText ? widget.onSend : null,
                // Flips with the reading direction (RTL-safe).
                icon: const Icon(Icons.send),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shown instead of the input bar on a read-only chat.
class ChatClosedBar extends StatelessWidget {
  const ChatClosedBar({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: <Widget>[
              const Icon(Icons.lock_outline, size: 20),
              const SizedBox(width: 8),
              Expanded(child: Text(text)),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Chat (3)" on the request page.
class ChatButton extends ConsumerWidget {
  const ChatButton({
    required this.onPressed,
    required this.requestId,
    super.key,
  });

  final String requestId;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final int unread = ref.watch(chatUnreadProvider).value?.of(requestId) ?? 0;
    return FilledButton.tonalIcon(
      onPressed: onPressed,
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text(unreadBadgeText(unread)),
        child: const Icon(Icons.chat_bubble_outline),
      ),
      label: Text(unread > 0 ? l10n.chatOpenUnread(unread) : l10n.chatOpen),
    );
  }
}

/// Copies [text] and says so (used by the phone card).
Future<void> copyWithSnack(BuildContext context, String text) async {
  final AppLocalizations l10n = AppLocalizations.of(context);
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
  await Clipboard.setData(ClipboardData(text: text));
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(l10n.chatNumberCopied)));
}
