import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../preferences/preferences_provider.dart';

/// Runs [clear] (delete what Firestore saved on this phone) and remembers,
/// until it worked, that it still has to be done. So a crash or an error
/// during a sign-out never leaves the data behind: main() tries again
/// before the first read. Returns true when the data is gone.
Future<bool> clearLocalData(
  SharedPreferences prefs,
  Future<void> Function() clear, {
  Duration timeout = const Duration(seconds: 5),
}) async {
  try {
    await prefs.setBool(PrefKeys.cleanupPending, true);
    await clear().timeout(timeout);
    await prefs.remove(PrefKeys.cleanupPending);
    return true;
  } on Object catch (e) {
    if (kDebugMode) debugPrint('Bilmarra: local data not cleared: $e');
    return false;
  }
}

/// At start-up, before the first Firestore read: finishes a cleaning that
/// did not work.
Future<void> finishLocalCleanup(
  SharedPreferences prefs,
  Future<void> Function() clear,
) async {
  if (prefs.getBool(PrefKeys.cleanupPending) ?? false) {
    await clearLocalData(prefs, clear);
  }
}
