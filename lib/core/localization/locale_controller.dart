import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../preferences/preferences_provider.dart';

/// Languages the app supports. Arabic is first: it is the launch default.
const List<Locale> kSupportedLocales = <Locale>[Locale('ar'), Locale('en')];

/// The language the user picked, or `null` if they have not picked one yet.
class LocaleController extends Notifier<Locale?> {
  @override
  Locale? build() {
    final String? code = ref
        .watch(sharedPreferencesProvider)
        .getString(PrefKeys.localeCode);
    if (code == null) return null;
    return kSupportedLocales.firstWhere(
      (Locale l) => l.languageCode == code,
      orElse: () => kSupportedLocales.first,
    );
  }

  Future<void> setLocale(Locale locale) async {
    state = locale;
    await ref
        .read(sharedPreferencesProvider)
        .setString(PrefKeys.localeCode, locale.languageCode);
  }
}

final localeControllerProvider = NotifierProvider<LocaleController, Locale?>(
  LocaleController.new,
);
