import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/clock_provider.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/routing/app_routes.dart';
import '../../../shared/widgets/state_views.dart';
import '../../authentication/application/auth_providers.dart';
import '../../profile/application/profile_providers.dart';
import '../../profile/data/photo_processor.dart';
import '../../requests/application/requests_providers.dart';
import '../../requests/domain/item_request.dart';
import '../../trips/presentation/details/report_trip_sheet.dart';
import '../application/chat_providers.dart';
import '../domain/chat.dart';
import '../domain/chat_failure.dart';
import 'chat_labels.dart';
import 'chat_widgets.dart';

/// Chat between the two people of a request (SPEC 14, screen 17). Only they
/// can open it (firestore.rules); anyone else sees "not available".
/// Messages are read live; every write goes through a callable.
class ChatScreen extends ConsumerWidget {
  const ChatScreen({required this.requestId, super.key});

  final String requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String? uid = ref.watch(currentUidProvider);
    final AsyncValue<ItemRequest?> request = ref.watch(
      requestProvider(requestId),
    );
    final AsyncValue<Conversation?> conversation = ref.watch(
      conversationProvider(requestId),
    );
    Widget scaffold(Widget body) => Scaffold(
      appBar: AppBar(title: Text(l10n.chatTitle)),
      body: body,
    );
    return switch ((request, conversation)) {
      (
        AsyncData(value: final ItemRequest r),
        AsyncData(value: final Conversation c),
      )
          when uid != null && r.roleOf(uid) != null =>
        _Chat(request: r, conversation: c, uid: uid),
      // Loaded, but missing, signed out or not one of the two people.
      (AsyncData(value: null), _) ||
      (_, AsyncData(value: null)) ||
      (AsyncData(), AsyncData()) => scaffold(
        EmptyView(
          icon: Icons.lock_outline,
          title: l10n.chatNotAvailable,
          message: l10n.requestNotAvailableHint,
          action: OutlinedButton(
            onPressed: () => context.go(AppRoutes.orders),
            child: Text(l10n.requestsTitle),
          ),
        ),
      ),
      (AsyncError(), _) || (_, AsyncError()) => scaffold(
        ErrorView(
          onRetry: () {
            ref.invalidate(requestProvider(requestId));
            ref.invalidate(conversationProvider(requestId));
          },
        ),
      ),
      _ => scaffold(const LoadingView()),
    };
  }
}

enum _MenuAction { share, stopSharing, block, report }

class _Chat extends ConsumerStatefulWidget {
  const _Chat({
    required this.request,
    required this.conversation,
    required this.uid,
  });

  final ItemRequest request;
  final Conversation conversation;
  final String uid;

  @override
  ConsumerState<_Chat> createState() => _ChatState();
}

class _ChatState extends ConsumerState<_Chat> {
  final TextEditingController _text = TextEditingController();
  final FocusNode _focus = FocusNode();
  bool _picking = false;

  /// A menu action (share, stop sharing, block) is running.
  bool _working = false;

  String get _id => widget.request.id;

  @override
  void initState() {
    super.initState();
    _markReadIfNeeded();
  }

  @override
  void didUpdateWidget(_Chat old) {
    super.didUpdateWidget(old);
    _markReadIfNeeded();
  }

