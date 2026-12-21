import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/clock_provider.dart';
import '../../../core/firebase/firebase_providers.dart';
import '../../profile/application/profile_providers.dart';
import '../../trips/domain/trip_report.dart';
import '../data/chat_repository.dart';
import '../domain/chat.dart';
import '../domain/chat_failure.dart';

/// The one place that chooses the chat data sources. Tests override them.
final chatRepositoryProvider = Provider<ChatRepository>(
  (ref) => FirebaseChatRepository(ref.watch(firestoreProvider)),
);

final chatCommandsProvider = Provider<ChatCommands>(
  (ref) => FirebaseChatCommands(
    ref.watch(functionsProvider),
    ref.watch(storageProvider),
  ),
);

/// The conversation of a request, live. Null: missing or not the user's.
final conversationProvider = StreamProvider.autoDispose
    .family<Conversation?, String>((ref, String requestId) {
      if (ref.watch(currentUidProvider) == null) {
        return Stream<Conversation?>.value(null);
      }
      return ref.watch(chatRepositoryProvider).watchConversation(requestId);
    });

/// The user's unread counts (tab badge, request rows, Chat button).
final chatUnreadProvider = StreamProvider<ChatUnread>((ref) {
  final String? uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream<ChatUnread>.value(ChatUnread.none);
  return ref.watch(chatRepositoryProvider).watchUnread(uid);
});

/// The number [uid] shares in a chat, live (null when not shared).
final sharedPhoneProvider = StreamProvider.autoDispose
    .family<String?, ({String requestId, String uid})>((ref, args) {
      if (ref.watch(currentUidProvider) == null) {
        return Stream<String?>.value(null);
      }
      return ref
          .watch(chatRepositoryProvider)
          .watchSharedPhone(args.requestId, args.uid);
    });

/// People the user blocked, live.
final blockedPeopleProvider = StreamProvider.autoDispose<List<BlockedPerson>>((
  ref,
) {
  final String? uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream<List<BlockedPerson>>.value(const []);
  return ref.watch(chatRepositoryProvider).watchBlocked(uid);
});

/// What the chat screen shows.
class ChatState {
  const ChatState({
    required this.live,
    this.messages = const <ChatMessage>[],
    this.canLoadOlder = false,
    this.loadingOlder = false,
    this.loadOlderFailed = false,
    this.sendingPhoto = false,
  });

  /// The live newest page: loading, error or data.
  final AsyncValue<List<ChatMessage>> live;

  /// Live, older and still-sending messages, oldest first.
  final List<ChatMessage> messages;
  final bool canLoadOlder;
  final bool loadingOlder;
  final bool loadOlderFailed;

  /// A photo upload is running (one at a time: one upload slot).
  final bool sendingPhoto;
}

/// One chat: the newest 50 messages live, older pages on demand, and the
/// messages the user is sending (shown at once, "Tap to retry" on failure).
class ChatController extends Notifier<ChatState> {
  ChatController(this.requestId);

  final String requestId;

  List<ChatMessage> _older = <ChatMessage>[];
  List<ChatMessage> _lastLive = <ChatMessage>[];
  bool _olderLoaded = false;
  final Map<String, _Outgoing> _pending = <String, _Outgoing>{};
  bool _hasMore = true;
  bool _loadingOlder = false;
  bool _failed = false;
  int _generation = 0;
  String? _uid;

