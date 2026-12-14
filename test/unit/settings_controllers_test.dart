import 'package:bilmarra/core/localization/locale_controller.dart';
import 'package:bilmarra/core/preferences/preferences_provider.dart';
import 'package:bilmarra/core/theme/theme_mode_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ProviderContainer> containerWith(Map<String, Object> values) async {
  SharedPreferences.setMockInitialValues(values);
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  final ProviderContainer c = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  test('no saved language means not chosen yet', () async {
    final ProviderContainer c = await containerWith(<String, Object>{});
    expect(c.read(localeControllerProvider), isNull);
  });

  test('an unknown saved language falls back to Arabic', () async {
    final ProviderContainer c = await containerWith(<String, Object>{
      PrefKeys.localeCode: 'fr',
    });
    expect(c.read(localeControllerProvider), const Locale('ar'));
  });

  test('setLocale saves the choice', () async {
    final ProviderContainer c = await containerWith(<String, Object>{});
    await c
        .read(localeControllerProvider.notifier)
        .setLocale(const Locale('en'));
    expect(c.read(localeControllerProvider), const Locale('en'));
    expect(
      c.read(sharedPreferencesProvider).getString(PrefKeys.localeCode),
      'en',
    );
  });

  test('theme mode defaults to system and saves changes', () async {
    final ProviderContainer c = await containerWith(<String, Object>{});
    expect(c.read(themeModeControllerProvider), ThemeMode.system);
    await c
        .read(themeModeControllerProvider.notifier)
        .setThemeMode(ThemeMode.dark);
    expect(
      c.read(sharedPreferencesProvider).getString(PrefKeys.themeMode),
      'dark',
    );
  });
}