  /// Only when something is unread (no call for every message). Both
  /// counters are checked, so a badge can never stay stuck.
  void _markReadIfNeeded() {
    final int badge = ref.read(chatUnreadProvider).value?.of(_id) ?? 0;
    if (widget.conversation.unreadFor(widget.uid) > 0 || badge > 0) {
      ref.read(chatActionsProvider).markReadSoon(_id);
    }
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  RequestRole get _role => widget.request.roleOf(widget.uid)!;

  /// Number sharing and receipts need an order that has not ended.
  bool get _agreed => widget.request.hasRunningOrder;

  String _otherName(AppLocalizations l10n) {
    final PersonSummary other = widget.request.otherPerson(_role);
    return other.deleted || other.displayName == null
        ? l10n.requestDeletedUser
        : other.displayName!;
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _sendText() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String text = _text.text.trim();
    if (text.isEmpty) return;
    _text.clear();
    final ChatFailure? failure = await ref
        .read(chatControllerProvider(_id).notifier)
        .sendText(text);
    if (!mounted || failure == null) return;
    if (failure.code == ChatFailureCode.contactInfo ||
        failure.code == ChatFailureCode.invalidInput) {
      // Give the text back so the user can change it.
      if (_text.text.isEmpty) _text.text = text;
    }
    _snack(failure.message(l10n));
  }

  Future<void> _pickPhoto({required bool receipt}) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ImageSource? source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (BuildContext sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (receipt)
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(24, 0, 24, 8),
                child: Text(l10n.chatReceiptHint),
              ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(l10n.photoFromGallery),
              onTap: () => Navigator.of(sheet).pop(ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(l10n.photoFromCamera),
              onTap: () => Navigator.of(sheet).pop(ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;
    setState(() => _picking = true);
    try {
      final XFile? file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 2048,
      );
      if (file == null || !mounted) return;
      // Re-encoding removes EXIF data, including the GPS location (the
      // server re-encodes again, ADR 0009).
      final Uint8List? jpeg = await PhotoProcessor.prepareItemPhoto(
        await file.readAsBytes(),
      );
      if (!mounted) return;
      if (jpeg == null) {
        _snack(l10n.photoInvalid);
        return;
      }
      final String caption = _text.text;
      if (caption.trim().length > ChatLimits.captionMax) {
        _snack(l10n.chatCaptionTooLong(ChatLimits.captionMax));
        return;
      }
      _text.clear();
      final ChatFailure? failure = await ref
          .read(chatControllerProvider(_id).notifier)
          .sendPhoto(jpeg, caption: caption, receipt: receipt);
      if (!mounted || failure == null) return;
      if (failure.code == ChatFailureCode.contactInfo ||
          failure.code == ChatFailureCode.invalidInput) {
        if (_text.text.isEmpty) _text.text = caption;
      }
      _snack(failure.message(l10n));
    } on Exception {
      if (mounted) _snack(l10n.photoPickFailed);
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _onMenu(_MenuAction action) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ChatActions actions = ref.read(chatActionsProvider);
    switch (action) {
      case _MenuAction.share:
        final String? phone = ref.read(authStateProvider).value?.phoneNumber;
        if (phone == null || phone.isEmpty) {
          _snack(
            const ChatFailure(ChatFailureCode.phoneRequired).message(l10n),
          );
          return;
        }
        final bool? ok = await showDialog<bool>(
          context: context,
          builder: (BuildContext d) => AlertDialog(
            title: Text(l10n.chatShareTitle),
            // The number reads left to right inside Arabic text.
            content: Text(
              l10n.chatShareBody('\u2066$phone\u2069', _otherName(l10n)),
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(d).pop(false),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.of(d).pop(true),
                child: Text(l10n.chatShareConfirm),
              ),
            ],
          ),
        );
        if (ok != true) return;
        await _run(() => actions.sharePhone(_id), l10n.chatShared);
      case _MenuAction.stopSharing:
        await _run(() => actions.stopSharingPhone(_id), l10n.chatStopped);
      case _MenuAction.block:
        final bool? ok = await showDialog<bool>(
          context: context,
          builder: (BuildContext d) => AlertDialog(
            title: Text(l10n.chatBlockTitle(_otherName(l10n))),
            content: Text(l10n.chatBlockBody),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(d).pop(false),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Theme.of(d).colorScheme.error,
                  foregroundColor: Theme.of(d).colorScheme.onError,
                ),
                onPressed: () => Navigator.of(d).pop(true),
                child: Text(l10n.chatBlockConfirm),
              ),
            ],
          ),
        );
        if (ok != true) return;
        await _run(() => actions.block(_id), l10n.chatBlocked);
      case _MenuAction.report:
        final bool? sent = await showReportSheet(
          context,
          title: l10n.chatReportTitle,
          body: l10n.chatReportBody,
          send: (reason, note) => actions.report(_id, reason, note),
          failureText: (Object e) => e is ChatFailure ? e.message(l10n) : null,
        );
        if (sent == true && mounted) _snack(l10n.reportSent);
    }
  }

  /// Runs a menu action with a progress bar under the title, so the
  /// screen never looks frozen, and the menu is off until it ends.
  Future<void> _run(Future<void> Function() action, String done) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    setState(() => _working = true);
    try {
      await action();
      if (mounted) _snack(done);
    } on ChatFailure catch (e) {
      if (mounted) _snack(e.message(l10n));
    } on Object {
      if (mounted) _snack(l10n.errorGeneric);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final Conversation c = widget.conversation;
    final ChatState chat = ref.watch(chatControllerProvider(_id));
    final DateTime now = ref.watch(clockProvider)();
    final bool open = c.isOpen;
    final bool sharing = c.sharesPhone(widget.uid);
    final List<ChatRow> rows = buildChatRows(
      chat.messages,
      uid: widget.uid,
      now: now,
      otherReadAt: c.otherReadAt(widget.uid),
    );
    // The newest "phone" message of each person shows the number.
    final Map<String, String> newestPhone = <String, String>{
      for (final ChatMessage m in chat.messages)
        if (m.kind == MessageKind.phone) m.senderId: m.id,
    };

    // The safety note sits at the top of the messages and scrolls away, so
    // it never takes the screen with large text.
    final Widget safety = ChatSafetyBar(
      text: open && _agreed && !sharing
          ? '${l10n.chatSafety}\n${l10n.chatShareTip}'
          : l10n.chatSafety,
    );

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              _otherName(l10n),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            // Two lines do not fit the toolbar with large text.
            if (widget.request.item.name != null &&
                MediaQuery.textScalerOf(context).scale(1) <= 1.5)
              Text(
                maxLines: 1,
                widget.request.item.name!,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
          ],
        ),
        bottom: _working
            ? PreferredSize(
                preferredSize: const Size.fromHeight(4),
                child: LinearProgressIndicator(semanticsLabel: l10n.loading),
              )
            : null,
        actions: <Widget>[
          PopupMenuButton<_MenuAction>(
            tooltip: l10n.chatMenu,
            enabled: !_working,
            onSelected: _onMenu,
            itemBuilder: (_) => <PopupMenuEntry<_MenuAction>>[
              if (open && _agreed && !sharing)
                PopupMenuItem<_MenuAction>(
                  value: _MenuAction.share,
                  child: ListTile(
                    leading: const Icon(Icons.phone_outlined),
                    title: Text(l10n.chatShareNumber),
                  ),
                ),
              if (sharing)
                PopupMenuItem<_MenuAction>(
                  value: _MenuAction.stopSharing,
                  child: ListTile(
                    leading: const Icon(Icons.phone_disabled_outlined),
                    title: Text(l10n.chatStopSharing),
                  ),
                ),
              PopupMenuItem<_MenuAction>(
                value: _MenuAction.report,
                child: ListTile(
                  leading: const Icon(Icons.flag_outlined),
                  title: Text(l10n.chatReport),
                ),
              ),
              PopupMenuItem<_MenuAction>(
                value: _MenuAction.block,
                child: ListTile(
                  leading: const Icon(Icons.block),
                  title: Text(l10n.chatBlock),
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          // The listener stopped after messages had loaded: say so.
          if (chat.live.hasError && chat.messages.isNotEmpty)
            MaterialBanner(
              content: Text(l10n.chatLiveError),
              leading: const Icon(Icons.cloud_off_outlined),
              actions: <Widget>[
                TextButton(
                  onPressed: () =>
                      ref.read(chatControllerProvider(_id).notifier).reload(),
                  child: Text(l10n.retry),
                ),
              ],
            ),
          Expanded(
            child: switch (chat.live) {
              AsyncError() when chat.messages.isEmpty => ErrorView(
                onRetry: () =>
                    ref.read(chatControllerProvider(_id).notifier).reload(),
              ),
              AsyncLoading() when chat.messages.isEmpty => const LoadingView(),
              // Scrolls so it still fits when large text and the bars
              // leave little room.
              _ when rows.isEmpty => LayoutBuilder(
                builder: (BuildContext context, BoxConstraints box) =>
                    SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: box.maxHeight),
                        child: Column(
                          children: <Widget>[
                            Padding(
                              padding: const EdgeInsetsDirectional.fromSTEB(
                                12,
                                8,
                                12,
                                0,
                              ),
                              child: safety,
                            ),
                            EmptyView(
                              icon: Icons.chat_bubble_outline,
                              title: c.messagesRemoved
                                  ? l10n.chatRemovedTitle
                                  : l10n.chatEmptyTitle,
                              message: c.messagesRemoved
                                  ? l10n.chatRemovedBody
                                  : l10n.chatEmptyBody,
                            ),
                          ],
                        ),
                      ),
                    ),
              ),
              _ => ListView.builder(
                reverse: true,
                padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 12, 8),
                itemCount: rows.length + 2,
                itemBuilder: (BuildContext context, int i) {
                  if (i == rows.length + 1) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: safety,
                    );
                  }
                  if (i == rows.length) {
                    return ChatLoadOlder(
                      visible: chat.canLoadOlder,
                      loading: chat.loadingOlder,
                      failed: chat.loadOlderFailed,
                      onPressed: () => ref
                          .read(chatControllerProvider(_id).notifier)
                          .loadOlder(),
                    );
                  }
                  final ChatRow row = rows[rows.length - 1 - i];
                  return switch (row) {
                    ChatDayRow(:final DateTime day) => ChatDayHeader(
                      label: chatDayLabel(context, day, now),
                    ),
                    ChatMessageRow(
                      :final ChatMessage message,
                      :final bool seen,
                    ) =>
                      ChatBubble(
                        message: message,
                        mine: message.senderId == widget.uid,
                        seen: seen,
                        requestId: _id,
                        showsNumber:
                            newestPhone[message.senderId] == message.id,
                        senderName: message.senderId == widget.uid
                            ? l10n.travelerYou
                            : _otherName(l10n),
                        onRetry: () async {
                          final ChatFailure? f = await ref
                              .read(chatControllerProvider(_id).notifier)
                              .retry(message.id);
                          if (mounted && f != null) _snack(f.message(l10n));
                        },
                        onDiscard: () => ref
                            .read(chatControllerProvider(_id).notifier)
                            .discard(message.id),
                      ),
                  };
                },
              ),
            },
          ),
          if (open)
            ChatInputBar(
              controller: _text,
              focusNode: _focus,
              photoBusy: _picking || chat.sendingPhoto,
              canSendReceipt: _agreed && _role == RequestRole.traveler,
              onSend: _sendText,
              onPhoto: () => _pickPhoto(receipt: false),
              onReceipt: () => _pickPhoto(receipt: true),
            )
          else
            ChatClosedBar(text: l10n.chatReadOnly),
        ],
      ),
    );
  }
}
