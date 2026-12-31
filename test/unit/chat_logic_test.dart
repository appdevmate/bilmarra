import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:bilmarra/core/routing/app_routes.dart';
import 'package:bilmarra/core/routing/auth_redirect.dart';
import 'package:bilmarra/features/chat/data/chat_repository.dart';
import 'package:bilmarra/features/chat/domain/chat.dart';
import 'package:bilmarra/features/chat/domain/chat_failure.dart';
import 'package:bilmarra/features/profile/application/profile_providers.dart';
import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:flutter_test/flutter_test.dart';

/// Phase 6 chat logic: rows and "Seen", merging pages, ids, mapping,
/// failure codes, routes, and the ARB strings.
void main() {
  final DateTime now = DateTime(2026, 12, 14, 10);

  ChatMessage msg(
    String id,
    String sender,
    DateTime? at, {
    SendState state = SendState.sent,
  }) => ChatMessage(
    id: id,
    senderId: sender,
    kind: MessageKind.text,
    text: id,
    createdAt: at,
    sendState: state,
  );

  group('buildChatRows', () {
    test('a day header before each new day, oldest first', () {
      final List<ChatRow> rows = buildChatRows(
        <ChatMessage>[
          msg('a', 'me', DateTime(2026, 12, 13, 22)),
          msg('b', 'them', DateTime(2026, 12, 14, 8)),
          msg('c', 'me', DateTime(2026, 12, 14, 9)),
        ],
        uid: 'me',
        now: now,
      );
      expect(rows.map((ChatRow r) => r.runtimeType).toList(), <Type>[
        ChatDayRow,
        ChatMessageRow,
        ChatDayRow,
        ChatMessageRow,
        ChatMessageRow,
      ]);
      expect((rows[0] as ChatDayRow).day, DateTime(2026, 12, 13));
      expect((rows[2] as ChatDayRow).day, DateTime(2026, 12, 14));
    });

    test('"Seen" only on my newest message the other person has read', () {
      final List<ChatRow> rows = buildChatRows(
        <ChatMessage>[
          msg('a', 'me', DateTime(2026, 12, 14, 8)),
          msg('b', 'me', DateTime(2026, 12, 14, 8, 30)),
          msg('c', 'them', DateTime(2026, 12, 14, 8, 40)),
          msg('d', 'me', DateTime(2026, 12, 14, 9, 30)),
        ],
        uid: 'me',
        now: now,
        otherReadAt: DateTime(2026, 12, 14, 9),
      );
      final List<String> seen = <String>[
        for (final ChatRow r in rows)
          if (r is ChatMessageRow && r.seen) r.message.id,
      ];
      expect(seen, <String>['b']);
    });

    test(
      'no "Seen" when the other person never read, or on a sending message',
      () {
        final List<ChatMessage> list = <ChatMessage>[
          msg('a', 'me', DateTime(2026, 12, 14, 8)),
          msg('b', 'me', null, state: SendState.sending),
        ];
        expect(
          buildChatRows(
            list,
            uid: 'me',
            now: now,
          ).whereType<ChatMessageRow>().any((ChatMessageRow r) => r.seen),
          isFalse,
        );
        final List<ChatMessageRow> read = buildChatRows(
          list,
          uid: 'me',
          now: now,
          otherReadAt: DateTime(2026, 12, 14, 9),
        ).whereType<ChatMessageRow>().toList();
        expect(read.map((ChatMessageRow r) => r.seen), <bool>[true, false]);
      },
    );
  });

  group('mergeChatMessages', () {
    test('each id once; the stored copy wins; sending ones go last', () {
      final List<ChatMessage> merged = mergeChatMessages(
        live: <ChatMessage>[
          msg('b', 'me', DateTime(2026, 12, 14, 9)),
          msg('c', 'them', DateTime(2026, 12, 14, 9, 5)),
        ],
        older: <ChatMessage>[
          msg('a', 'me', DateTime(2026, 12, 14, 8)),
          msg('b', 'me', DateTime(2026, 12, 14, 9)),
        ],
        pending: <ChatMessage>[
          msg('c', 'them', null, state: SendState.sending),
          msg('d', 'me', null, state: SendState.sending),
        ],
        now: now,
      );
      expect(merged.map((ChatMessage m) => m.id), <String>['a', 'b', 'c', 'd']);
      expect(merged[2].sendState, SendState.sent);
      expect(merged[3].sendState, SendState.sending);
    });
  });

  test('client message ids are UUID v4 (the backend format)', () {
    final RegExp v4 = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    );
    final Set<String> ids = <String>{
      for (int i = 0; i < 200; i++) newClientMessageId(Random(i)),
    };
    expect(ids, hasLength(200));
    expect(ids.every(v4.hasMatch), isTrue);
  });

  test('badge text', () {
    expect(unreadBadgeText(1), '1');
    expect(unreadBadgeText(9), '9');
    expect(unreadBadgeText(10), '9+');
  });

  group('mapping', () {
    test('a message', () {
      final ChatMessage? m = messageFromFirestore('u_1', <String, dynamic>{
        'senderId': 'u',
        'kind': 'receipt',
        'text': 'Paid 40',
        'photoPath': 'chat_photos/r1/u_1.jpg',
        'deleted': false,
        'createdAt': Timestamp.fromDate(DateTime.utc(2026, 12, 14, 7)),
      });
      expect(m!.kind, MessageKind.receipt);
      expect(m.isPhoto, isTrue);
      expect(
        m.createdAt!.isAtSameMomentAs(DateTime.utc(2026, 12, 14, 7)),
        isTrue,
      );
      expect(
        messageFromFirestore('x', <String, dynamic>{'text': 'no sender'}),
        isNull,
      );
      expect(
        messageFromFirestore('x', <String, dynamic>{
          'senderId': 'u',
          'kind': 'voice',
        })!.kind,
        MessageKind.unknown,
      );
    });

    test('a conversation', () {
      final Conversation c = conversationFromFirestore('r1', <String, dynamic>{
        'participantIds': <String>['me', 'them'],
        'state': 'read_only',
        'unread': <String, dynamic>{'me': 3, 'them': 0},
        'lastReadAt': <String, dynamic>{
          'me': null,
          'them': Timestamp.fromDate(DateTime.utc(2026, 12, 14, 9)),
        },
        'phoneShared': <String, dynamic>{'me': true, 'them': false},
      })!;
      expect(c.isOpen, isFalse);
      expect(c.messagesRemoved, isFalse);
      expect(
        conversationFromFirestore('r1', <String, dynamic>{
          'participantIds': <String>['me', 'them'],
          'messagesRemoved': true,
        })!.messagesRemoved,
        isTrue,
      );
      expect(c.unreadFor('me'), 3);
      expect(
        c.otherReadAt('me')!.isAtSameMomentAs(DateTime.utc(2026, 12, 14, 9)),
        isTrue,
      );
      expect(c.otherReadAt('them'), isNull);
      expect(c.sharesPhone('me'), isTrue);
      expect(conversationFromFirestore('r1', <String, dynamic>{}), isNull);
    });

    test('unread counts', () {
      final ChatUnread u = unreadFromFirestore(<String, dynamic>{
        'unreadTotal': 4,
        'unreadBy': <String, dynamic>{'r1': 3, 'r2': 1, 'r3': 0},
      });
      expect(u.total, 4);
      expect(u.of('r1'), 3);
      expect(u.of('r3'), 0);
      expect(u.byRequest.keys, unorderedEquals(<String>['r1', 'r2']));
      expect(unreadFromFirestore(null).total, 0);
      expect(
        unreadFromFirestore(<String, dynamic>{'unreadTotal': -2}).total,
        0,
      );
    });
  });

  test('backend errors map to chat failures', () {
    ChatFailureCode c(String code, [String? message]) =>
        mapChatCallableError(code, message).code;
    expect(c('failed-precondition', 'chat-closed'), ChatFailureCode.chatClosed);
    expect(c('failed-precondition', 'not-agreed'), ChatFailureCode.notAgreed);
    expect(
      c('failed-precondition', 'phone-required'),
      ChatFailureCode.phoneRequired,
    );
    expect(
      c('failed-precondition', 'receipt-not-allowed'),
      ChatFailureCode.receiptNotAllowed,
    );
    expect(
      c('failed-precondition', 'photo-missing'),
      ChatFailureCode.photoInvalid,
    );
    expect(c('invalid-argument', 'contact-info'), ChatFailureCode.contactInfo);
    expect(
      c('invalid-argument', 'invalid-photo'),
      ChatFailureCode.photoInvalid,
    );
    expect(c('invalid-argument', 'invalid-text'), ChatFailureCode.invalidInput);
    expect(c('already-exists'), ChatFailureCode.alreadyReported);
    expect(
      c('resource-exhausted', 'rate-limited'),
      ChatFailureCode.rateLimited,
    );
    expect(c('not-found', 'request-not-found'), ChatFailureCode.notFound);
    expect(
      c('permission-denied', 'account-suspended'),
      ChatFailureCode.suspended,
    );
    expect(c('unauthenticated'), ChatFailureCode.signInRequired);
    expect(c('unavailable'), ChatFailureCode.network);
    expect(c('internal'), ChatFailureCode.unknown);
  });

  group('chat route (protected, a safe return path)', () {
    test('a guest is sent to sign-in and comes back to the chat', () {
      const String chat = '/orders/requests/r_1-A/chat';
      expect(AppRoutes.requestChat('r_1-A'), chat);
      expect(AppRoutes.isProtected(chat), isTrue);
      expect(
        authRedirect(
          SessionStatus.signedOut,
          Uri.parse(chat),
          needsEmailVerification: false,
        ),
        '/sign-in?from=${Uri.encodeQueryComponent(chat)}',
      );
      expect(AppRoutes.safeReturnPath(chat), chat);
    });

    test('odd chat paths are not return targets', () {
      expect(AppRoutes.safeReturnPath('/orders/requests/r1/chat/x'), isNull);
      expect(AppRoutes.safeReturnPath('/orders/requests//chat'), isNull);
      expect(
        AppRoutes.safeReturnPath(
          'https://evil.example/orders/requests/r1/chat',
        ),
        isNull,
      );
    });

    test('Blocked people needs an account', () {
      expect(AppRoutes.isProtected(AppRoutes.blockedPeople), isTrue);
    });
  });

  test('no screen still says chat is coming soon', () {
    for (final String lang in <String>['en', 'ar']) {
      final String arb = File('lib/core/localization/arb/app_$lang.arb')
          .readAsStringSync();
      expect(arb.toLowerCase(), isNot(contains('chat is coming soon')));
      expect(arb, isNot(contains('المحادثة قريباً')));
    }
  });

  test('every chat string is in Arabic and English, with no payment words', () {
    Map<String, dynamic> arb(String lang) => jsonDecode(
      File('lib/core/localization/arb/app_$lang.arb').readAsStringSync(),
    ) as Map<String, dynamic>;
    final Map<String, dynamic> en = arb('en');
    final Map<String, dynamic> ar = arb('ar');
    final List<String> keys = en.keys
        .where((String k) => k.startsWith('chat') || k.startsWith('blocked'))
        .toList();
    expect(keys.length, greaterThan(50));
    for (final String k in keys) {
      expect(ar[k], isA<String>(), reason: k);
      expect((ar[k] as String).isNotEmpty, isTrue, reason: k);
    }
    // Information only: chat never offers to pay through the app.
    final RegExp pay = RegExp(
      r'\b(checkout|wallet|pay now|card number:|payout)\b',
      caseSensitive: false,
    );
    for (final String k in keys) {
      expect(pay.hasMatch(en[k] as String), isFalse, reason: k);
    }
  });
}
