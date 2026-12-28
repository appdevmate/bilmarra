import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Local device preferences (language, theme, onboarding seen).
///
/// Loaded once in `main()` and injected with `overrideWithValue`, so the rest
/// of the app can read it synchronously. Holds no personal or secret data.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError(
    'sharedPreferencesProvider must be overridden in main() or in tests.',
  ),
);

/// Keys used in [SharedPreferences].
abstract final class PrefKeys {
  static const String localeCode = 'locale_code';
  static const String themeMode = 'theme_mode';
  static const String onboardingSeen = 'onboarding_seen';

  /// Saved Firestore data must still be deleted (see clearLocalData).
  static const String cleanupPending = 'cleanup_pending';

  /// The user id that push is on for on this phone (see PushService). Only
  /// an id, never a name; removed when push is off.
  static const String pushFor = 'push_for';

  /// The app already asked about phone notifications once.
  static const String pushAsked = 'push_asked';
}