  @override
  ChatState build() {
    final String? uid = ref.watch(currentUidProvider);
    if (uid != _uid) {
      _uid = uid;
      _older = <ChatMessage>[];
      _lastLive = <ChatMessage>[];
      _olderLoaded = false;
      _pending.clear();
      _hasMore = true;
      _failed = false;
      _loadingOlder = false;
      _generation++;
    }
    final AsyncValue<List<ChatMessage>> live = ref.watch(
      _latestProvider(requestId),
    );
    // A pending message that is now stored is no longer pending.
    final List<ChatMessage>? list = live.value;
    if (list != null) {
      for (final ChatMessage m in list) {
        _pending.remove(m.id);
      }
      // The live window is the newest page. Once older pages are shown, a
      // message that slides out of the window moves to the older list, so
      // no gap opens between the two.
      // A new window with nothing in common (offline for long, reload):
      // the older pages no longer join up, so start again from the top.
      final Set<String> liveIds = <String>{
        for (final ChatMessage m in list) m.id,
      };
      if (_lastLive.isNotEmpty &&
          list.isNotEmpty &&
          !_lastLive.any((ChatMessage m) => liveIds.contains(m.id))) {
        _older = <ChatMessage>[];
        _olderLoaded = false;
        _hasMore = true;
        // A page still loading belongs to the old window: drop it.
        _generation++;
        _loadingOlder = false;
        _failed = false;
      }
      if (_olderLoaded) {
        final Set<String> kept = <String>{
          for (final ChatMessage m in list) m.id,
          for (final ChatMessage m in _older) m.id,
        };
        _older = <ChatMessage>[
          ..._older,
          ..._lastLive.where((ChatMessage m) => !kept.contains(m.id)),
        ];
      }
      _lastLive = list;
    }
    return _compose(live);
  }

  ChatState _compose(AsyncValue<List<ChatMessage>> live) {
    final List<ChatMessage> first = live.value ?? const <ChatMessage>[];
    return ChatState(
      live: live,
      messages: mergeChatMessages(
        live: first,
        older: _older,
        pending: <ChatMessage>[
          for (final _Outgoing o in _pending.values) o.message,
        ],
        now: ref.read(clockProvider)(),
      ),
      canLoadOlder: first.length == ChatLimits.pageSize && _hasMore,
      loadingOlder: _loadingOlder,
      loadOlderFailed: _failed,
      sendingPhoto: _pending.values.any(
        (_Outgoing o) =>
            o.photo != null && o.message.sendState == SendState.sending,
      ),
    );
  }

  void _publish() => state = _compose(state.live);

  /// Loads the page before the oldest message shown.
  Future<void> loadOlder() async {
    final List<ChatMessage> stored = state.messages
        .where((ChatMessage m) => m.sendState == SendState.sent)
        .toList();
    if (stored.isEmpty || _loadingOlder) return;
    final int gen = ++_generation;
    // Set before the fetch: a message leaving the live window meanwhile is
    // kept too.
    _olderLoaded = true;
    _loadingOlder = true;
    _failed = false;
    _publish();
    try {
      final ChatPage page = await ref
          .read(chatRepositoryProvider)
          .fetchOlder(requestId, stored.first);
      if (gen != _generation || !ref.mounted) return;
      _older = <ChatMessage>[...page.messages, ..._older];
      _hasMore = page.hasMore;
    } on Object {
      if (gen == _generation && ref.mounted) _failed = true;
    } finally {
      if (gen == _generation && ref.mounted) {
        _loadingOlder = false;
        _publish();
      }
    }
  }

  /// Listens to the chat again after a stream error.
  void reload() => ref.invalidate(_latestProvider(requestId));

  /// Sends a text message. Returns the failure, or null when sent.
  Future<ChatFailure?> sendText(String text) => _send(
    _Outgoing(
      clientId: newClientMessageId(),
      kind: MessageKind.text,
      text: text.trim(),
    ),
  );

  /// Sends a photo (or a receipt photo) with an optional caption.
  Future<ChatFailure?> sendPhoto(
    Uint8List jpeg, {
    String? caption,
    bool receipt = false,
  }) async => state.sendingPhoto
      ? const ChatFailure(ChatFailureCode.photoBusy)
      : _send(
          _Outgoing(
            clientId: newClientMessageId(),
            kind: receipt ? MessageKind.receipt : MessageKind.photo,
            text: caption?.trim(),
            photo: jpeg,
          ),
        );

  /// Sends a failed message again (same id: the backend sends it once).
  /// Photos go one at a time: they share one upload slot.
  Future<ChatFailure?> retry(String messageId) async {
    final _Outgoing? o = _pending[messageId];
    if (o == null || o.state == SendState.sending) return null;
    if (o.photo != null && state.sendingPhoto) {
      return const ChatFailure(ChatFailureCode.photoBusy);
    }
    return _send(o);
  }

