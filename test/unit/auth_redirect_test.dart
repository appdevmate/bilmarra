import 'package:bilmarra/core/routing/app_routes.dart';
import 'package:bilmarra/core/routing/auth_redirect.dart';
import 'package:bilmarra/features/profile/application/profile_providers.dart';
import 'package:flutter_test/flutter_test.dart';

String? go(SessionStatus s, String location, {bool verify = false}) =>
    authRedirect(s, Uri.parse(location), needsEmailVerification: verify);

void main() {
  group('signed out', () {
    test('can browse public tabs', () {
      for (final String p in <String>[
        AppRoutes.home,
        AppRoutes.trips,
        AppRoutes.profile,
      ]) {
        expect(go(SessionStatus.signedOut, p), isNull, reason: p);
      }
    });

    test('protected routes go to sign-in and remember where', () {
      for (final String p in AppRoutes.protected) {
        expect(
          go(SessionStatus.signedOut, p),
          '/sign-in?from=${Uri.encodeQueryComponent(p)}',
        );
      }
    });

    test('sign-in screens and policies stay open', () {
      for (final String p in AppRoutes.signInFlow) {
        expect(go(SessionStatus.signedOut, p), isNull, reason: p);
      }
      expect(go(SessionStatus.signedOut, '/policy/terms'), isNull);
    });

    test('profile setup screens need an account', () {
      expect(
        go(SessionStatus.signedOut, AppRoutes.completeProfile),
        AppRoutes.signIn,
      );
      expect(
        go(SessionStatus.signedOut, AppRoutes.verifyEmail),
        AppRoutes.signIn,
      );
    });
  });

  group('signed in without a profile', () {
    test('must complete the profile first, keeping the return path', () {
      expect(
        go(SessionStatus.needsProfile, AppRoutes.home),
        '/complete-profile?from=%2Fhome',
      );
      expect(
        go(SessionStatus.needsProfile, '/sign-in/email?from=/orders'),
        '/complete-profile?from=%2Forders',
      );
    });

    test('email sign-ups see verify-email first', () {
      expect(
        go(
          SessionStatus.needsProfile,
          '/sign-in/email?from=/post-trip',
          verify: true,
        ),
        '/verify-email?from=%2Fpost-trip',
      );
    });

    test('no loop on the setup screens and policies', () {
      expect(go(SessionStatus.needsProfile, AppRoutes.completeProfile), isNull);
      expect(
        go(SessionStatus.needsProfile, AppRoutes.verifyEmail, verify: true),
        isNull,
      );
      expect(go(SessionStatus.needsProfile, '/policy/privacy'), isNull);
    });
  });

  group('ready', () {
    test('leaves sign-in to the return path, or home', () {
      expect(
        go(SessionStatus.ready, '/sign-in?from=/orders'),
        AppRoutes.orders,
      );
      expect(go(SessionStatus.ready, AppRoutes.signIn), AppRoutes.home);
      expect(
        go(SessionStatus.ready, '/complete-profile?from=/profile/account'),
        AppRoutes.account,
      );
    });

    test('ignores unknown or outside return paths', () {
      for (final String bad in <String>[
        'https://evil.example',
        '//evil.example/home',
        '/admin',
        'javascript:alert(1)',
      ]) {
        expect(
          go(
            SessionStatus.ready,
            '/sign-in?from=${Uri.encodeQueryComponent(bad)}',
          ),
          AppRoutes.home,
          reason: bad,
        );
      }
    });

    test('protected routes open', () {
      for (final String p in AppRoutes.protected) {
        expect(go(SessionStatus.ready, p), isNull, reason: p);
      }
    });
  });

  test('nothing moves while loading', () {
    expect(go(SessionStatus.loading, AppRoutes.orders), isNull);
    expect(go(SessionStatus.loading, AppRoutes.signIn), isNull);
  });

  test('profile unavailable: protected routes go home, others stay', () {
    for (final String p in AppRoutes.protected) {
      expect(go(SessionStatus.unavailable, p), AppRoutes.home, reason: p);
    }
    expect(go(SessionStatus.unavailable, AppRoutes.home), isNull);
    expect(go(SessionStatus.unavailable, AppRoutes.signIn), isNull);
  });

  test('the return path keeps its search query', () {
    final String trips = AppRoutes.tripsFiltered(query: 'Lusail');
    expect(AppRoutes.safeReturnPath(trips), trips);
    expect(
      go(SessionStatus.ready, AppRoutes.withFrom(AppRoutes.signIn, trips)),
      trips,
    );
  });
}
