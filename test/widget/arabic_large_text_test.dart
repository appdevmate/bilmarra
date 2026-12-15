import 'package:bilmarra/features/authentication/presentation/email_auth_screen.dart';
import 'package:bilmarra/features/authentication/presentation/phone_auth_screen.dart';
import 'package:bilmarra/features/authentication/presentation/sign_in_screen.dart';
import 'package:bilmarra/features/profile/presentation/account_screen.dart';
import 'package:bilmarra/features/profile/presentation/profile_screen.dart';
import 'package:bilmarra/features/profile/presentation/saved_addresses_screen.dart';
import 'package:bilmarra/shared/widgets/state_views.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/test_app.dart';

/// Phase 2 screens in Arabic (right-to-left) with very large text (200 %):
/// no layout overflow, and error messages are shown in Arabic.
void main() {
  Future<void> largeText(WidgetTester tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        finder,
        200,
        scrollable: find.byType(Scrollable).last,
      );
    }
    // Centre it, so it is not hidden under the bottom navigation bar.
    await Scrollable.ensureVisible(tester.element(finder.last), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(finder.last);
    await tester.pumpAndSettle();
  }

  void expectRtl(WidgetTester tester, Type screen) {
    expect(find.byType(screen), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(screen))),
      TextDirection.rtl,
    );
    expect(tester.takeException(), isNull);
  }

  Future<void> back(WidgetTester tester, Type from) async {
    Navigator.of(tester.element(find.byType(from))).pop();
    await tester.pumpAndSettle();
  }

  Future<void> openProfileTab(WidgetTester tester) async {
    await passSplash(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('حسابي'),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('sign-in, email and phone screens in Arabic with large text', (
    WidgetTester tester,
  ) async {
    await pumpBilmarraApp(tester, localeCode: 'ar');
    await largeText(tester);
    await openProfileTab(tester);
    await tap(tester, find.text('سجّل دخولك أو أنشئ حساب'));
    expectRtl(tester, SignInScreen);

    await tap(tester, find.text('المتابعة بالإيميل'));
    expectRtl(tester, EmailAuthScreen);
    await tester.enterText(find.byType(TextFormField).first, 'not-an-email');
    await tap(tester, find.byType(BusyButton));
    expect(find.text('اكتب إيميل صحيح.'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await back(tester, EmailAuthScreen);
    await tap(tester, find.text('المتابعة برقم الجوال'));
    expectRtl(tester, PhoneAuthScreen);
    await tester.enterText(find.byType(TextFormField).first, '123');
    await tap(tester, find.byType(BusyButton));
    expect(find.text('اكتب رقم جوال قطري (8 أرقام).'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'profile, addresses and delete dialog in Arabic with large text',
    (WidgetTester tester) async {
      await pumpBilmarraApp(tester, localeCode: 'ar', signedIn: true);
      await largeText(tester);
      await openProfileTab(tester);
      expectRtl(tester, ProfileScreen);

      await tap(tester, find.text('العناوين المحفوظة'));
      expectRtl(tester, SavedAddressesScreen);
      await tap(tester, find.text('إضافة عنوان'));
      await tap(tester, find.byType(BusyButton));
      expect(find.text('مطلوب'), findsWidgets);
      expect(tester.takeException(), isNull);
      await back(tester, BusyButton); // closes the sheet
      await back(tester, SavedAddressesScreen);

      await tap(tester, find.text('الحساب والأمان'));
      expectRtl(tester, AccountScreen);
      await tap(tester, find.text('احذف حسابي'));
      expect(find.text('تحذف حسابك؟'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
