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
  Future<void>? _refreshing;
  bool _refreshed = false;
  bool _refused = false;

  String get collection => _refused ? public : _collection;

  static bool _isRefusal(FirebaseException e) => e.code == 'permission-denied';

  /// Runs a read. [read] must ask for [collection] each time it runs.
  Future<T> read<T>(Future<T> Function() read) async {
    try {
      return await read();
    } on FirebaseException catch (e) {
      final Future<void> Function()? refresh = _refreshToken;
      if (!_isRefusal(e) ||
          collection != exact ||
          _refreshed ||
          refresh == null) {
        rethrow;
      }
      try {
        await (_refreshing ??= refresh());
      } on Exception {
        // No new token (for example no connection): the refusal counts.
        throw e;
      } finally {
        _refreshed = true;
      }
      return read();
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
        if (collection != exact) rethrow;
        _refused = true;
        _onRefused?.call();
      }
      return read();
    }
  }
}
