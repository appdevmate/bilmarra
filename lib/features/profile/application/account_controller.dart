import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/preferences/preferences_provider.dart';
import '../../authentication/application/auth_providers.dart';
import '../../authentication/data/auth_repository.dart';
import '../../authentication/domain/auth_user.dart';
import 'profile_providers.dart';
import 'view_mode_controller.dart';

/// True while the account is being deleted. The session status reports
/// "loading" meanwhile, so the router does not react to the profile
/// disappearing half-way (it would open "complete profile").
class AccountDeletionInProgress extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool value) => state = value;
}

final accountDeletionInProgressProvider =
    NotifierProvider<AccountDeletionInProgress, bool>(
      AccountDeletionInProgress.new,
    );

/// Account actions that outlive a screen (the provider's ref stays valid
/// when the widget that started the action is gone).
class AccountController {
  AccountController(this._ref);

  final Ref _ref;

  /// Deletes the account on the backend, clears this user's device data
  /// (view mode) and signs out. Language and theme are device settings and
  /// stay. Throws AppFailure (for example "sign in again first").
  Future<void> deleteAccount() async {
    final AccountDeletionInProgress flag = _ref.read(
      accountDeletionInProgressProvider.notifier,
    );
    flag.set(true);
    try {
      await _ref.read(profileRepositoryProvider).deleteMyAccount();
      await _ref
          .read(sharedPreferencesProvider)
          .remove(ViewModeController.prefKey);
      _ref.invalidate(viewModeControllerProvider);
      final AuthRepository auth = _ref.read(authRepositoryProvider);
      await _ref.read(signOutControllerProvider).signOut();
      // Keep the flag until the app has seen the sign-out, so the router
      // never sees "signed in without a profile" in between.
      await auth
          .authStateChanges()
          .firstWhere((AuthUser? u) => u == null)
          .timeout(const Duration(seconds: 5), onTimeout: () => null);
    } finally {
      flag.set(false);
    }
  }

  /// Re-computes the verification level after an email or phone change.
  /// Best effort: the account screen also offers a manual "update" button.
  Future<void> refreshVerificationQuietly() async {
    if (_ref.read(sessionStatusProvider) != SessionStatus.ready) return;
    try {
      await _ref.read(profileRepositoryProvider).refreshVerification();
    } on Exception {
      // Ignored on purpose (see above).
    }
  }
}

final accountControllerProvider = Provider<AccountController>(
  AccountController.new,
);
