import 'dart:async';

import 'package:bilmarra/features/support/data/support_repository.dart';
import 'package:bilmarra/features/support/domain/support_request.dart';
import 'package:bilmarra/features/verification/data/identity_repository.dart';
import 'package:bilmarra/features/verification/domain/identity_check.dart';

// In-memory services for Phase 9 widget tests (test code, not shipped). The
// real rules are tested in functions/test/phase9.test.ts.

Stream<T> _live<T>(T Function() read, Stream<void> changes) =>
    Stream<T>.multi((MultiStreamController<T> c) {
      c.add(read());
      final StreamSubscription<void> sub = changes.listen((_) => c.add(read()));
      c.onCancel = sub.cancel;
    });

SupportRequest testQuestion({
  String id = 's1',
  SupportTopic topic = SupportTopic.other,
  SupportStatus status = SupportStatus.answered,
  int messages = 2,
}) => SupportRequest(
  id: id,
  topic: topic,
  status: status,
  updatedAt: DateTime(2026, 12, 14, 9),
  messageCount: messages,
);

class FakeSupport implements SupportRepository {
  FakeSupport([List<SupportRequest> requests = const <SupportRequest>[]])
    : _requests = <SupportRequest>[...requests];

  final List<SupportRequest> _requests;
  final StreamController<void> _changes = StreamController<void>.broadcast();
  final List<String> sent = <String>[];
  final List<SupportMessage> messages = <SupportMessage>[];
  SupportFailure? failNext;
  Completer<void>? gate;

  /// The next this many live reads fail.
  int streamErrors = 0;

  Stream<T> _read<T>(T Function() read) {
    if (streamErrors > 0) {
      streamErrors--;
      return Stream<T>.error(StateError('offline'));
    }
    return _live(read, _changes.stream);
  }

  @override
  Stream<List<SupportRequest>> watchMine(String uid) =>
      _read(() => List<SupportRequest>.of(_requests));

  @override
  Stream<SupportRequest?> watch(String id) => _read(
    () => _requests.where((SupportRequest r) => r.id == id).firstOrNull,
  );

  @override
  Stream<List<SupportMessage>> watchMessages(String id) =>
      _read(() => List<SupportMessage>.of(messages));

  Future<void> _write(String entry, String text) async {
    await gate?.future;
    final SupportFailure? f = failNext;
    if (f != null) {
      failNext = null;
      throw f;
    }
    sent.add(entry);
    messages.add(
      SupportMessage(
        id: 'm${messages.length}',
        fromTeam: false,
        text: text,
        createdAt: DateTime(2026, 12, 14, 10),
      ),
    );
    _changes.add(null);
  }

  @override
  Future<String> create(
    SupportTopic topic,
    String text, {
    String? orderId,
  }) async {
    await _write('${topic.name}|$text|$orderId', text);
    _requests.add(
      testQuestion(
        id: 'new',
        topic: topic,
        status: SupportStatus.waiting,
        messages: 1,
      ),
    );
    return 'new';
  }

  @override
  Future<void> reply(String id, String text) => _write('$id|$text', text);
}

class FakeIdentity implements IdentityRepository {
  FakeIdentity([this.check]);

  IdentityCheck? check;
  bool fail = false;
  final StreamController<void> _changes = StreamController<void>.broadcast();

  @override
  Stream<IdentityCheck?> watch(String uid) =>
      _live(() => check, _changes.stream);

  @override
  Future<void> request() async {
    if (fail) throw StateError('offline');
    check = const IdentityCheck(status: IdentityStatus.pending);
    _changes.add(null);
  }
}
