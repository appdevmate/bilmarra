import 'package:bilmarra/core/localization/generated/app_localizations.dart';
import 'package:bilmarra/features/authentication/domain/auth_failure.dart';
import 'package:bilmarra/features/authentication/domain/auth_validators.dart';
import 'package:bilmarra/features/authentication/presentation/auth_messages.dart';
import 'package:bilmarra/features/profile/domain/profile_validators.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final String lang in <String>['en', 'ar']) {
    final AppLocalizations l10n = lookupAppLocalizations(Locale(lang));

    test('[$lang] every sign-in error has its own message', () {
      final Set<String> seen = <String>{};
      for (final AuthFailureCode code in AuthFailureCode.values) {
        final String m = l10n.authFailure(code);
        expect(m.trim(), isNotEmpty, reason: '$code');
        if (code != AuthFailureCode.unknown) {
          expect(seen.add(m), isTrue, reason: 'duplicate text for $code');
        }
      }
    });

    test('[$lang] every form error has a message', () {
      for (final AuthFieldError e in AuthFieldError.values) {
        expect(l10n.authField(e)?.trim(), isNotEmpty, reason: '$e');
      }
      expect(l10n.authField(null), isNull);
      for (final ProfileFieldError e in ProfileFieldError.values) {
        expect(l10n.profileField(e, max: 50)?.trim(), isNotEmpty, reason: '$e');
      }
    });
  }
}
