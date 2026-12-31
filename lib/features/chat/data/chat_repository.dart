import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

import '../../trips/domain/trip_report.dart';
import '../domain/chat.dart';
import '../domain/chat_failure.dart';

// ---------- mapping (pure functions, unit tested) ----------

DateTime? _time(Object? v) => v is Timestamp
    ? v.toDate()
    : v is DateTime
    ? v
    : null;

String? _str(Object? v) => v is String && v.isNotEmpty ? v : null;

ChatMessage? messageFromFirestore(String id, Map<String, dynamic> data) {
  final String? sender = _str(data['senderId']);
  if (sender == null) return null;
  return ChatMessage(
    id: id,
    senderId: sender,
    kind: messageKindFrom(data['kind']),
    text: _str(data['text']),
    photoPath: _str(data['photoPath']),
    deleted: data['deleted'] == true,
    createdAt: _time(data['createdAt']),
  );
}

Conversation? conversationFromFirestore(String id, Map<String, dynamic> data) {
  final Object? ids = data['participantIds'];
  if (ids is! List) return null;
  Map<String, T> mapOf<T>(Object? v, T? Function(Object?) read) {
    if (v is! Map) return <String, T>{};
    return <String, T>{
      for (final MapEntry<Object?, Object?> e in v.entries)
        if (e.key is String && read(e.value) != null)
          e.key! as String: read(e.value) as T,
    };
  }

  return Conversation(
    requestId: id,
    participantIds: <String>[for (final Object? p in ids) ?_str(p)],
    isOpen: data['state'] == 'open',
    messagesRemoved: data['messagesRemoved'] == true,
    unread: mapOf<int>(
      data['unread'],
      (Object? v) => v is num ? v.toInt() : null,
    ),
    lastReadAt: mapOf<DateTime>(data['lastReadAt'], _time),
    phoneShared: mapOf<bool>(
      data['phoneShared'],
      (Object? v) => v is bool ? v : null,
    ),
  );
}

ChatUnread unreadFromFirestore(Map<String, dynamic>? data) {
  if (data == null) return ChatUnread.none;
  final Object? by = data['unreadBy'];
  final Map<String, int> byRequest = <String, int>{
    if (by is Map)
      for (final MapEntry<Object?, Object?> e in by.entries)
        if (e.key is String && e.value is num && (e.value! as num) > 0)
          e.key! as String: (e.value! as num).toInt(),
  };
  final Object? total = data['unreadTotal'];
  return ChatUnread(
    total: total is num && total > 0 ? total.toInt() : 0,
    byRequest: byRequest,
  );
}

/// One page of older messages, oldest first.
class ChatPage {
  const ChatPage(this.messages, {required this.hasMore});

  final List<ChatMessage> messages;
  final bool hasMore;
}

/// Chat reads (Phase 6, ADR 0009). Live listeners; the app never writes
/// chat documents (firestore.rules). Writes are in [ChatCommands].
abstract interface class ChatRepository {
  /// The conversation, live. Null when missing or not the user's.
  Stream<Conversation?> watchConversation(String requestId);

  /// The newest [ChatLimits.pageSize] messages, oldest first, live.
  Stream<List<ChatMessage>> watchLatest(String requestId);

  /// The page of messages before [oldest], oldest first.
  Future<ChatPage> fetchOlder(String requestId, ChatMessage oldest);

  /// The number [uid] shares in this chat, live. Null when not shared.
  Stream<String?> watchSharedPhone(String requestId, String uid);

  /// The user's unread counts, live.
  Stream<ChatUnread> watchUnread(String uid);

  /// People the user blocked, live (at most 20).
  Stream<List<BlockedPerson>> watchBlocked(String uid);
}

/// Chat writes: every one is a callable (Phase 6). Throws [ChatFailure].
abstract interface class ChatCommands {
  /// Uploads [photo] (if any) to the user's chat slot, then sends.
  Future<void> send({
    required String uid,
    required String requestId,
    required String clientMessageId,
    required MessageKind kind,
    String? text,
    Uint8List? photo,
  });

  Future<void> markRead(String requestId);

  Future<void> sharePhone(String requestId);

  Future<void> stopSharingPhone(String requestId);

  /// Blocks the other person of this request (D3).
  Future<void> block(String requestId);

  Future<void> unblock(String blockId);

  Future<void> report(String requestId, ReportReason reason, String? note);
}

/// Storage slot for the chat photo being sent (one at a time).
String chatUploadSlot(String uid) => 'chat_uploads/$uid/pending.jpg';

class FirebaseChatRepository implements ChatRepository {
  FirebaseChatRepository(this._db);

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _conv(String requestId) =>
      _db.collection('conversations').doc(requestId);

  Query<Map<String, dynamic>> _messages(String requestId) =>
      _conv(requestId)
          .collection('messages')
          .orderBy('createdAt', descending: true)
          .orderBy(FieldPath.documentId, descending: true);

  static List<ChatMessage> _map(QuerySnapshot<Map<String, dynamic>> snap) =>
      <ChatMessage>[
        for (final QueryDocumentSnapshot<Map<String, dynamic>> d in snap.docs)
          // Messages are written by the backend: times are never pending.
          ?messageFromFirestore(d.id, d.data()),
      ].reversed.toList();

