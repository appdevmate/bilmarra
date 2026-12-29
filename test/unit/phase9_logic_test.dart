import 'dart:io';

import 'package:bilmarra/core/localization/generated/app_localizations.dart';
import 'package:bilmarra/core/routing/app_routes.dart';
import 'package:bilmarra/core/routing/auth_redirect.dart';
import 'package:bilmarra/features/notifications/domain/app_notification.dart';
import 'package:bilmarra/features/profile/application/session_status.dart';
import 'package:bilmarra/features/profile/domain/user_profile.dart';
import 'package:bilmarra/features/requests/domain/request_failure.dart';
import 'package:bilmarra/features/support/domain/support_request.dart';
import 'package:bilmarra/features/support/presentation/help_screen.dart';
import 'package:bilmarra/features/trips/data/my_trips_repository.dart';
import 'package:bilmarra/features/trips/domain/trip_action_failure.dart';
import 'package:bilmarra/features/verification/domain/identity_check.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';

/// Phase 9 rules without a screen.
void main() {
  final String config = File('functions/src/config.ts').readAsStringSync();

  Set<String> list(String name) => RegExp('"(\\w+)"')
      .allMatches(
        RegExp(
          'export const $name = \\[(.*?)\\]',
          dotAll: true,
        ).firstMatch(config)!.group(1)!,
      )
      .map((RegExpMatch m) => m.group(1)!)
      .toSet();

  test('topics and limits are those of the backend', () {
    expect(
      SupportTopic.values.map((SupportTopic t) => t.name).toSet(),
      list('SUPPORT_TOPICS'),
    );
    expect(
      config,
      contains(
        'SUPPORT_LIMITS = { textMin: ${SupportRules.textMin}, '
        'textMax: ${SupportRules.textMax}, maxOpen: ${SupportRules.maxOpen}, '
        'maxMessages: ${SupportRules.maxMessages} }',
      ),
    );
  });

  for (final String language in <String>['en', 'ar']) {
    final AppLocalizations l10n = lookupAppLocalizations(Locale(language));
    test('every reason and topic has its own text ($language)', () {
      for (final String r in list('SUSPEND_REASONS')..remove('other')) {
        expect(l10n.suspendedReason(r), isNot(l10n.suspendedReason('other')));
      }
      for (final String r in list('IDENTITY_REJECT_REASONS')..remove('other')) {
        expect(l10n.identityRejected(r), isNot(l10n.identityRejected('other')));
      }
      expect(
        SupportTopic.values.map((t) => l10n.helpTopicName(t.name)).toSet(),
        hasLength(SupportTopic.values.length),
      );
    });
    test('12 different questions with answers ($language)', () {
      final List<(String, String)> all = HelpScreen.questions(l10n);
      expect(all.map((q) => q.$1).toSet(), hasLength(12));
      expect(all.map((q) => q.$2).toSet(), hasLength(12));
    });
  }

  test('text length: trimmed; a reply can be short', () {
    expect(SupportRules.validText('   short   '), isFalse);
    expect(SupportRules.validText('x' * 10), isTrue);
    expect(SupportRules.validText('x' * 1001), isFalse);
    expect(SupportRules.validText('ok', reply: true), isTrue);
    expect(SupportRules.validText('  ', reply: true), isFalse);
  });

  test('backend errors become clear messages', () {
    SupportFailureCode code(String c, [String? m]) =>
        mapSupportError(c, m).code;
    expect(
      code('resource-exhausted', 'support-open-limit'),
      SupportFailureCode.openLimit,
    );
    expect(
      code('resource-exhausted', 'support-messages-limit'),
      SupportFailureCode.full,
    );
    expect(
      code('resource-exhausted', 'rate-limited'),
      SupportFailureCode.rateLimited,
    );
    expect(
      code('failed-precondition', 'support-closed'),
      SupportFailureCode.closed,
    );
    expect(code('unavailable'), SupportFailureCode.network);
    expect(code('internal'), SupportFailureCode.unknown);
    expect(
      mapRequestCallableError('invalid-argument', 'item-not-allowed').code,
      RequestFailureCode.itemNotAllowed,
    );
    final TripActionFailure trip = mapTripCallableError(
      'invalid-argument',
      'item-not-allowed',
    );
    expect(trip.code, TripActionFailureCode.itemNotAllowed);
    expect(trip.detail, isNull);
  });

  test('the suspension reason is read from the private profile only', () {
    PrivateProfile read(Object? s) =>
        PrivateProfile.fromJson(<String, Object?>{'suspension': s});
    expect(read(null).suspensionReason, isNull);
    expect(read(<String, Object?>{'reason': 'scam'}).suspensionReason, 'scam');
    expect(read(<String, Object?>{'reason': 5}).suspensionReason, 'other');
  });

  test('unknown identity states read as no check', () {
    expect(IdentityCheck.fromJson(null), isNull);
    expect(
      IdentityCheck.fromJson(<String, dynamic>{'status': 'strange'}),
      isNull,
    );
  });

  test('help is public, writing is not; links come back after sign-in', () {
    const String question = '/profile/help/requests/abc';
    expect(AppRoutes.isProtected(AppRoutes.help), isFalse);
    expect(AppRoutes.isProtected(AppRoutes.helpNew), isTrue);
    expect(AppRoutes.isProtected(question), isTrue);
    expect(AppRoutes.safeReturnPath(question), question);
    expect(AppRoutes.safeReturnPath('$question/x'), isNull);
    expect(AppRoutes.helpNewAbout(orderId: 'o1'), '/profile/help/new?order=o1');
    expect(
      authRedirect(SessionStatus.signedOut, Uri.parse(question)),
      startsWith('/sign-in?from='),
    );
    expect(
      authRedirect(SessionStatus.signedOut, Uri.parse(AppRoutes.help)),
      isNull,
    );
  });

  test('taps on the new entries open the right page', () {
    AppNotification entry(NotificationType t) => AppNotification(
      id: 'n',
      type: t,
      createdAt: DateTime(2026),
      tripId: t == NotificationType.tripRemoved ? 't1' : null,
      supportId: t == NotificationType.supportReply ? 's1' : null,
    );
    expect(entry(NotificationType.tripRemoved).route, '/trips/t1');
    expect(
      entry(NotificationType.supportReply).route,
      '/profile/help/requests/s1',
    );
    expect(entry(NotificationType.identityResult).route, AppRoutes.account);
  });

  test('the phone app never contains the dashboard', () {
    for (final FileSystemEntity f in Directory(
      'lib',
    ).listSync(recursive: true)) {
      final String path = f.path.replaceAll(r'\', '/');
      if (f is! File || !path.endsWith('.dart')) continue;
      if (path.startsWith('lib/features/admin/') ||
          path == 'lib/main_admin.dart') {
        continue;
      }
      // Also an import like '../admin/...'.
      for (final RegExpMatch m in RegExp(
        r"^(?:import|export) '([^']+)'",
        multiLine: true,
      ).allMatches(f.readAsStringSync())) {
        final Uri target = Uri.parse(path).resolve(m[1]!);
        expect('$target', isNot(contains('features/admin/')), reason: path);
        expect('$target', isNot(endsWith('main_admin.dart')), reason: path);
      }
    }
  });
}
