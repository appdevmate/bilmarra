import 'dart:async';

import 'dart:io';

import 'package:bilmarra/core/errors/app_failure.dart';
import 'package:bilmarra/core/preferences/preferences_provider.dart';
import 'package:bilmarra/core/routing/app_routes.dart';
import 'package:bilmarra/core/routing/auth_redirect.dart';
import 'package:bilmarra/features/admin/domain/admin_command.dart';
import 'package:bilmarra/features/admin/domain/admin_failure.dart';
import 'package:bilmarra/features/authentication/application/auth_providers.dart';
import 'package:bilmarra/features/authentication/domain/auth_user.dart';
import 'package:bilmarra/features/profile/application/profile_providers.dart';
import 'package:bilmarra/features/profile/data/callable_errors.dart';
import 'package:bilmarra/features/profile/domain/profile_validators.dart';
import 'package:bilmarra/features/requests/domain/request_failure.dart';
import 'package:bilmarra/features/trips/application/trips_providers.dart';
import 'package:bilmarra/features/trips/data/my_trips_repository.dart';
import 'package:bilmarra/features/trips/data/trip_source.dart';
import 'package:bilmarra/features/trips/domain/trip.dart';
import 'package:bilmarra/features/trips/domain/trip_action_failure.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fakes.dart';
import '../helpers/trip_builders.dart';

const AuthUser _noPhone = AuthUser(
  uid: 'sara',
  email: 'sara@example.com',
  emailVerified: true,
);
const AuthUser _withPhone = AuthUser(
  uid: 'sara',
  email: 'sara@example.com',
  emailVerified: true,
  phoneNumber: '+97455512345',
);

FirebaseException _refused() =>
    FirebaseException(plugin: 'firestore', code: 'permission-denied');

