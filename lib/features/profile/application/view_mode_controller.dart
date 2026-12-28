import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/preferences/preferences_provider.dart';

/// Customer or traveler view. A display choice on this device only, not a
/// security role (SPEC 4): one account can do both.
enum ViewMode { customer, traveler }

class ViewModeController extends Notifier<ViewMode> {
  static const String prefKey = 'view_mode';

  @override
  ViewMode build() {
    final String? stored = ref
        .watch(sharedPreferencesProvider)
        .getString(prefKey);
    return ViewMode.values.asNameMap()[stored] ?? ViewMode.customer;
  }

  Future<void> setMode(ViewMode mode) async {
    state = mode;
    await ref.read(sharedPreferencesProvider).setString(prefKey, mode.name);
  }

  /// Forgets the choice (sign-out), so the next account on this phone starts
  /// as a customer.
  Future<void> reset() async {
    state = ViewMode.customer;
    await ref.read(sharedPreferencesProvider).remove(prefKey);
  }
}

final viewModeControllerProvider =
    NotifierProvider<ViewModeController, ViewMode>(ViewModeController.new);