  /// A refused read (not the user's chat) is "not available", not an error.
  static StreamTransformer<T, T> _deniedAs<T>(T value) =>
      StreamTransformer<T, T>.fromHandlers(
        handleError: (Object e, StackTrace st, EventSink<T> sink) {
          if (e is FirebaseException && e.code == 'permission-denied') {
            sink.add(value);
          } else {
            sink.addError(e, st);
          }
        },
      );

  @override
  Stream<Conversation?> watchConversation(String requestId) =>
      _conv(requestId)
          .snapshots()
          .map((DocumentSnapshot<Map<String, dynamic>> d) {
            final Map<String, dynamic>? data = d.data();
            return data == null ? null : conversationFromFirestore(d.id, data);
          })
          .transform(_deniedAs<Conversation?>(null));

  @override
  Stream<List<ChatMessage>> watchLatest(String requestId) =>
      _messages(requestId).limit(ChatLimits.pageSize).snapshots().map(_map);

  @override
  Future<ChatPage> fetchOlder(String requestId, ChatMessage oldest) async {
    final DateTime? at = oldest.createdAt;
    if (at == null) return const ChatPage(<ChatMessage>[], hasMore: false);
    final QuerySnapshot<Map<String, dynamic>> snap = await _messages(requestId)
        .startAfter(<Object>[Timestamp.fromDate(at), oldest.id])
        .limit(ChatLimits.pageSize)
        .get();
    return ChatPage(
      _map(snap),
      hasMore: snap.docs.length == ChatLimits.pageSize,
    );
  }

  @override
  Stream<String?> watchSharedPhone(String requestId, String uid) =>
      _conv(requestId)
          .collection('shared_phones')
          .doc(uid)
          .snapshots()
          .map(
            (DocumentSnapshot<Map<String, dynamic>> d) =>
                _str(d.data()?['phone']),
          )
          .transform(_deniedAs<String?>(null));

  @override
  Stream<ChatUnread> watchUnread(String uid) => _db
      .collection('chat_state')
      .doc(uid)
      .snapshots()
      .map(
        (DocumentSnapshot<Map<String, dynamic>> d) =>
            unreadFromFirestore(d.data()),
      )
      .transform(_deniedAs<ChatUnread>(ChatUnread.none));

  @override
  Stream<List<BlockedPerson>> watchBlocked(String uid) => _db
      .collection('blocks')
      .where('uid', isEqualTo: uid)
      // The rules allow 200: everyone blocked can be found and unblocked.
      .limit(200)
      .snapshots()
      .map(
        (QuerySnapshot<Map<String, dynamic>> snap) => <BlockedPerson>[
          for (final QueryDocumentSnapshot<Map<String, dynamic>> d in snap.docs)
            BlockedPerson(
              blockId: d.id,
              displayName:
                  _str(
                    (d.data()['blockedSummary']
                        as Map<String, dynamic>?)?['displayName'],
                  ) ??
                  '',
              createdAt: _time(d.data()['createdAt']),
            ),
        ],
      );
}

class FirebaseChatCommands implements ChatCommands {
  FirebaseChatCommands(this._fn, this._files);

  final FirebaseFunctions _fn;
  final FirebaseStorage _files;

  Future<void> _call(String name, Map<String, Object?> data) async {
    try {
      await _fn.httpsCallable(name).call<Object?>(data);
    } on FirebaseFunctionsException catch (e) {
      // Never log the payload (message text, numbers).
      if (kDebugMode) debugPrint('Bilmarra backend error: $name ${e.code}');
      throw mapChatCallableError(e.code, e.message);
    }
  }

  @override
  Future<void> send({
    required String uid,
    required String requestId,
    required String clientMessageId,
    required MessageKind kind,
    String? text,
    Uint8List? photo,
  }) async {
    if (photo != null) {
      try {
        await _files
            .ref(chatUploadSlot(uid))
            .putData(photo, SettableMetadata(contentType: 'image/jpeg'));
      } on FirebaseException catch (e) {
        if (kDebugMode) debugPrint('Bilmarra upload error: ${e.code}');
        throw ChatFailure(
          e.code == 'unauthorized'
              ? ChatFailureCode.photoInvalid
              : ChatFailureCode.network,
        );
      }
    }
    await _call('sendMessage', <String, Object?>{
      'requestId': requestId,
      'clientMessageId': clientMessageId,
      'kind': kind.wire,
      'text': text == null || text.trim().isEmpty ? null : text.trim(),
    });
  }

  @override
  Future<void> markRead(String requestId) =>
      _call('markConversationRead', <String, Object?>{'requestId': requestId});

  @override
  Future<void> sharePhone(String requestId) =>
      _call('sharePhone', <String, Object?>{'requestId': requestId});

  @override
  Future<void> stopSharingPhone(String requestId) =>
      _call('stopSharingPhone', <String, Object?>{'requestId': requestId});

  @override
  Future<void> block(String requestId) =>
      _call('blockUser', <String, Object?>{'requestId': requestId});

  @override
  Future<void> unblock(String blockId) =>
      _call('unblockUser', <String, Object?>{'blockId': blockId});

  @override
  Future<void> report(String requestId, ReportReason reason, String? note) =>
      _call('reportContent', <String, Object?>{
        'targetType': 'conversation',
        'targetId': requestId,
        'reason': reason.id,
        'note': note == null || note.trim().isEmpty ? null : note.trim(),
      });
}