  /// Forgets a failed message.
  void discard(String messageId) {
    _pending.remove(messageId);
    _publish();
  }

  Future<ChatFailure?> _send(_Outgoing o) async {
    final String? uid = ref.read(currentUidProvider);
    if (uid == null) return const ChatFailure(ChatFailureCode.signInRequired);
    o.uid = uid;
    _pending[o.message.id] = o..state = SendState.sending;
    _publish();
    try {
      await ref
          .read(chatCommandsProvider)
          .send(
            uid: uid,
            requestId: requestId,
            clientMessageId: o.clientId,
            kind: o.kind,
            text: o.text,
            photo: o.photo,
          );
      if (!ref.mounted) return null;
      // Stays until the live list has it (no flicker); marked as sent.
      if (_pending.containsKey(o.message.id)) o.state = SendState.sent;
      _publish();
      return null;
    } on ChatFailure catch (e) {
      if (ref.mounted) {
        // A refused message (closed chat, contact details) is not kept.
        if (e.code == ChatFailureCode.network ||
            e.code == ChatFailureCode.unknown ||
            e.code == ChatFailureCode.rateLimited) {
          o.state = SendState.failed;
        } else {
          _pending.remove(o.message.id);
        }
        _publish();
      }
      return e;
    } on Object catch (e) {
      if (kDebugMode) debugPrint('Bilmarra chat send error: ${e.runtimeType}');
      if (ref.mounted) {
        o.state = SendState.failed;
        _publish();
      }
      return const ChatFailure(ChatFailureCode.network);
    }
  }
}

/// A message on its way (kept until the live list has it).
class _Outgoing {
  _Outgoing({
    required this.clientId,
    required this.kind,
    this.text,
    this.photo,
  });

  final String clientId;
  final MessageKind kind;
  final String? text;
  final Uint8List? photo;
  String uid = '';
  SendState state = SendState.sending;

  ChatMessage get message => ChatMessage(
    id: '${uid}_$clientId',
    senderId: uid,
    kind: kind,
    text: text == null || text!.isEmpty ? null : text,
    sendState: state,
    localPhoto: photo,
  );
}

final _latestProvider = StreamProvider.autoDispose
    .family<List<ChatMessage>, String>((ref, String requestId) {
      if (ref.watch(currentUidProvider) == null) {
        return Stream<List<ChatMessage>>.value(const <ChatMessage>[]);
      }
      return ref.watch(chatRepositoryProvider).watchLatest(requestId);
    });

final chatControllerProvider = NotifierProvider.autoDispose
    .family<ChatController, ChatState, String>(ChatController.new);

/// Every chat command other than sending (Phase 6). A plain [Provider]:
/// the call still finishes when the screen has closed.
class ChatActions {
  ChatActions(this._ref);

  final Ref _ref;
  ChatCommands get _commands => _ref.read(chatCommandsProvider);

  /// One timer per chat, so opening another chat never cancels a read.
  final Map<String, Timer> _readTimers = <String, Timer>{};

  /// Marks the chat read, at most once in 800 ms (debounced). Best effort.
  void markReadSoon(String requestId) {
    _readTimers[requestId]?.cancel();
    _readTimers[requestId] = Timer(const Duration(milliseconds: 800), () async {
      _readTimers.remove(requestId);
      try {
        await _commands.markRead(requestId);
      } on Object {
        // The count clears the next time the chat opens.
      }
    });
  }

  void _dispose() {
    for (final Timer t in _readTimers.values) {
      t.cancel();
    }
    _readTimers.clear();
  }

  Future<void> sharePhone(String requestId) => _commands.sharePhone(requestId);

  Future<void> stopSharingPhone(String requestId) =>
      _commands.stopSharingPhone(requestId);

  Future<void> block(String requestId) => _commands.block(requestId);

  Future<void> unblock(String blockId) => _commands.unblock(blockId);

  Future<void> report(String requestId, ReportReason reason, String? note) =>
      _commands.report(requestId, reason, note);
}

final chatActionsProvider = Provider<ChatActions>((Ref ref) {
  final ChatActions actions = ChatActions(ref);
  ref.onDispose(actions._dispose);
  return actions;
});
