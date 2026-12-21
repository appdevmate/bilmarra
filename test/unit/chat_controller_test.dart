import 'dart:async';
import 'dart:typed_data';

import 'package:bilmarra/core/config/clock_provider.dart';
import 'package:bilmarra/features/chat/application/chat_providers.dart';
import 'package:bilmarra/features/chat/domain/chat.dart';
import 'package:bilmarra/features/chat/domain/chat_failure.dart';
import 'package:bilmarra/features/profile/application/profile_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_chat.dart';

/// Phase 6 review round 1: the chat controller keeps every message when
/// the live window moves, recovers from a listener error, and sends photos
/// one at a time (one upload slot).
void main() {
  final DateTime now = DateTime(2026, 12, 14, 10);
  const String me = 'me';

  ChatMessage msg(int i) => ChatMessage(
    id: 'them_${i.toString().padLeft(3, '0')}',
    senderId: 'them',
    kind: MessageKind.text,
    text: 'm$i',
    createdAt: now.subtract(Duration(minutes: 1000 - i)),
  );

  late FakeChat chat;
  late ProviderContainer container;
  late ProviderSubscription<ChatState> sub;

  ProviderContainer make() {
    final ProviderContainer c = ProviderContainer(
      overrides: [
        chatRepositoryProvider.overrideWithValue(chat),
        chatCommandsProvider.overrideWithValue(chat),
        currentUidProvider.overrideWithValue(me),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    sub = c.listen(chatControllerProvider('r1'), (_, _) {});
    return c;
  }

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  List<String> texts() => <String>[
    for (final ChatMessage m
        in container.read(chatControllerProvider('r1')).messages)
      m.text ?? '',
  ];

  tearDown(() {
    sub.close();
    container.dispose();
  });

  test('no gap opens when a new message arrives after older pages', () async {
    chat = FakeChat(
      messages: <String, List<ChatMessage>>{
        'r1': <ChatMessage>[for (int i = 50; i < 100; i++) msg(i)],
      },
    );
    chat.olderPage = <ChatMessage>[for (int i = 0; i < 50; i++) msg(i)];
    container = make();
    await settle();
    await container.read(chatControllerProvider('r1').notifier).loadOlder();
    expect(texts(), hasLength(100));
    // Message 100 arrives: the live window drops message 50.
    chat.addMessage('r1', msg(100));
    await settle();
    final List<String> all = texts();
    expect(all, hasLength(101));
    expect(all, contains('m50'));
    expect(all.first, 'm0');
    expect(all.last, 'm100');
  });

  test('a message leaving the window while older loads is kept', () async {
    chat = FakeChat(
      messages: <String, List<ChatMessage>>{
        'r1': <ChatMessage>[for (int i = 50; i < 100; i++) msg(i)],
      },
    );
    chat.olderPage = <ChatMessage>[for (int i = 0; i < 50; i++) msg(i)];
    container = make();
    await settle();
    // Let the live listener settle before the page starts loading.
    await Future<void>.delayed(const Duration(milliseconds: 10));
    chat.olderGate = Completer<void>();
    final Future<void> loading = container
        .read(chatControllerProvider('r1').notifier)
        .loadOlder();
    chat.addMessage('r1', msg(100));
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(texts().last, 'm100'); // arrived while the page loads
    chat.olderGate!.complete();
    await loading;
    expect(texts(), hasLength(101));
    expect(texts(), contains('m50'));
  });

  test('a new window with nothing in common starts again', () async {
    chat = FakeChat(
      messages: <String, List<ChatMessage>>{
        'r1': <ChatMessage>[for (int i = 50; i < 100; i++) msg(i)],
      },
    );
    chat.olderPage = <ChatMessage>[for (int i = 0; i < 50; i++) msg(i)];
    container = make();
    await settle();
    await container.read(chatControllerProvider('r1').notifier).loadOlder();
    for (int i = 100; i < 160; i++) {
      chat.addMessage('r1', msg(i));
    }
    await settle();
    // Only the newest page; older ones load again on demand (no gap).
    expect(texts().first, 'm110');
    expect(container.read(chatControllerProvider('r1')).canLoadOlder, isTrue);
  });

  test('a page still loading for an old window is dropped', () async {
    chat = FakeChat(
      messages: <String, List<ChatMessage>>{
        'r1': <ChatMessage>[for (int i = 50; i < 100; i++) msg(i)],
      },
    );
    chat.olderPage = <ChatMessage>[for (int i = 0; i < 50; i++) msg(i)];
    container = make();
    await Future<void>.delayed(const Duration(milliseconds: 10));
    chat.olderGate = Completer<void>();
    final Future<void> loading = container
        .read(chatControllerProvider('r1').notifier)
        .loadOlder();
    for (int i = 100; i < 160; i++) {
      chat.addMessage('r1', msg(i));
    }
    await Future<void>.delayed(const Duration(milliseconds: 10));
    chat.olderGate!.complete();
    await loading;
    await settle();
    expect(texts().first, 'm110');
    expect(texts(), hasLength(50));
  });

  test('after a listener error, reload listens again', () async {
    chat = FakeChat(
      messages: <String, List<ChatMessage>>{
        'r1': <ChatMessage>[msg(1)],
      },
    )..failLatestOnce = true;
    container = make();
    await settle();
    expect(container.read(chatControllerProvider('r1')).live.hasError, isTrue);
    container.read(chatControllerProvider('r1').notifier).reload();
    await settle();
    await settle();
    final ChatState state = container.read(chatControllerProvider('r1'));
    expect(state.live.hasError, isFalse);
    expect(texts(), <String>['m1']);
  });

  test('photos go one at a time (one upload slot)', () async {
    chat = FakeChat(
      messages: <String, List<ChatMessage>>{'r1': <ChatMessage>[]},
    )..gate = Completer<void>();
    container = make();
    await settle();
    final ChatController c = container.read(
      chatControllerProvider('r1').notifier,
    );
    final Future<ChatFailure?> first = c.sendPhoto(Uint8List(4));
    await settle();
    expect(container.read(chatControllerProvider('r1')).sendingPhoto, isTrue);
    final ChatFailure? second = await c.sendPhoto(Uint8List(4));
    expect(second?.code, ChatFailureCode.photoBusy);
    chat.gate!.complete();
    expect(await first, isNull);
    expect(chat.sentIds, hasLength(1));
  });

  test('a failed photo cannot be retried while another photo sends', () async {
    chat = FakeChat(
      messages: <String, List<ChatMessage>>{'r1': <ChatMessage>[]},
    )..failNext = const ChatFailure(ChatFailureCode.network);
    container = make();
    await settle();
    final ChatController c = container.read(
      chatControllerProvider('r1').notifier,
    );
    await c.sendPhoto(Uint8List(4));
    final String failedId = container
        .read(chatControllerProvider('r1'))
        .messages
        .single
        .id;
    chat.gate = Completer<void>();
    final Future<ChatFailure?> other = c.sendPhoto(Uint8List(4));
    await settle();
    expect((await c.retry(failedId))?.code, ChatFailureCode.photoBusy);
    chat.gate!.complete();
    await other;
    expect(await c.retry(failedId), isNull);
    expect(chat.sentIds, hasLength(3));
    expect(chat.sentIds.first, chat.sentIds.last);
  });

  test('opening another chat never cancels a pending mark-read', () async {
    chat = FakeChat();
    container = make();
    final ChatActions actions = container.read(chatActionsProvider);
    actions.markReadSoon('r1');
    actions.markReadSoon('r2');
    await Future<void>.delayed(const Duration(milliseconds: 900));
    expect(chat.calls, containsAll(<String>['markRead:r1', 'markRead:r2']));
  });
}
