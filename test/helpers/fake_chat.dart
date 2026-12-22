import 'dart:async';
import 'dart:typed_data';

import 'package:bilmarra/features/chat/data/chat_repository.dart';
import 'package:bilmarra/features/chat/domain/chat.dart';
import 'package:bilmarra/features/chat/domain/chat_failure.dart';
import 'package:bilmarra/features/trips/domain/trip_report.dart';

/// In-memory chat for widget tests (test code, not shipped). One object
/// is both the reads ([ChatRepository]) and the callables
/// ([ChatCommands]), so a sent message shows in the live list like the
/// backend would. The real rules are tested in functions/test/chat.test.ts.
class FakeChat implements ChatRepository, ChatCommands {
  FakeChat({
    Map<String, Conversation> conversations = const <String, Conversation>{},
    Map<String, List<ChatMessage>> messages =
        const <String, List<ChatMessage>>{},
    Map<String, String> sharedPhones = const <String, String>{},
    ChatUnread unread = ChatUnread.none,
    List<BlockedPerson> blocked = const <BlockedPerson>[],
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now {
    _unread = unread;
    _conversations.addAll(conversations);
    for (final MapEntry<String, List<ChatMessage>> e in messages.entries) {
      _messages[e.key] = List<ChatMessage>.of(e.value);
    }
    _phones.addAll(sharedPhones);
    _blocked.addAll(blocked);
  }

  final DateTime Function() _clock;
  final Map<String, Conversation> _conversations = <String, Conversation>{};
  final Map<String, List<ChatMessage>> _messages =
      <String, List<ChatMessage>>{};

  /// '{requestId}/{uid}' -> number.
  final Map<String, String> _phones = <String, String>{};
  final List<BlockedPerson> _blocked = <BlockedPerson>[];
  ChatUnread _unread = ChatUnread.none;
  final StreamController<void> _changes = StreamController<void>.broadcast();

  /// Every command, in order, e.g. 'send:r1:text:Hello'.
  final List<String> calls = <String>[];

  /// The next command throws this, once.
  ChatFailure? failNext;

  /// When set, sends wait for this (slow network).
  Completer<void>? gate;

  /// The client message id of every send, in order (a retry reuses it).
  final List<String> sentIds = <String>[];

  /// When true, the next live message stream fails once (listener error).
  bool failLatestOnce = false;

  bool _latestBroken = false;

  /// The open live message streams fail now (a listener error after data).
  void breakLatest() {
    _latestBroken = true;
    _emit();
  }

  /// When set, share / stop sharing / block wait for this.
  Completer<void>? actionGate;

  /// When set, fetchOlder waits for this.
  Completer<void>? olderGate;

  /// Older messages served by fetchOlder (oldest first).
  List<ChatMessage> olderPage = const <ChatMessage>[];

  void _emit() => _changes.add(null);

  Stream<T> _watch<T>(T Function() read) async* {
    yield read();
    yield* _changes.stream.map((_) => read());
  }

  void setConversation(Conversation c) {
    _conversations[c.requestId] = c;
    _emit();
  }

  void addMessage(String requestId, ChatMessage m) {
    (_messages[requestId] ??= <ChatMessage>[]).add(m);
    _emit();
  }

  void setUnread(ChatUnread unread) {
    _unread = unread;
    _emit();
  }

  void _maybeFail() {
    final ChatFailure? f = failNext;
    if (f != null) {
      failNext = null;
      throw f;
    }
  }

  // ---------------------------------------------------------- reads

  @override
  Stream<Conversation?> watchConversation(String requestId) =>
      _watch(() => _conversations[requestId]);

  @override
  Stream<List<ChatMessage>> watchLatest(String requestId) {
    if (failLatestOnce) {
      failLatestOnce = false;
      return Stream<List<ChatMessage>>.error(StateError('listener failed'));
    }
    _latestBroken = false;
    return _latest(requestId);
  }

  Stream<List<ChatMessage>> _latest(String requestId) => _watch(() {
    if (_latestBroken) throw StateError('listener failed');
    final List<ChatMessage> all = _messages[requestId] ?? <ChatMessage>[];
    return all.length <= ChatLimits.pageSize
        ? List<ChatMessage>.of(all)
        : all.sublist(all.length - ChatLimits.pageSize);
  });

  @override
  Future<ChatPage> fetchOlder(String requestId, ChatMessage oldest) async {
    calls.add('fetchOlder:$requestId');
    final Completer<void>? g = olderGate;
    if (g != null) await g.future;
    return ChatPage(olderPage, hasMore: false);
  }

  @override
  Stream<String?> watchSharedPhone(String requestId, String uid) =>
      _watch(() => _phones['$requestId/$uid']);

  @override
  Stream<ChatUnread> watchUnread(String uid) => _watch(() => _unread);

  @override
  Stream<List<BlockedPerson>> watchBlocked(String uid) =>
      _watch(() => List<BlockedPerson>.of(_blocked));

  // ------------------------------------------------------- commands

  @override
  Future<void> send({
    required String uid,
    required String requestId,
    required String clientMessageId,
    required MessageKind kind,
    String? text,
    Uint8List? photo,
  }) async {
    calls.add('send:$requestId:${kind.wire}:${text ?? ''}');
    sentIds.add(clientMessageId);
    final Completer<void>? g = gate;
    if (g != null) await g.future;
    _maybeFail();
    addMessage(
      requestId,
      ChatMessage(
        id: '${uid}_$clientMessageId',
        senderId: uid,
        kind: kind,
        text: text,
        photoPath: photo == null ? null : 'chat_photos/$requestId/x.jpg',
        createdAt: _clock(),
      ),
    );
  }

  @override
  Future<void> markRead(String requestId) async {
    calls.add('markRead:$requestId');
  }

  @override
  Future<void> sharePhone(String requestId) async {
    calls.add('sharePhone:$requestId');
    final Completer<void>? g = actionGate;
    if (g != null) await g.future;
    _maybeFail();
  }

  @override
  Future<void> stopSharingPhone(String requestId) async {
    calls.add('stopSharingPhone:$requestId');
    final Completer<void>? g = actionGate;
    if (g != null) await g.future;
    _maybeFail();
  }

  @override
  Future<void> block(String requestId) async {
    calls.add('block:$requestId');
    final Completer<void>? g = actionGate;
    if (g != null) await g.future;
    _maybeFail();
  }

  @override
  Future<void> unblock(String blockId) async {
    calls.add('unblock:$blockId');
    _maybeFail();
    _blocked.removeWhere((BlockedPerson p) => p.blockId == blockId);
    _emit();
  }

  @override
  Future<void> report(
    String requestId,
    ReportReason reason,
    String? note,
  ) async {
    calls.add('report:$requestId:${reason.id}:${note ?? ''}');
    _maybeFail();
  }
}
