import 'package:bilmarra/core/localization/generated/app_localizations.dart';
import 'package:bilmarra/core/theme/app_theme.dart';
import 'package:bilmarra/features/orders/domain/order.dart';
import 'package:bilmarra/features/orders/presentation/order_labels.dart';
import 'package:bilmarra/features/requests/domain/item_request.dart';
import 'package:bilmarra/features/requests/presentation/request_labels.dart';
import 'package:bilmarra/features/reviews/presentation/review_widgets.dart';
import 'package:bilmarra/shared/widgets/status_chip.dart';
import 'package:bilmarra/shared/widgets/user_text.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_phase8.dart';

/// Small fixes from the owner's phone check of Phase 8 (BLM-T-0093).
void main() {
  Future<void> show(
    WidgetTester tester,
    Widget child, {
    String locale = 'en',
    ThemeData? theme,
  }) async {
    tester.view.physicalSize = const Size(1159, 2576);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: theme ?? AppTheme.light(),
        locale: Locale(locale),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: child,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final (String name, ThemeData theme) in <(String, ThemeData)>[
    ('light', AppTheme.light()),
    ('dark', AppTheme.dark()),
  ]) {
    testWidgets('every status label is easy to read ($name)', (
      WidgetTester tester,
    ) async {
      await show(
        tester,
        Column(
          children: <Widget>[
            for (final RequestStatus s in RequestStatus.values)
              RequestStatusChip(status: s),
            for (final OrderStatus s in OrderStatus.values)
              OrderStatusChip(status: s),
          ],
        ),
        theme: theme,
      );
      final Finder chips = find.byType(StatusChip);
      final int count = RequestStatus.values.length + OrderStatus.values.length;
      expect(chips, findsNWidgets(count));
      for (int i = 0; i < count; i++) {
        final Text label = tester.widget<Text>(
          find.descendant(of: chips.at(i), matching: find.byType(Text)),
        );
        final Container box = tester.widget<Container>(
          find.descendant(of: chips.at(i), matching: find.byType(Container)),
        );
        final double text = label.style!.color!.computeLuminance();
        final double back = (box.decoration! as BoxDecoration).color!
            .computeLuminance();
        final double ratio = text > back
            ? (text + 0.05) / (back + 0.05)
            : (back + 0.05) / (text + 0.05);
        expect(ratio, greaterThan(4.5), reason: label.data);
      }
    });
  }

  testWidgets('the stars of every line start at the same place', (
    WidgetTester tester,
  ) async {
    await show(
      tester,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // "A" would fit beside its stars, the long name would not.
          for (final String name in <String>['A', 'Communication'])
            StarInput(name: name, value: 0, onChanged: (_) {}),
        ],
      ),
    );
    final Finder stars = find.byIcon(Icons.star_outline_rounded);
    expect(stars, findsNWidgets(10));
    for (final (String name, int first) in <(String, int)>[
      ('A', 0),
      ('Communication', 5),
    ]) {
      expect(
        tester.getTopLeft(stars.at(first)).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(find.text(name)).dy),
      );
    }
    expect(
      tester.getTopLeft(stars.at(0)).dx,
      tester.getTopLeft(stars.at(5)).dx,
    );
  });

  testWidgets('a score is never cut over two lines', (
    WidgetTester tester,
  ) async {
    // No report button: the letters of the test font are very wide.
    await show(tester, ReviewTile(review: testReview(text: 'Fast')));
    // Each score is a text of its own, one line high.
    final Finder long = find.textContaining(
      RegExp(r'^Communication: \d of 5$'),
    );
    final Finder short = find.textContaining(RegExp(r'^On time: \d of 5$'));
    expect(long, findsOneWidget);
    expect(short, findsOneWidget);
    expect(tester.getSize(long).height, tester.getSize(short).height);
  });

  testWidgets('English words in the Arabic app keep their full stop', (
    WidgetTester tester,
  ) async {
    await show(
      tester,
      const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          UserText('Fast and kind.'),
          UserText('سريع وطيّب.'),
          UserText('...'),
        ],
      ),
      locale: 'ar',
    );
    Text of(String t) => tester.widget<Text>(find.text(t));
    expect(of('Fast and kind.').textDirection, TextDirection.ltr);
    expect(of('سريع وطيّب.').textDirection, TextDirection.rtl);
    expect(of('...').textDirection, isNull);
    // On the side where the Arabic page starts.
    expect(of('Fast and kind.').textAlign, TextAlign.right);
  });

  test('typed text in a sentence keeps its direction on every line', () {
    expect(UserText.isolate('Call.'), '\u2068Call.\u2069');
    expect(
      UserText.isolate('Call.\nRing.'),
      '\u2068Call.\u2069\n\u2068Ring.\u2069',
    );
  });
}
