import 'package:cloud_firestore/cloud_firestore.dart';

/// Which copy of the trips is read, and what happens when the server refuses
/// the exact one (owner decision D4, Phase 10).
///
/// `trips` needs a confirmed phone in the sign-in token. The token on this
/// phone can be older than the confirmation, for example when it was done on
/// another phone. So a refusal gets one new token, then the read runs again.
class TripSource {
  TripSource(this._collection, {this._refreshToken, this._onRefused});

  static const String exact = 'trips';
  static const String public = 'trips_public';

  final String _collection;
  final Future<void> Function()? _refreshToken;

  /// Called once, when [exact] stays refused with a new token.
  final void Function()? _onRefused;

  /// One new token for all reads that were refused at the same time.
  Future<bool>? _refreshing;

  /// A new token arrived. A read that started before gets one more try.
  bool _hasNewToken = false;
  bool _refused = false;

  String get collection => _refused ? public : _collection;

  static bool _isRefusal(FirebaseException e) => e.code == 'permission-denied';

  /// Runs a read. [read] must ask for [collection] each time it runs.
  Future<T> read<T>(Future<T> Function() read) async {
    final bool startedWithNewToken = _hasNewToken;
    try {
      return await read();
    } on FirebaseException catch (e) {
      if (!_isRefusal(e) || collection != exact || startedWithNewToken) {
        rethrow;
      }
      if (!_hasNewToken && !await (_refreshing ??= _refresh())) rethrow;
      return read();
    }
  }

  /// False when there is no new token, for example without a connection. The
  /// next refusal asks again.
  Future<bool> _refresh() async {
    try {
      final Future<void> Function()? refresh = _refreshToken;
      if (refresh == null) return false;
      await refresh();
      return _hasNewToken = true;
    } on Exception {
      return false;
    } finally {
      _refreshing = null;
    }
  }

  /// A list that the rules always allow with a confirmed phone. When it is
  /// still refused, the public copy is used for this session.
  Future<T> readList<T>(Future<T> Function() read) async {
    try {
      return await this.read(read);
    } on FirebaseException catch (e) {
      if (!_isRefusal(e)) rethrow;
      if (!_refused) {
        // Without a new token this can be a short problem: only an error, and
        // "Try again" asks for the exact times again.
        if (collection != exact || !_hasNewToken) rethrow;
        _refused = true;
        _onRefused?.call();
      }
      return read();
    }
  }
}
