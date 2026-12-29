import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_providers.dart';
import '../data/admin_auth_repository.dart';
import '../data/admin_repository.dart';
import '../domain/admin_data.dart';
import '../domain/admin_failure.dart';
import '../domain/admin_query.dart';

final adminAuthRepositoryProvider = Provider<AdminAuthRepository>(
  (ref) => FirebaseAdminAuthRepository(ref.watch(firebaseAuthProvider)),
);

final adminRepositoryProvider = Provider<AdminRepository>(
  (ref) => FirebaseAdminRepository(
    ref.watch(functionsProvider),
    onSessionEnded: (AdminFailureCode code) {
      ref.read(signInNoticeProvider.notifier).show(code);
      unawaited(ref.read(adminAuthRepositoryProvider).signOut());
    },
  ),
);

/// The email of the signed-in admin, or null.
final adminSessionProvider = StreamProvider<String?>(
  (ref) => ref.watch(adminAuthRepositoryProvider).watchAdmin(),
);

/// Why the sign-in page is back (the server ended the session).
class SignInNotice extends Notifier<AdminFailureCode?> {
  @override
  AdminFailureCode? build() => null;

  void show(AdminFailureCode code) => state = code;

  void clear() => state = null;
}

final signInNoticeProvider = NotifierProvider<SignInNotice, AdminFailureCode?>(
  SignInNotice.new,
);

final adminOverviewProvider = FutureProvider.autoDispose.family<AdminData, int>(
  (ref, int days) {
    ref.watch(adminSessionProvider);
    return ref.watch(adminRepositoryProvider).overview(days);
  },
);

/// One page. Private pages are written in the log each time they load.
final adminPageProvider = FutureProvider.autoDispose
    .family<AdminData, AdminPageKey>((ref, AdminPageKey key) {
      ref.watch(adminSessionProvider);
      return ref.watch(adminRepositoryProvider).page(key);
    });

class AdminListState {
  const AdminListState({
    required this.rows,
    required this.names,
    this.next,
    this.loadingMore = false,
    this.moreFailed = false,
  });

  final List<AdminData> rows;

  /// Display names for the ids in [rows]; null: the account is deleted.
  final Map<String, Object?> names;
  final String? next;
  final bool loadingMore;
  final bool moreFailed;

  AdminListState copyWith({
    bool loadingMore = false,
    bool moreFailed = false,
  }) => AdminListState(
    rows: rows,
    names: names,
    next: next,
    loadingMore: loadingMore,
    moreFailed: moreFailed,
  );
}

class AdminListController extends AsyncNotifier<AdminListState> {
  AdminListController(this.query);

  final AdminQuery query;

  @override
  Future<AdminListState> build() async {
    ref.watch(adminSessionProvider);
    return _read(await ref.watch(adminRepositoryProvider).list(query));
  }

  static AdminListState _read(AdminData page, [AdminListState? before]) =>
      AdminListState(
        rows: <AdminData>[...?before?.rows, ...page.list('rows')],
        names: <String, Object?>{
          ...?before?.names,
          ...?page.child('names')?.json,
        },
        next: page.text('next'),
      );

  Future<void> loadMore() async {
    final AdminListState? now = state.value;
    if (now == null || now.next == null || now.loadingMore) return;
    state = AsyncData<AdminListState>(now.copyWith(loadingMore: true));
    AdminListState next;
    try {
      next = _read(
        await ref.read(adminRepositoryProvider).list(query, cursor: now.next),
        now,
      );
    } on AdminFailure {
      next = now.copyWith(moreFailed: true);
    }
    // The list may have been refreshed, or the page closed, meanwhile.
    if (ref.mounted && (state.value?.loadingMore ?? false)) {
      state = AsyncData<AdminListState>(next);
    }
  }
}

final adminListProvider = AsyncNotifierProvider.autoDispose
    .family<AdminListController, AdminListState, AdminQuery>(
      AdminListController.new,
    );
