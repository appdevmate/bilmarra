// End-to-end sign-up -> sign-out -> sign-in -> delete, against the Firebase
// Local Emulator Suite (demo-bilmarra). Runs on a device or emulator only:
//
//   npm --prefix functions run build
//   firebase emulators:start --project demo-bilmarra
//   flutter test integration_test            (Android emulator)
//
// For a real phone on Wi-Fi add: --dart-define=EMULATOR_HOST=<PC address>
import 'package:bilmarra/core/preferences/preferences_provider.dart';
import 'package:bilmarra/main.dart' as app;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> waitFor(
  WidgetTester tester,
  Finder finder, {
  int seconds = 20,
}) async {
  for (int i = 0; i < seconds * 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    if (finder.evaluate().isNotEmpty) return;
  }
  throw TestFailure('Timed out waiting for $finder');
}

Future<void> tapText(WidgetTester tester, String text) async {
  await waitFor(tester, find.text(text));
  await tester.ensureVisible(find.text(text).last);
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('register, sign out, sign in, delete account', (
    WidgetTester tester,
  ) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(PrefKeys.localeCode, 'en');
    await prefs.setBool(PrefKeys.onboardingSeen, true);
    final String email =
        'it-${DateTime.now().millisecondsSinceEpoch}@example.com';
    const String password = 'goodpass1';

    await app.main();
    await waitFor(tester, find.text('Profile'));
    await tapText(tester, 'Profile');
    await tapText(tester, 'Sign in or create an account');
    await tapText(tester, 'Continue with email');
    await tapText(tester, 'Create account');
    await tester.enterText(find.byType(TextFormField).at(0), email);
    await tester.enterText(find.byType(TextFormField).at(1), password);
    await tester.tap(find.widgetWithText(FilledButton, 'Create account'));

    // Verify email: skip for now, then complete the profile.
    await tapText(tester, 'Later');
    await waitFor(tester, find.text('Save and continue'));
    await tester.enterText(
      find.byType(TextFormField).first,
      'Integration Tester',
    );
    await tester.tap(
      find.byWidgetPredicate((Widget w) => w is DropdownButtonFormField).first,
    );
    await tester.pumpAndSettle();
    await tapText(tester, 'Doha');
    await tapText(tester, 'I am 18 years old or older.');
    await tapText(
      tester,
      'I accept the Terms of Service, Privacy Policy and Community Guidelines.',
    );
    await tapText(tester, 'Save and continue');

    // The createProfile function ran: the profile tab shows the name.
    await waitFor(tester, find.text('Integration Tester'));

    await tapText(tester, 'Sign out');
    await waitFor(tester, find.text('Sign in or create an account'));

    await tapText(tester, 'Sign in or create an account');
    await tapText(tester, 'Continue with email');
    await tester.enterText(find.byType(TextFormField).at(0), email);
    await tester.enterText(find.byType(TextFormField).at(1), password);
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await waitFor(tester, find.text('Integration Tester'));

    await tapText(tester, 'Account and security');
    await tapText(tester, 'Delete my account');
    await tapText(tester, 'I understand this cannot be undone.');
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Delete my account'),
      ),
    );
    await waitFor(tester, find.text('Your account was deleted.'));

    // The account is gone: signing in again fails with the generic message.
    await tapText(tester, 'Profile');
    await tapText(tester, 'Sign in or create an account');
    await tapText(tester, 'Continue with email');
    await tester.enterText(find.byType(TextFormField).at(0), email);
    await tester.enterText(find.byType(TextFormField).at(1), password);
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await waitFor(tester, find.text('Wrong email or password.'));
  });
}