void main() {
  group('exact trip times need a confirmed phone (D4)', () {
    late FakeAuthRepository auth;
    late FakeProfileRepository profiles;
    late ProviderContainer c;

    Future<void> start(AuthUser? user, {bool profile = true}) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      auth = FakeAuthRepository(signedIn: user);
      profiles = FakeProfileRepository();
      if (profile) profiles.addPublic(uid: 'sara', displayName: 'Sara');
      c = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(
            await SharedPreferences.getInstance(),
          ),
          authRepositoryProvider.overrideWithValue(auth),
          profileRepositoryProvider.overrideWithValue(profiles),
        ],
      );
      addTearDown(c.dispose);
      c.listen(tripsCollectionProvider, (_, _) {});
      await pumpEventQueue();
    }

    String source() => c.read(tripsCollectionProvider);

    test('guest, no phone, then the phone is added', () async {
      await start(null);
      expect(source(), TripSource.public);
      auth.emit(_noPhone);
      await pumpEventQueue();
      expect(source(), TripSource.public);
      auth.emit(_withPhone);
      await pumpEventQueue();
      expect(source(), TripSource.exact);
      auth.emit(null);
      await pumpEventQueue();
      expect(source(), TripSource.public);
    });

    test('a phone but no profile, or suspended: the public copy', () async {
      await start(_withPhone, profile: false);
      expect(source(), TripSource.public);
      await start(_withPhone);
      expect(source(), TripSource.exact);
      profiles.suspend('sara', 'scam');
      await pumpEventQueue();
      expect(source(), TripSource.public);
    });

    test('a refusal lasts until the account changes', () async {
      await start(_withPhone);
      c.read(exactTripsRefusedProvider.notifier).refused();
      expect(source(), TripSource.public);
      auth.emit(null);
      await pumpEventQueue();
      auth.emit(_withPhone);
      await pumpEventQueue();
      expect(source(), TripSource.exact);
    });

    test('the labels follow the data, not the sign-in', () async {
      await start(_withPhone);
      final Trip exact = buildTrip(now: DateTime(2027));
      expect(c.read(showsExactTimesProvider(exact)), isTrue);
      expect(
        c.read(
          showsExactTimesProvider(
            buildTrip(now: DateTime(2027), timesRounded: true),
          ),
        ),
        isFalse,
      );
      auth.emit(_noPhone);
      await pumpEventQueue();
      expect(c.read(showsExactTimesProvider(exact)), isFalse);
    });
  });

  group('TripSource', () {
    test('an old token: one new token for all reads, then it works', () async {
      int tokens = 0;
      bool fresh = false;
      bool refused = false;
      late final TripSource source;
      source = TripSource(
        TripSource.exact,
        refreshToken: () async {
          tokens++;
          await Future<void>.delayed(Duration.zero);
          fresh = true;
        },
        onRefused: () => refused = true,
      );
      Future<String> read() async {
        final String from = source.collection;
        await Future<void>.delayed(Duration.zero);
        if (!fresh) throw _refused();
        return from;
      }

      expect(
        await Future.wait(<Future<String>>[
          source.readList(read),
          source.readList(read),
          source.read(read),
        ]),
        <String>['trips', 'trips', 'trips'],
      );
      expect(tokens, 1);
      expect(refused, isFalse);
    });

    test('still refused: the public copy, told once, no more tokens', () async {
      int tokens = 0;
      int told = 0;
      late final TripSource source;
      source = TripSource(
        TripSource.exact,
        refreshToken: () async => tokens++,
        onRefused: () => told++,
      );
      Future<String> read() async {
        final String from = source.collection;
        await Future<void>.delayed(Duration.zero);
        if (from == TripSource.exact) throw _refused();
        return from;
      }

      expect(
        await Future.wait(<Future<String>>[
          source.readList(read),
          source.readList(read),
          source.readList(read),
        ]),
        everyElement('trips_public'),
      );
      expect((tokens, told), (1, 1));
      expect(source.collection, TripSource.public);
    });

    test(
      'a refusal that arrives after the new token gets one more try',
      () async {
        bool fresh = false;
        final Completer<void> late = Completer<void>();
        final TripSource source = TripSource(
          TripSource.exact,
          refreshToken: () async => fresh = true,
          onRefused: () => fail('the new token works'),
        );
        int slowTries = 0;
        Future<String> slow() async {
          if (slowTries++ > 0) return 'exact';
          await late.future;
          throw _refused();
        }

        Future<String> quick() async => fresh ? 'exact' : throw _refused();
        final Future<String> waiting = source.readList(slow);
        expect(await source.readList(quick), 'exact');
        late.complete();
        expect(await waiting, 'exact');
        expect(source.collection, TripSource.exact);
      },
    );

    test(
      'no connection for the token: an error now, exact times later',
      () async {
        bool online = false;
        final TripSource source = TripSource(
          TripSource.exact,
          refreshToken: () async =>
              online ? null : throw const AppFailure(AppFailureCode.network),
          onRefused: () => fail('only a short problem'),
        );
        Future<String> read() async => online ? 'exact' : throw _refused();
        await expectLater(
          source.readList(read),
          throwsA(isA<FirebaseException>()),
        );
        expect(source.collection, TripSource.exact);
        online = true;
        expect(await source.readList(read), 'exact');
      },
    );

    test(
      'a hidden trip is "not found", and never changes the source',
      () async {
        final TripSource source = TripSource(
          TripSource.exact,
          refreshToken: () async {},
          onRefused: () => fail('one hidden trip is not a refusal of all'),
        );
        Future<void> read() => throw _refused();
        await expectLater(source.read(read), throwsA(isA<FirebaseException>()));
        expect(source.collection, TripSource.exact);
      },
    );

    test('other errors and a failed token are passed on', () async {
      final TripSource source = TripSource(
        TripSource.exact,
        refreshToken: () async =>
            throw const AppFailure(AppFailureCode.network),
      );
      Future<void> offline() =>
          throw FirebaseException(plugin: 'firestore', code: 'unavailable');
      await expectLater(
        source.readList(offline),
        throwsA(
          isA<FirebaseException>().having(
            (FirebaseException e) => e.code,
            'code',
            'unavailable',
          ),
        ),
      );
      Future<void> read() => throw _refused();
      await expectLater(source.read(read), throwsA(isA<FirebaseException>()));
    });
  });

  group('a blocked phone or email (D3)', () {
    test('has its own neutral failure everywhere it can happen', () {
      expect(
        mapFunctionsError(
          FirebaseFunctionsException(
            code: 'permission-denied',
            message: 'account-blocked',
          ),
        ).code,
        AppFailureCode.blocked,
      );
      expect(
        mapFunctionsError(
          FirebaseFunctionsException(
            code: 'invalid-argument',
            message: 'text-not-allowed',
          ),
        ).code,
        AppFailureCode.textNotAllowed,
      );
      expect(
        mapTripCallableError('permission-denied', 'account-blocked').code,
        TripActionFailureCode.blocked,
      );
      expect(
        mapRequestCallableError('permission-denied', 'account-blocked').code,
        RequestFailureCode.blocked,
      );
    });

    test('help stays open without a profile, other pages do not', () {
      String? go(String path) =>
          authRedirect(SessionStatus.needsProfile, Uri.parse(path));
      expect(go(AppRoutes.help), isNull);
      expect(go(AppRoutes.helpNew), isNull);
      expect(go(AppRoutes.helpRequest('s1')), isNull);
      expect(go(AppRoutes.home), startsWith(AppRoutes.completeProfile));
      // Signed out, writing still needs an account.
      expect(
        authRedirect(SessionStatus.signedOut, Uri.parse(AppRoutes.helpNew)),
        startsWith(AppRoutes.signIn),
      );
    });

    test('the dashboard: what counts as a phone or an email', () {
      for (final String ok in <String>[
        '55123456',
        '5512 3456',
        '٥٥١٢٣٤٥٦',
        '+974 5512 3456',
        'a@b.com',
      ]) {
        expect(AdminRules.isContact(ok), isTrue, reason: ok);
      }
      for (final String bad in <String>['', '123', 'sara', '@sara', 'a@']) {
        expect(AdminRules.isContact(bad), isFalse, reason: bad);
      }
      expect(
        mapAdminError('not-found', 'block-not-found [404]').code,
        AdminFailureCode.noBlock,
      );
      expect(
        mapAdminError('failed-precondition', 'account-exists [400]').code,
        AdminFailureCode.accountExists,
      );
    });
  });

  test('a release build writes no errors to the phone log', () {
    final RegExp print = RegExp(r'\b(debugPrint|print|developer\.log)\(');
    for (final File f
        in Directory('lib')
            .listSync(recursive: true)
            .whereType<File>()
            .where((File f) => f.path.endsWith('.dart'))) {
      final List<String> lines = f.readAsLinesSync();
      for (final (int i, String line) in lines.indexed) {
        if (!print.hasMatch(line) || line.trimLeft().startsWith('//')) continue;
        final String before = '${i > 0 ? lines[i - 1] : ''}$line';
        expect(before, contains('kDebugMode'), reason: '${f.path}:${i + 1}');
      }
    }
  });

  group('names and bios', () {
    test('the same check as the server, before anything is sent', () {
      for (final String bad in <String>[
        '55512345',
        'www.shop.qa',
        'me @sara_qa',
        'my insta',
        'سناب عندي',
      ]) {
        expect(
          ProfileValidators.bio(bad),
          ProfileFieldError.contactInfo,
          reason: bad,
        );
      }
      expect(ProfileValidators.bio('I give instant replies'), isNull);
      expect(ProfileValidators.displayName('Installer Ali'), isNull);
    });

    test('a refused name or bio, and a suspension, have their own text', () {
      AppFailureCode code(String c, String m) =>
          mapFunctionsError(FirebaseFunctionsException(code: c, message: m))
              .code;
      expect(
        code('invalid-argument', 'invalid-bio'),
        AppFailureCode.contactInText,
      );
      expect(
        code('invalid-argument', 'contact-info'),
        AppFailureCode.contactInText,
      );
      expect(
        code('invalid-argument', 'invalid-displayName'),
        AppFailureCode.contactInText,
      );
      expect(
        code('permission-denied', 'account-suspended'),
        AppFailureCode.suspended,
      );
    });
  });
}
