import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bilmarra/core/preferences/preferences_provider.dart';
import 'package:bilmarra/core/errors/app_failure.dart';
import 'package:bilmarra/features/authentication/domain/auth_user.dart';
import 'package:bilmarra/features/authentication/presentation/sign_in_screen.dart';
import 'package:bilmarra/features/home/presentation/home_screen.dart';
import 'package:bilmarra/features/profile/application/view_mode_controller.dart';
import 'package:bilmarra/features/profile/domain/qatar_area.dart';
import 'package:bilmarra/features/profile/presentation/account_screen.dart';
import 'package:bilmarra/features/profile/presentation/saved_addresses_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

Future<void> openProfile(WidgetTester tester) async {
  await passSplash(tester);
  await tester.tap(
    find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text('Profile'),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'profile shows the user, view mode is remembered, sign out returns to guest',
    (WidgetTester tester) async {
      final ({FakeAuthRepository auth, FakeProfileRepository profiles}) fakes =
          signedInFakes();
      await pumpBilmarraApp(tester, auth: fakes.auth, profiles: fakes.profiles);
      await openProfile(tester);
      expect(find.text('Sara'), findsOneWidget);
      expect(find.text('Doha'), findsOneWidget);
      expect(find.text('Not verified'), findsOneWidget);
      // Private details are never on the profile tab.
      expect(find.text(kTestUser.email!), findsNothing);

      await tapText(tester, 'Traveler');
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(ViewModeController.prefKey), 'traveler');

      await tapText(tester, 'Sign out');
      // A confirmation first: Cancel keeps the user signed in.
      expect(find.text('Sign out?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(fakes.auth.calls, isNot(contains('signOut')));

      await tapText(tester, 'Sign out');
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Sign out'),
        ),
      );
      await tester.pumpAndSettle();
      expect(fakes.auth.calls, contains('signOut'));
      expect(find.text('Guest'), findsOneWidget);
      expect(find.text('Sign in or create an account'), findsOneWidget);
      // The next account on this phone starts as a customer.
      expect(prefs.getString(ViewModeController.prefKey), isNull);
      expect(
        ProviderScope.containerOf(tester.element(find.text('Guest')))
            .read(viewModeControllerProvider),
        ViewMode.customer,
      );
    },
  );

  testWidgets('language change is saved to the account too', (
    WidgetTester tester,
  ) async {
    final ({FakeAuthRepository auth, FakeProfileRepository profiles}) fakes =
        signedInFakes();
    await pumpBilmarraApp(tester, auth: fakes.auth, profiles: fakes.profiles);
    await openProfile(tester);
    await tapText(tester, 'العربية');
    expect(fakes.profiles.calls, contains('updatePreferredLanguage:ar'));
    expect(
      Directionality.of(tester.element(find.byType(Scaffold).last)),
      TextDirection.rtl,
    );
  });

  testWidgets('edit profile validates and saves', (WidgetTester tester) async {
    final ({FakeAuthRepository auth, FakeProfileRepository profiles}) fakes =
        signedInFakes();
    await pumpBilmarraApp(tester, auth: fakes.auth, profiles: fakes.profiles);
    await openProfile(tester);
    await tapText(tester, 'Edit profile');
    await tester.enterText(find.byType(TextFormField).at(0), 'Sara 55512345');
    await tapText(tester, 'Save');
    expect(
      find.text('Do not add phone numbers or emails here. They stay private.'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextFormField).at(0), 'Sara K.');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'I go to Lusail on Fridays.',
    );
    await tapText(tester, 'Save');
    expect(fakes.profiles.profileOf(kTestUser.uid)!.displayName, 'Sara K.');
    // The profile list is long: its header is above.
    await tester.drag(find.byType(ListView).first, const Offset(0, 2000));
    await tester.pumpAndSettle();
    expect(find.text('Sara K.'), findsOneWidget);
  });

  testWidgets('saved addresses: empty, add with validation, list, delete', (
    WidgetTester tester,
  ) async {
    final ({FakeAuthRepository auth, FakeProfileRepository profiles}) fakes =
        signedInFakes();
    await pumpBilmarraApp(tester, auth: fakes.auth, profiles: fakes.profiles);
    await openProfile(tester);
    await tapText(tester, 'Saved addresses');
    expect(find.text('No saved addresses'), findsOneWidget);

    await tapText(tester, 'Add address');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    expect(find.text('Required'), findsNWidgets(2));

    await tester.enterText(find.byType(TextFormField).first, 'Home');
    await tester.tap(find.byType(DropdownButtonFormField<QatarArea>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Al Khor').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Al Khor'), findsOneWidget);
    expect(find.text('Only you can see your saved addresses.'), findsOneWidget);

    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('No saved addresses'), findsOneWidget);
  });

  testWidgets('saved addresses stop at 10', (WidgetTester tester) async {
    final ({FakeAuthRepository auth, FakeProfileRepository profiles}) fakes =
        signedInFakes();
    final FakeSavedLocationRepository saved = FakeSavedLocationRepository();
    for (int i = 0; i < 10; i++) {
      await saved.add(
        uid: kTestUser.uid,
        label: 'Place $i',
        area: QatarArea.doha,
      );
    }
    await pumpBilmarraApp(
      tester,
      auth: fakes.auth,
      profiles: fakes.profiles,
      savedLocations: saved,
    );
    await openProfile(tester);
    await tapText(tester, 'Saved addresses');
    expect(find.byType(SavedAddressesScreen), findsOneWidget);
    // At the limit the add button is hidden and a note explains why.
    expect(find.byType(FloatingActionButton), findsNothing);
    expect(
      find.text(
        'You have 10 saved addresses, the limit. Delete one to add another.',
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'account shows private details only to the owner and the Level 1 steps',
    (WidgetTester tester) async {
      final ({FakeAuthRepository auth, FakeProfileRepository profiles}) fakes =
          signedInFakes();
      await pumpBilmarraApp(tester, auth: fakes.auth, profiles: fakes.profiles);
      await openProfile(tester);
      await tapText(tester, 'Account and security');
      expect(find.byType(AccountScreen), findsOneWidget);
      expect(find.textContaining(kTestUser.email!), findsOneWidget);
      expect(find.text('Email verified'), findsOneWidget);
      expect(find.text('Mobile number verified'), findsOneWidget);
      expect(find.text('Not added'), findsOneWidget);

      // Add the phone number: link flow, back to the account screen.
      await tester.tap(find.widgetWithText(TextButton, 'Add'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), '55512345');
      await tapText(tester, 'Send code');
      await tester.enterText(
        find.byType(TextFormField),
        FakeAuthRepository.testCode,
      );
      await tapText(tester, 'Confirm');
      expect(find.byType(AccountScreen), findsOneWidget);
      expect(find.textContaining('+97455512345'), findsOneWidget);
      expect(find.text('Update my level'), findsOneWidget);
    },
  );

  testWidgets('a session the server ended also clears the phone', (
    WidgetTester tester,
  ) async {
    final ({FakeAuthRepository auth, FakeProfileRepository profiles}) fakes =
        signedInFakes();
    int cleared = 0;
    await pumpBilmarraApp(
      tester,
      auth: fakes.auth,
      profiles: fakes.profiles,
      clearLocalData: () async => cleared++,
    );
    await passSplash(tester);
    expect(cleared, 0);
    fakes.auth.emit(null);
    await tester.pumpAndSettle();
    expect(cleared, 1);
  });

  testWidgets('delete account: two confirmations, then signed out at home', (
    WidgetTester tester,
  ) async {
    final ({FakeAuthRepository auth, FakeProfileRepository profiles}) fakes =
        signedInFakes();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    int cleared = 0;
    await pumpBilmarraApp(
      tester,
      auth: fakes.auth,
      profiles: fakes.profiles,
      clearLocalData: () async => cleared++,
    );
    await openProfile(tester);
    await tapText(tester, 'Traveler');
    await tapText(tester, 'Account and security');
    await tapText(tester, 'Delete my account');

    // Second step: the delete button stays off until the box is ticked.
    final Finder confirm = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.widgetWithText(FilledButton, 'Delete my account'),
    );
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
    await tapText(tester, 'I understand this cannot be undone.');
    await tester.tap(confirm);
    await tester.pumpAndSettle();

    expect(fakes.profiles.calls, contains('deleteMyAccount'));
    expect(fakes.auth.calls, contains('signOut'));
    expect(cleared, 1);
    expect(fakes.profiles.profileOf(kTestUser.uid), isNull);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Your account was deleted.'), findsOneWidget);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(ViewModeController.prefKey), isNull);
    expect(prefs.getString(PrefKeys.localeCode), 'en');
  });

  testWidgets('delete account after an old sign-in asks to sign in again', (
    WidgetTester tester,
  ) async {
    final ({FakeAuthRepository auth, FakeProfileRepository profiles}) fakes =
        signedInFakes();
    fakes.profiles.failNext = const AppFailure(
      AppFailureCode.requiresRecentSignIn,
    );
    await pumpBilmarraApp(tester, auth: fakes.auth, profiles: fakes.profiles);
    await openProfile(tester);
    await tapText(tester, 'Account and security');
    await tapText(tester, 'Delete my account');
    await tapText(tester, 'I understand this cannot be undone.');
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Delete my account'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Sign in again'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(fakes.profiles.profileOf(kTestUser.uid), isNotNull);
  });

  testWidgets('a phone-only account can add an email', (
    WidgetTester tester,
  ) async {
    const AuthUser phoneUser = AuthUser(
      uid: 'test-user',
      phoneNumber: '+97455512345',
      providerIds: <String>{'phone'},
    );
    final ({FakeAuthRepository auth, FakeProfileRepository profiles}) fakes =
        signedInFakes();
    await pumpBilmarraApp(
      tester,
      auth: FakeAuthRepository(signedIn: phoneUser),
      profiles: fakes.profiles,
    );
    await openProfile(tester);
    await tapText(tester, 'Account and security');
    await tester.tap(find.widgetWithText(TextButton, 'Add'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'sara@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'goodpass1');
    await tester.tap(find.widgetWithText(FilledButton, 'Add'));
    await tester.pumpAndSettle();
    expect(find.byType(AccountScreen), findsOneWidget);
    expect(find.textContaining('sara@example.com'), findsOneWidget);
    expect(find.text('Verify'), findsOneWidget);
  });
}
