import 'package:bilmarra/core/errors/app_failure.dart';
import 'package:bilmarra/features/authentication/presentation/phone_auth_screen.dart';
import 'package:bilmarra/features/authentication/presentation/sign_in_screen.dart';
import 'package:bilmarra/features/authentication/presentation/verify_email_screen.dart';
import 'package:bilmarra/features/home/presentation/home_screen.dart';
import 'package:bilmarra/features/profile/domain/qatar_area.dart';
import 'package:bilmarra/features/profile/presentation/complete_profile_screen.dart';
import 'package:bilmarra/features/trips/presentation/post_trip_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/test_app.dart';

Future<void> tapText(WidgetTester tester, String text) async {
  if (find.text(text).evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      find.text(text),
      200,
      scrollable: find.byType(Scrollable).last,
    );
  }
  await tester.ensureVisible(find.text(text).last);
  await tester.pumpAndSettle();
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

Future<void> fillProfile(
  WidgetTester tester, {
  String name = 'Sara Al-Kuwari',
}) async {
  await tester.enterText(find.byType(TextFormField).first, name);
  await tester.tap(find.byType(DropdownButtonFormField<QatarArea>));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Al Wakrah').last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('complete profile: fields scrolled away are checked too', (
    WidgetTester tester,
  ) async {
    final FakeAuthRepository auth = FakeAuthRepository(signedIn: kTestUser);
    final FakeProfileRepository profiles = FakeProfileRepository()
      ..currentUid = kTestUser.uid;
    await pumpBilmarraApp(
      tester,
      auth: auth,
      profiles: profiles,
      size: const Size(1080, 1400),
    );
    await passSplash(tester);
    expect(find.byType(CompleteProfileScreen), findsOneWidget);
    await tapText(tester, 'I am 18 years old or older.');
    await tapText(
      tester,
      'I accept the Terms of Service, Privacy Policy and Community Guidelines.',
    );
    await tapText(tester, 'Save and continue');
    expect(tester.takeException(), isNull);
    expect(profiles.calls, isNot(contains('createProfile')));
    expect(find.text('Required'), findsNWidgets(2));
  });

  group('invite code while making the profile', () {
    Future<FakeProfileRepository> make(
      WidgetTester tester,
      String code, {
      String localeCode = 'en',
    }) async {
      final FakeProfileRepository profiles = FakeProfileRepository()
        ..currentUid = kTestUser.uid;
      await pumpBilmarraApp(
        tester,
        auth: FakeAuthRepository(signedIn: kTestUser),
        profiles: profiles,
        localeCode: localeCode,
      );
      await passSplash(tester);
      if (localeCode != 'en') return profiles;
      await fillProfile(tester);
      await tester.enterText(find.byType(TextFormField).last, code);
      await tapText(tester, 'I am 18 years old or older.');
      await tapText(
        tester,
        'I accept the Terms of Service, Privacy Policy and Community '
        'Guidelines.',
      );
      await tapText(tester, 'Save and continue');
      return profiles;
    }

    testWidgets('empty: no code is sent', (WidgetTester tester) async {
      final FakeProfileRepository p = await make(tester, '');
      expect(p.lastCreated!.inviteCode, isNull);
      expect(find.byType(CompleteProfileScreen), findsNothing);
    });

    testWidgets('typed with a dash: sent clean', (WidgetTester tester) async {
      final FakeProfileRepository p = await make(tester, 'abcd-2345');
      expect(p.lastCreated!.inviteCode, 'ABCD2345');
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('too short: the field says so, nothing is sent', (
      WidgetTester tester,
    ) async {
      final FakeProfileRepository p = await make(tester, 'abc');
      expect(p.calls, isNot(contains('createProfile')));
      expect(find.byType(CompleteProfileScreen), findsOneWidget);
    });

    testWidgets('unknown: the profile is made, the next page says it', (
      WidgetTester tester,
    ) async {
      final FakeProfileRepository p = await make(tester, 'ZZZZ2222');
      expect(p.calls, contains('createProfile'));
      expect(find.byType(CompleteProfileScreen), findsNothing);
      expect(find.byType(SnackBar), findsOneWidget);
    });

    testWidgets('the error in Arabic at 200 % text', (
      WidgetTester tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await make(tester, '', localeCode: 'ar');
      final Finder field = find.byType(TextFormField).last;
      await tester.ensureVisible(field);
      await tester.enterText(field, 'abc');
      await tester.pumpAndSettle();
      final Finder save = find.byType(FilledButton).last;
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(tester.state<FormFieldState<String>>(field).hasError, isTrue);
    });
  });

  testWidgets('guests browse freely; protected tabs ask to sign in', (
    WidgetTester tester,
  ) async {
    await pumpBilmarraApp(tester);
    await passSplash(tester);
    expect(find.byType(HomeScreen), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Post trip'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(find.byType(PostTripScreen), findsNothing);
    expect(find.textContaining('Test mode'), findsOneWidget);

    await tapText(tester, 'Browse without an account');
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets(
    'email sign-up: verify later, complete profile, return to where the user was',
    (WidgetTester tester) async {
      final FakeAuthRepository auth = FakeAuthRepository();
      final FakeProfileRepository profiles = FakeProfileRepository()
        ..currentUid = 'uid-new@example.com';
      await pumpBilmarraApp(tester, auth: auth, profiles: profiles);
      await passSplash(tester);

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Post trip'),
        ),
      );
      await tester.pumpAndSettle();
      await tapText(tester, 'Continue with email');
      await tapText(tester, 'Create account');

      // Form validation first.
      await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
      await tester.pumpAndSettle();
      expect(find.text('Required'), findsNWidgets(2));

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'new@example.com',
      );
      await tester.enterText(find.byType(TextFormField).at(1), 'short');
      await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
      await tester.pumpAndSettle();
      expect(
        find.text('At least 8 characters, with a letter and a number.'),
        findsWidgets,
      );

      await tester.enterText(find.byType(TextFormField).at(1), 'goodpass1');
      await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
      await tester.pumpAndSettle();
      expect(auth.calls, contains('signUpWithEmail'));
      expect(find.byType(VerifyEmailScreen), findsOneWidget);

      await tapText(tester, 'Later');
      expect(find.byType(CompleteProfileScreen), findsOneWidget);

      // 18+ and policies are required.
      await fillProfile(tester);
      await tapText(tester, 'Save and continue');
      expect(
        find.text('You must be 18 or older to use Bilmarra.'),
        findsOneWidget,
      );
      expect(find.text('Please accept to continue.'), findsOneWidget);
      expect(profiles.calls, isNot(contains('createProfile')));

      await tapText(tester, 'I am 18 years old or older.');
      await tapText(
        tester,
        'I accept the Terms of Service, Privacy Policy and Community Guidelines.',
      );
      await tapText(tester, 'Save and continue');

      expect(profiles.lastCreated!.displayName, 'Sara Al-Kuwari');
      expect(profiles.lastCreated!.city, QatarArea.alWakrah);
      expect(profiles.lastCreated!.acceptedPolicies.keys, <String>[
        'terms',
        'privacy',
        'guidelines',
      ]);
      expect(find.byType(PostTripScreen), findsOneWidget);
    },
  );

  testWidgets('wrong password shows one generic message', (
    WidgetTester tester,
  ) async {
    final FakeAuthRepository auth = FakeAuthRepository()
      ..passwords['sara@example.com'] = 'goodpass1';
    await pumpBilmarraApp(tester, auth: auth);
    await passSplash(tester);
    await tapText(tester, 'Profile');
    await tapText(tester, 'Sign in or create an account');
    await tapText(tester, 'Continue with email');

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'sara@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'wrongpass1');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Wrong email or password.'), findsOneWidget);
  });

  testWidgets('phone sign-in with Arabic digits and a wrong then right code', (
    WidgetTester tester,
  ) async {
    final FakeAuthRepository auth = FakeAuthRepository();
    final FakeProfileRepository profiles = FakeProfileRepository()
      ..currentUid = 'uid-+97455512345';
    await pumpBilmarraApp(tester, auth: auth, profiles: profiles);
    await passSplash(tester);
    await tapText(tester, 'Profile');
    await tapText(tester, 'Sign in or create an account');
    await tapText(tester, 'Continue with phone');
    expect(find.byType(PhoneAuthScreen), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), '123');
    await tapText(tester, 'Send code');
    expect(
      find.text('Enter a Qatar mobile number (8 digits).'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextFormField), '٥٥٥١٢٣٤٥');
    await tapText(tester, 'Send code');
    expect(auth.calls, contains('startPhoneVerification:+97455512345'));
    expect(find.textContaining('Firebase Emulator UI'), findsOneWidget);
    expect(find.text('Resend in 60s'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), '000000');
    await tapText(tester, 'Confirm');
    expect(find.text('The code is not correct.'), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField),
      FakeAuthRepository.testCode,
    );
    await tapText(tester, 'Confirm');
    expect(find.byType(CompleteProfileScreen), findsOneWidget);
  });

  testWidgets('test Google account (emulator only) signs in', (
    WidgetTester tester,
  ) async {
    final FakeAuthRepository auth = FakeAuthRepository();
    await pumpBilmarraApp(
      tester,
      auth: auth,
      profiles: FakeProfileRepository()..currentUid = 'x',
    );
    await passSplash(tester);
    await tapText(tester, 'Profile');
    await tapText(tester, 'Sign in or create an account');
    await tapText(tester, 'Continue with Google');
    expect(find.text('Test Google account'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'tester@gmail.com');
    await tapText(tester, 'Continue');
    expect(auth.calls, contains('signInWithTestAccount:google'));
    expect(find.byType(CompleteProfileScreen), findsOneWidget);
  });

  testWidgets('outdated policies are reported and must be accepted again', (
    WidgetTester tester,
  ) async {
    final FakeProfileRepository profiles = FakeProfileRepository()
      ..currentUid = 'uid-+97455512345'
      ..failNext = const AppFailure(AppFailureCode.policyOutdated);
    await pumpBilmarraApp(
      tester,
      auth: FakeAuthRepository(signedIn: kTestUser.copyNoProfile()),
      profiles: profiles,
    );
    await passSplash(tester);
    expect(find.byType(CompleteProfileScreen), findsOneWidget);
    await fillProfile(tester);
    await tapText(tester, 'I am 18 years old or older.');
    await tapText(
      tester,
      'I accept the Terms of Service, Privacy Policy and Community Guidelines.',
    );
    await tapText(tester, 'Save and continue');
    expect(
      find.text('The terms were updated. Please read and accept them again.'),
      findsOneWidget,
    );
    expect(find.byType(CompleteProfileScreen), findsOneWidget);
  });

  for (final (AppFailureCode code, String text) in <(AppFailureCode, String)>[
    (AppFailureCode.blocked, 'If you think this is a mistake, write to us.'),
    (AppFailureCode.textNotAllowed, 'This text is not allowed on Bilmarra.'),
  ]) {
    testWidgets('a refused profile says why: ${code.name}', (
      WidgetTester tester,
    ) async {
      await pumpBilmarraApp(
        tester,
        auth: FakeAuthRepository(signedIn: kTestUser.copyNoProfile()),
        profiles: FakeProfileRepository()
          ..currentUid = kTestUser.uid
          ..failNext = AppFailure(code),
      );
      await passSplash(tester);
      await fillProfile(tester);
      await tapText(tester, 'I am 18 years old or older.');
      await tapText(
        tester,
        'I accept the Terms of Service, Privacy Policy and Community Guidelines.',
      );
      await tapText(tester, 'Save and continue');
      expect(find.textContaining(text), findsOneWidget);
      // Nothing about a suspension: it can be the new owner of a number.
      expect(find.textContaining('suspend'), findsNothing);
      expect(find.byType(CompleteProfileScreen), findsOneWidget);
    });
  }

  testWidgets('complete profile works in Arabic (RTL) and with large text', (
    WidgetTester tester,
  ) async {
    await pumpBilmarraApp(
      tester,
      localeCode: 'ar',
      auth: FakeAuthRepository(signedIn: kTestUser.copyNoProfile()),
      profiles: FakeProfileRepository()..currentUid = kTestUser.uid,
    );
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await passSplash(tester);
    expect(find.byType(CompleteProfileScreen), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(CompleteProfileScreen))),
      TextDirection.rtl,
    );
    await tester.scrollUntilVisible(
      find.text('حفظ ومتابعة'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('حفظ ومتابعة'), findsOneWidget);
    expect(find.text('عمري 18 سنة أو أكثر.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
