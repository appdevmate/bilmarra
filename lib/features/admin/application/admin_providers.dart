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
      // An answer that comes after "Sign out" changes nothing.
      if (ref.read(adminSessionProvider).value == null) return;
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

/// Loads again for each new session. Without one, nothing is asked.
AdminRepository _signedIn(Ref ref) {
  final String? admin = ref.watch(
    adminSessionProvider.select((AsyncValue<String?> s) => s.value),
  );
  if (admin == null) throw const AdminFailure(AdminFailureCode.sessionEnded);
  return ref.watch(adminRepositoryProvider);
}

/// The text in the search field of the users. Only in memory, because it can
/// be an email or a phone number, and gone after signing out.
class AdminSearch extends Notifier<String?> {
  @override
  String? build() {
    ref.watch(adminSessionProvider.select((AsyncValue<String?> s) => s.value));
    return null;
  }

  void set(String? text) => state = text;
}

final adminSearchProvider = NotifierProvider<AdminSearch, String?>(
  AdminSearch.new,
);

/// The addresses seen, for the Back button. Going back removes the last one.
class AdminHistory extends Notifier<List<String>> {
  @override
  List<String> build() {
    ref.watch(adminSessionProvider.select((AsyncValue<String?> s) => s.value));
    return const <String>[];
  }

  static const int _max = 50;

  void visited(String address) {
    final int n = state.length;
    if (n > 0 && state.last == address) return;
    state = n > 1 && state[n - 2] == address
        ? state.sublist(0, n - 1)
        : <String>[...state.skip(n >= _max ? 1 : 0), address];
  }

  /// Where Back goes from [address]; null: nothing before it.
  String? before(String address) {
    final int i = state.lastIndexOf(address);
    return i > 0 ? state[i - 1] : null;
  }
}

final adminHistoryProvider = NotifierProvider<AdminHistory, List<String>>(
  AdminHistory.new,
);

final adminOverviewProvider = FutureProvider.autoDispose.family<AdminData, int>(
  (ref, int days) => _signedIn(ref).overview(days),
);

/// One page. Private pages are written in the log each time they load.
final adminPageProvider = FutureProvider.autoDispose
    .family<AdminData, AdminPageKey>(
      (ref, AdminPageKey key) => _signedIn(ref).page(key),
    );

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
    final AdminRepository repository = _signedIn(ref);
    // Each search is written in the log: coming back from a person does not
    // search again.
    if (query.search != null) _keep();
    return _read(await repository.list(query));
  }

  /// Back from a detail page: the list is still there. A decision reloads
  /// every list (`reloadAll`).
  void _keep() {
    final void Function() close = ref.keepAlive().close;
    final Timer timer = Timer(const Duration(minutes: 5), close);
    ref.onDispose(timer.cancel);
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
      // The loaded pages are not lost (BLM-T-0103).
      if (now.rows.length < next.rows.length) _keep();
      state = AsyncData<AdminListState>(next);
    }
  }
}

final adminListProvider = AsyncNotifierProvider.autoDispose
    .family<AdminListController, AdminListState, AdminQuery>(
      AdminListController.new,
    );
