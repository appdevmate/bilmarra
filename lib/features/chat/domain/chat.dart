import 'dart:math';

/// Chat limits. Owner decision D2 (Phase 6, 21 Dec 2026), a business rule.
/// Keep in sync with CHAT_LIMITS in functions/src/config.ts.
abstract final class ChatLimits {
  static const int textMax = 1000;
  static const int captionMax = 300;

  /// Firestore rules: at most 50 messages per list query.
  static const int pageSize = 50;
}

/// What a message holds. `phone` says that its sender shared their number;
/// the number itself is in the conversation's shared_phones (never in a
/// message), and only while it is still shared.
enum MessageKind { text, photo, receipt, phone, unknown }

MessageKind messageKindFrom(Object? wire) => switch (wire) {
  'text' => MessageKind.text,
  'photo' => MessageKind.photo,
  'receipt' => MessageKind.receipt,
  'phone' => MessageKind.phone,
  _ => MessageKind.unknown,
};

extension MessageKindWire on MessageKind {
  String get wire => name;
}

/// Where a message the user wrote is (local only; stored messages are
/// always [sent]).
enum SendState { sending, failed, sent }

/// One chat message.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.kind,
    this.text,
    this.photoPath,
    this.deleted = false,
    this.createdAt,
    this.sendState = SendState.sent,
    this.localPhoto,
  });

  /// `{senderId}_{clientMessageId}` for messages the app sends.
  final String id;
  final String senderId;
  final MessageKind kind;
  final String? text;
  final String? photoPath;

  /// The sender deleted their account: text and photo are gone.
  final bool deleted;

  /// Server time. Null for a moment after sending (pending write).
  final DateTime? createdAt;
  final SendState sendState;

  /// The picked photo of a message that is still sending (local preview).
  final List<int>? localPhoto;

  bool get isPhoto => kind == MessageKind.photo || kind == MessageKind.receipt;

  ChatMessage copyWith({SendState? sendState}) => ChatMessage(
    id: id,
    senderId: senderId,
    kind: kind,
    text: text,
    photoPath: photoPath,
    deleted: deleted,
    createdAt: createdAt,
    sendState: sendState ?? this.sendState,
    localPhoto: localPhoto,
  );
}

/// The conversation of a request (id = request id). Every field is written
/// by the backend only.
class Conversation {
  const Conversation({
    required this.requestId,
    required this.participantIds,
    required this.isOpen,
    this.messagesRemoved = false,
    this.unread = const <String, int>{},
    this.lastReadAt = const <String, DateTime?>{},
    this.phoneShared = const <String, bool>{},
  });

  final String requestId;
  final List<String> participantIds;

  /// False: read-only (the request closed, or the chat was closed). The
  /// reason is never shown: a block looks the same as any close (D3).
  final bool isOpen;

  /// The messages were deleted because the request ended 6 months ago.
  final bool messagesRemoved;
  final Map<String, int> unread;
  final Map<String, DateTime?> lastReadAt;
  final Map<String, bool> phoneShared;

  int unreadFor(String uid) => unread[uid] ?? 0;

  bool sharesPhone(String uid) => phoneShared[uid] == true;

  /// When the other person last read the chat ("Seen").
  DateTime? otherReadAt(String uid) {
    for (final String p in participantIds) {
      if (p != uid) return lastReadAt[p];
    }
    return null;
  }
}

/// The user's unread counts (chat_state/{uid}): one listener for the tab
/// badge and the dots on My requests.
class ChatUnread {
  const ChatUnread({this.total = 0, this.byRequest = const <String, int>{}});

  final int total;
  final Map<String, int> byRequest;

  int of(String requestId) => byRequest[requestId] ?? 0;

  static const ChatUnread none = ChatUnread();
}

/// Someone the user blocked (Settings > Blocked people).
class BlockedPerson {
  const BlockedPerson({
    required this.blockId,
    required this.displayName,
    this.createdAt,
  });

  final String blockId;
  final String displayName;
  final DateTime? createdAt;
}

/// Badge text: the number, or "9+" above 9.
String unreadBadgeText(int count) => count > 9 ? '9+' : '$count';

/// A UUID v4 for one message (the backend sends each id once).
String newClientMessageId([Random? random]) {
  final Random r = random ?? Random.secure();
  final List<int> b = List<int>.generate(16, (_) => r.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  String hex(int from, int to) => b
      .sublist(from, to)
      .map((int x) => x.toRadixString(16).padLeft(2, '0'))
      .join();
  return '${hex(0, 4)}-${hex(4, 6)}-${hex(6, 8)}-${hex(8, 10)}-${hex(10, 16)}';
}

/// One row of the chat list: a day header or a message.
sealed class ChatRow {
  const ChatRow();
}

class ChatDayRow extends ChatRow {
  const ChatDayRow(this.day);

  /// Local midnight of the day.
  final DateTime day;
}

class ChatMessageRow extends ChatRow {
  const ChatMessageRow(this.message, {this.seen = false});

  final ChatMessage message;

  /// The user's last sent message that the other person has read.
  final bool seen;
}

/// Builds the rows, oldest first: a day header before each new day, and
/// "Seen" under the user's newest message read by the other person.
/// Messages without a time yet (just sent) count as [now]. Pure: unit tested.
List<ChatRow> buildChatRows(
  List<ChatMessage> oldestFirst, {
  required String uid,
  required DateTime now,
  DateTime? otherReadAt,
}) {
  String? seenId;
  if (otherReadAt != null) {
    for (final ChatMessage m in oldestFirst.reversed) {
      if (m.senderId != uid || m.sendState != SendState.sent) continue;
      final DateTime? at = m.createdAt;
      if (at != null && !at.isAfter(otherReadAt)) {
        seenId = m.id;
        break;
      }
    }
  }
  final List<ChatRow> rows = <ChatRow>[];
  DateTime? lastDay;
  for (final ChatMessage m in oldestFirst) {
    final DateTime at = (m.createdAt ?? now).toLocal();
    final DateTime day = DateTime(at.year, at.month, at.day);
    if (lastDay == null || day != lastDay) {
      rows.add(ChatDayRow(day));
      lastDay = day;
    }
    rows.add(ChatMessageRow(m, seen: m.id == seenId));
  }
  return rows;
}

/// Merges the live newest page, older pages and messages still sending:
/// each id once (the stored copy wins), oldest first. Pure: unit tested.
List<ChatMessage> mergeChatMessages({
  required List<ChatMessage> live,
  required List<ChatMessage> older,
  required List<ChatMessage> pending,
  required DateTime now,
}) {
  final Map<String, ChatMessage> byId = <String, ChatMessage>{
    for (final ChatMessage m in older) m.id: m,
    for (final ChatMessage m in live) m.id: m,
  };
  for (final ChatMessage m in pending) {
    byId.putIfAbsent(m.id, () => m);
  }
  return byId.values.toList()..sort((ChatMessage a, ChatMessage b) {
    final int t = (a.createdAt ?? now).compareTo(b.createdAt ?? now);
    return t != 0 ? t : a.id.compareTo(b.id);
  });
}
