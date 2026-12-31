import 'dart:async';

import 'package:bilmarra/features/chat/domain/chat.dart';
import 'package:bilmarra/features/chat/domain/chat_failure.dart';
import 'package:bilmarra/features/chat/presentation/blocked_people_screen.dart';
import 'package:bilmarra/features/chat/presentation/chat_screen.dart';
import 'package:bilmarra/features/chat/presentation/chat_widgets.dart';
import 'package:bilmarra/features/requests/domain/item_request.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_chat.dart';
import '../helpers/fake_requests.dart';
import '../helpers/test_app.dart';

/// Phase 6: the chat screen (both sides, open and read-only), Share my
/// number, block, report, Blocked people, unread badges, Arabic RTL and
/// large text. Backend rules: functions/test/chat.test.ts.
void main() {
  const String me = 'test-user'; // the customer in testRequest()
  const String them = 'mariam'; // the traveler

  Conversation conv({
    bool open = true,
    Map<String, int> unread = const <String, int>{},
    Map<String, DateTime?> lastReadAt = const <String, DateTime?>{},
    Map<String, bool> phoneShared = const <String, bool>{},
  }) => Conversation(
    requestId: 'r1',
    participantIds: const <String>[me, them],
    isOpen: open,
    unread: unread,
    lastReadAt: lastReadAt,
    phoneShared: phoneShared,
  );

  ChatMessage m(
    String id,
    String sender,
    String text, {
    DateTime? at,
    MessageKind kind = MessageKind.text,
    bool deleted = false,
  }) => ChatMessage(
    id: id,
    senderId: sender,
    kind: kind,
    text: kind == MessageKind.phone ? null : text,
    deleted: deleted,
    createdAt: at ?? kTestNow.subtract(const Duration(minutes: 5)),
  );

  Future<FakeChat> open(
    WidgetTester tester, {
    Conversation? conversation,
    List<ChatMessage> messages = const <ChatMessage>[],
    RequestStatus status = RequestStatus.negotiating,
    Map<String, String> phones = const <String, String>{},
    ChatUnread unread = ChatUnread.none,
    String localeCode = 'en',
    String location = '/orders/requests/r1/chat',
    bool withRequest = true,
    bool withPhone = true,
    bool failLatest = false,
  }) async {
    final FakeChat chat = FakeChat(
      conversations: <String, Conversation>{'r1': conversation ?? conv()},
      messages: <String, List<ChatMessage>>{'r1': messages},
      sharedPhones: phones,
      unread: unread,
      clock: () => kTestNow,
    )..failLatestOnce = failLatest;
    await pumpBilmarraApp(
      tester,
      signedIn: true,
      withPhone: withPhone,
      localeCode: localeCode,
      chat: chat,
      requests: FakeRequestsRepository(
        requests: <ItemRequest>[
          if (withRequest)
            testRequest(
              status: status,
              agreed: status == RequestStatus.quoteAccepted ? 15 : null,
            ),
        ],
      ),
    );
    await passSplash(tester);
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(location);
    await tester.pumpAndSettle();
    return chat;
  }

  Future<void> menu(WidgetTester tester, String item) async {
    await tester.tap(find.byTooltip('Chat options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(item).last);
    await tester.pumpAndSettle();
  }

  testWidgets('empty chat: hello hint, safety note, input bar', (
    WidgetTester tester,
  ) async {
    await open(tester);
    expect(find.text('No messages yet'), findsOneWidget);
    expect(find.text('Say hello and agree the details.'), findsOneWidget);
    expect(
      find.textContaining('Bilmarra does not handle payments'),
      findsOneWidget,
    );
    expect(find.byType(ChatInputBar), findsOneWidget);
    // The other person's name and the item are in the title.
    expect(find.text('Mariam'), findsOneWidget);
    expect(find.text('Starbucks coffee'), findsOneWidget);
  });

  testWidgets('send a message: it shows at once, then as stored', (
    WidgetTester tester,
  ) async {
    final FakeChat chat = await open(tester);
    final Finder send = find.ancestor(
      of: find.byTooltip('Send'),
      matching: find.byType(IconButton),
    );
    expect(tester.widget<IconButton>(send).onPressed, isNull); // nothing typed
    await tester.enterText(find.byType(TextField), '  Large size please  ');
    await tester.pump();
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(chat.calls, contains('send:r1:text:Large size please'));
    expect(find.text('Large size please'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      isEmpty,
    );
  });

  testWidgets('my messages at the end side, theirs at the start side; "Seen"', (
    WidgetTester tester,
  ) async {
    await open(
      tester,
      messages: <ChatMessage>[
        m(
          'them_1',
          them,
          'Hi, which size?',
          at: kTestNow.subtract(const Duration(hours: 1)),
        ),
        m(
          '${me}_1',
          me,
          'Large',
          at: kTestNow.subtract(const Duration(minutes: 50)),
        ),
      ],
      conversation: conv(
        lastReadAt: <String, DateTime?>{
          them: kTestNow.subtract(const Duration(minutes: 10)),
        },
      ),
    );
    Align alignOf(String text) => tester.widget<Align>(
      find.ancestor(of: find.text(text), matching: find.byType(Align)).first,
    );
    expect(alignOf('Large').alignment, AlignmentDirectional.centerEnd);
    expect(
      alignOf('Hi, which size?').alignment,
      AlignmentDirectional.centerStart,
    );
    expect(find.textContaining('Seen'), findsOneWidget);
  });

  testWidgets('opening a chat with unread messages marks it read (once)', (
    WidgetTester tester,
  ) async {
    final FakeChat chat = await open(
      tester,
      messages: <ChatMessage>[m('them_1', them, 'Hello')],
      conversation: conv(unread: <String, int>{me: 1}),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(chat.calls.where((String c) => c == 'markRead:r1'), hasLength(1));
  });

  testWidgets('no read call when nothing is unread', (
    WidgetTester tester,
  ) async {
    final FakeChat chat = await open(
      tester,
      messages: <ChatMessage>[m('them_1', them, 'Hi')],
    );
    await tester.pump(const Duration(seconds: 1));
    expect(chat.calls.where((String c) => c.startsWith('markRead')), isEmpty);
  });

  testWidgets(
    'a refused message (contact details) is not kept; the text comes back',
    (WidgetTester tester) async {
      final FakeChat chat = await open(tester);
      chat.failNext = const ChatFailure(ChatFailureCode.contactInfo);
      await tester.enterText(find.byType(TextField), 'call 55512345');
      await tester.pump();
      await tester.tap(find.byTooltip('Send'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('No phone numbers, emails or links in chat'),
        findsOneWidget,
      );
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'call 55512345',
      );
      expect(find.text('Retry'), findsNothing);
    },
  );

  testWidgets('no connection: "Tap to retry" sends it again', (
    WidgetTester tester,
  ) async {
    final FakeChat chat = await open(tester);
    chat.failNext = const ChatFailure(ChatFailureCode.network);
    await tester.enterText(find.byType(TextField), 'Are you there?');
    await tester.pump();
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();
    expect(find.text('Not sent'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Retry'), findsNothing);
    expect(
      chat.calls.where((String c) => c == 'send:r1:text:Are you there?'),
      hasLength(2),
    );
    // The retry reuses the same id, so the backend stores it once.
    expect(chat.sentIds, hasLength(2));
    expect(chat.sentIds.first, chat.sentIds.last);
    expect(find.text('Are you there?'), findsOneWidget);
  });

  testWidgets('read-only chat: messages stay, no input bar, no Share', (
    WidgetTester tester,
  ) async {
    await open(
      tester,
      status: RequestStatus.cancelled,
      conversation: conv(open: false),
      messages: <ChatMessage>[m('them_1', them, 'Sorry, I cannot go')],
    );
    expect(find.text('Sorry, I cannot go'), findsOneWidget);
    expect(find.byType(ChatInputBar), findsNothing);
    expect(
      find.text('This request is closed. The chat is now read-only.'),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Chat options'));
    await tester.pumpAndSettle();
    expect(find.text('Share my number'), findsNothing);
    expect(find.text('Report this chat'), findsOneWidget);
  });

  testWidgets('6 months later the chat says that it was deleted (Phase 10)', (
    WidgetTester tester,
  ) async {
    await open(
      tester,
      status: RequestStatus.cancelled,
      conversation: const Conversation(
        requestId: 'r1',
        participantIds: <String>[me, them],
        isOpen: false,
        messagesRemoved: true,
      ),
    );
    expect(find.text('Messages deleted'), findsOneWidget);
    expect(find.textContaining('We delete chats 6 months'), findsOneWidget);
    expect(find.text('No messages yet'), findsNothing);
  });

  testWidgets('Share my number: only after agreement, with a confirm', (
    WidgetTester tester,
  ) async {
    final FakeChat chat = await open(
      tester,
      status: RequestStatus.quoteAccepted,
    );
    expect(
      find.textContaining('use Share my number in the menu'),
      findsOneWidget,
    );
    await menu(tester, 'Share my number');
    expect(find.text('Share your number?'), findsOneWidget);
    expect(find.textContaining('+97455512345'), findsOneWidget);
    expect(find.textContaining('Only Mariam will see it'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Share'));
    await tester.pumpAndSettle();
    expect(chat.calls, contains('sharePhone:r1'));
    expect(find.text('Your number is shared in this chat.'), findsOneWidget);
  });

  testWidgets('Share my number shows a progress bar while it runs', (
    WidgetTester tester,
  ) async {
    final FakeChat chat = await open(
      tester,
      status: RequestStatus.quoteAccepted,
    );
    chat.actionGate = Completer<void>();
    await menu(tester, 'Share my number');
    await tester.tap(find.widgetWithText(FilledButton, 'Share'));
    await tester.pump();
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    // The menu is off until it ends (no double share).
    expect(
      tester
          .widget<PopupMenuButton<Object?>>(
            find.byWidgetPredicate((Widget w) => w is PopupMenuButton),
          )
          .enabled,
      isFalse,
    );
    chat.actionGate!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.text('Your number is shared in this chat.'), findsOneWidget);
  });

  testWidgets('Share my number with no phone on the account: no dialog', (
    WidgetTester tester,
  ) async {
    final FakeChat chat = await open(
      tester,
      status: RequestStatus.quoteAccepted,
      withPhone: false,
    );
    await menu(tester, 'Share my number');
    expect(find.text('Share your number?'), findsNothing);
    expect(
      find.text('Add a phone number to your account first.'),
      findsOneWidget,
    );
    expect(chat.calls, isNot(contains('sharePhone:r1')));
  });

  testWidgets('the message list recovers after a connection error', (
    WidgetTester tester,
  ) async {
    await open(
      tester,
      failLatest: true,
      messages: <ChatMessage>[m('them_1', them, 'Still here')],
    );
    expect(find.text('Still here'), findsNothing);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Still here'), findsOneWidget);
  });

  testWidgets('a connection error after messages loaded shows a banner', (
    WidgetTester tester,
  ) async {
    final FakeChat chat = await open(
      tester,
      messages: <ChatMessage>[m('them_1', them, 'First')],
    );
    chat.breakLatest();
    await tester.pumpAndSettle();
    expect(find.text('First'), findsOneWidget); // old messages stay
    expect(
      find.text('Messages stopped updating. Check your connection.'),
      findsOneWidget,
    );
    chat.addMessage('r1', m('them_2', them, 'Second'));
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Second'), findsOneWidget);
    expect(
      find.text('Messages stopped updating. Check your connection.'),
      findsNothing,
    );
  });

  testWidgets('no Share my number before the fee is agreed', (
    WidgetTester tester,
  ) async {
    await open(tester);
    await tester.tap(find.byTooltip('Chat options'));
    await tester.pumpAndSettle();
    expect(find.text('Share my number'), findsNothing);
  });

  testWidgets(
    'their shared number: Call and Copy; older or stopped shows no number',
    (WidgetTester tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall call) async {
          if (call.method == 'Clipboard.setData') {
            copied =
                (call.arguments as Map<Object?, Object?>)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await open(
        tester,
        status: RequestStatus.quoteAccepted,
        conversation: conv(phoneShared: <String, bool>{them: true}),
        phones: <String, String>{'r1/$them': '+97433300001'},
        messages: <ChatMessage>[
          m(
            'them_old',
            them,
            '',
            kind: MessageKind.phone,
            at: kTestNow.subtract(const Duration(hours: 2)),
          ),
          m(
            'them_new',
            them,
            '',
            kind: MessageKind.phone,
            at: kTestNow.subtract(const Duration(hours: 1)),
          ),
        ],
      );
      expect(find.text('+97433300001'), findsOneWidget); // newest only
      expect(find.text('No longer shared.'), findsOneWidget);
      expect(find.text('Call'), findsOneWidget);
      await tester.tap(find.text('Copy'));
      await tester.pumpAndSettle();
      expect(copied, '+97433300001');
      expect(find.text('Number copied.'), findsOneWidget);
    },
  );

  testWidgets('my shared number: Stop sharing in the menu', (
    WidgetTester tester,
  ) async {
    final FakeChat chat = await open(
      tester,
      status: RequestStatus.quoteAccepted,
      conversation: conv(phoneShared: <String, bool>{me: true}),
      phones: <String, String>{'r1/$me': '+97455512345'},
      messages: <ChatMessage>[m('${me}_p', me, '', kind: MessageKind.phone)],
    );
    expect(find.text('You shared your number'), findsOneWidget);
    expect(find.text('Call'), findsNothing); // no calling yourself
    await menu(tester, 'Stop sharing my number');
    expect(chat.calls, contains('stopSharingPhone:r1'));
  });

  testWidgets('block: a clear dialog, then the call', (
    WidgetTester tester,
  ) async {
    final FakeChat chat = await open(tester);
    await menu(tester, 'Block');
    expect(find.text('Block Mariam?'), findsOneWidget);
    expect(
      find.textContaining('They are not told that you blocked them'),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Block'));
    await tester.pumpAndSettle();
    expect(chat.calls, contains('block:r1'));
    expect(find.text('Blocked. This chat is closed.'), findsOneWidget);
  });

  testWidgets('report: reason and note are sent; "already reported" shows', (
    WidgetTester tester,
  ) async {
    final FakeChat chat = await open(tester);
    await menu(tester, 'Report this chat');
    expect(
      find.textContaining('Our team will see the latest messages'),
      findsOneWidget,
    );
    await tester.tap(find.text('Looks like a scam').first);
    await tester.enterText(
      find.byType(TextField).last,
      'Asked me to pay first',
    );
    await tester.tap(find.text('Send report'));
    await tester.pumpAndSettle();
    expect(chat.calls, contains('report:r1:scam:Asked me to pay first'));

    chat.failNext = const ChatFailure(ChatFailureCode.alreadyReported);
    await menu(tester, 'Report this chat');
    await tester.tap(find.text('Looks like a scam').first);
    await tester.tap(find.text('Send report'));
    await tester.pumpAndSettle();
    expect(find.text('You already reported this chat.'), findsOneWidget);
  });

  testWidgets('traveler after agreement can send a receipt photo (menu)', (
    WidgetTester tester,
  ) async {
    // The signed-in user is the traveler of this request.
    final FakeChat chat = FakeChat(
      conversations: <String, Conversation>{
        'r1': const Conversation(
          requestId: 'r1',
          participantIds: <String>['sara', me],
          isOpen: true,
        ),
      },
      clock: () => kTestNow,
    );
    await pumpBilmarraApp(
      tester,
      signedIn: true,
      withPhone: true,
      chat: chat,
      requests: FakeRequestsRepository(
        requests: <ItemRequest>[
          testRequest(
            customer: 'sara',
            traveler: me,
            status: RequestStatus.quoteAccepted,
            agreed: 15,
          ),
        ],
      ),
    );
    await passSplash(tester);
    GoRouter.of(tester.element(find.byType(Scaffold).first))
        .go('/orders/requests/r1/chat');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add a photo'));
    await tester.pumpAndSettle();
    expect(find.text('Receipt photo'), findsOneWidget);
    await tester.tap(find.text('Receipt photo'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Hide card numbers and personal details before you send a receipt.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a stranger (no conversation) sees "not available"', (
    WidgetTester tester,
  ) async {
    await open(
      tester,
      location: '/orders/requests/nope/chat',
      withRequest: false,
    );
    expect(find.text('This chat is not available'), findsOneWidget);
  });

  testWidgets('Chat button on the request page shows unread; tab badge total', (
    WidgetTester tester,
  ) async {
    await open(
      tester,
      location: '/orders/requests/r1',
      unread: const ChatUnread(total: 12, byRequest: <String, int>{'r1': 3}),
    );
    expect(find.text('Chat (3 new)'), findsOneWidget);
    await tester.tap(find.byType(ChatButton));
    await tester.pumpAndSettle();
    expect(find.byType(ChatScreen), findsOneWidget);
    // The Orders tab shows the total (capped at 9+).
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go('/orders');
    await tester.pumpAndSettle();
    expect(find.text('9+'), findsOneWidget);
  });

  testWidgets('My requests rows show their unread count', (
    WidgetTester tester,
  ) async {
    await open(
      tester,
      location: '/orders',
      unread: const ChatUnread(total: 2, byRequest: <String, int>{'r1': 2}),
    );
    expect(find.text('2 new'), findsOneWidget);
  });

  testWidgets('deleted messages show a note, never old text', (
    WidgetTester tester,
  ) async {
    await open(
      tester,
      messages: <ChatMessage>[m('them_1', them, 'secret', deleted: true)],
    );
    expect(find.text('This message was deleted.'), findsOneWidget);
    expect(find.text('secret'), findsNothing);
  });

  testWidgets('older messages load on demand', (WidgetTester tester) async {
    final List<ChatMessage> fifty = <ChatMessage>[
      for (int i = 0; i < ChatLimits.pageSize; i++)
        m(
          'them_$i',
          them,
          'Message $i',
          at: kTestNow.subtract(Duration(minutes: 100 - i)),
        ),
    ];
    final FakeChat chat = await open(tester, messages: fifty);
    chat.olderPage = <ChatMessage>[
      m(
        'them_old',
        them,
        'The very first',
        at: kTestNow.subtract(const Duration(days: 1)),
      ),
    ];
    await tester.scrollUntilVisible(
      find.text('Load older messages'),
      500,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Load older messages'));
    await tester.pumpAndSettle();
    expect(chat.calls, contains('fetchOlder:r1'));
    await tester.scrollUntilVisible(
      find.text('The very first'),
      500,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Yesterday'), findsOneWidget);
  });

  testWidgets('Blocked people: list and unblock', (WidgetTester tester) async {
    final FakeChat chat = FakeChat(
      blocked: const <BlockedPerson>[
        BlockedPerson(blockId: '${me}_x', displayName: 'Khalid'),
      ],
      clock: () => kTestNow,
    );
    await pumpBilmarraApp(tester, signedIn: true, chat: chat);
    await passSplash(tester);
    GoRouter.of(tester.element(find.byType(Scaffold).first))
        .go('/profile/blocked');
    await tester.pumpAndSettle();
    expect(find.byType(BlockedPeopleScreen), findsOneWidget);
    expect(find.text('Khalid'), findsOneWidget);
    await tester.tap(find.text('Unblock'));
    await tester.pumpAndSettle();
    expect(find.text('Unblock Khalid?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Unblock'));
    await tester.pumpAndSettle();
    expect(chat.calls, contains('unblock:${me}_x'));
    expect(find.text('No one is blocked'), findsOneWidget);
  });

  group('Arabic and large text', () {
    testWidgets(
      'chat in Arabic is right-to-left; bubbles flip sides; 2x text fits',
      (WidgetTester tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await open(
          tester,
          localeCode: 'ar',
          status: RequestStatus.quoteAccepted,
          conversation: conv(phoneShared: <String, bool>{them: true}),
          phones: <String, String>{'r1/$them': '+97433300001'},
          messages: <ChatMessage>[
            m(
              'them_1',
              them,
              'هلا، أي مقاس؟',
              at: kTestNow.subtract(const Duration(hours: 1)),
            ),
            m(
              '${me}_1',
              me,
              'كبير لو سمحت',
              at: kTestNow.subtract(const Duration(minutes: 50)),
            ),
            m(
              'them_p',
              them,
              '',
              kind: MessageKind.phone,
              at: kTestNow.subtract(const Duration(minutes: 40)),
            ),
          ],
        );
        expect(
          Directionality.of(tester.element(find.byType(ChatScreen))),
          TextDirection.rtl,
        );
        expect(tester.takeException(), isNull);
        expect(
          find.descendant(
            of: find.byType(ChatScreen),
            matching: find.text('اليوم', skipOffstage: false),
          ),
          findsOneWidget,
        );
        expect(find.text('اتصال'), findsOneWidget);
        // The number reads left to right inside Arabic text.
        expect(
          Directionality.of(tester.element(find.text('+97433300001'))),
          TextDirection.ltr,
        );
        // Start/end: in RTL my bubble is on the left of the screen.
        await tester.scrollUntilVisible(
          find.text('هلا، أي مقاس؟'),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.ensureVisible(find.text('كبير لو سمحت'));
        await tester.pumpAndSettle();
        final double mine = tester.getCenter(find.text('كبير لو سمحت')).dx;
        final double theirs = tester.getCenter(find.text('هلا، أي مقاس؟')).dx;
        expect(mine, lessThan(theirs));
      },
    );

    testWidgets('read-only chat and block dialog in Arabic at 2x text', (
      WidgetTester tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await open(
        tester,
        localeCode: 'ar',
        conversation: conv(open: false),
        status: RequestStatus.cancelled,
      );
      expect(
        find.text('هالطلب مسكّر. المحادثة الحين للقراءة بس.'),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('خيارات المحادثة'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('حظر').last);
      await tester.pumpAndSettle();
      expect(find.text('تحظر Mariam؟'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
