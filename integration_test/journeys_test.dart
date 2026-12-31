// The most important journeys of the app (SPEC 28, Phase 10), with the real
// screens, rules and functions on the Firebase emulators. TEST ONLY.
//
//   flutter build web --debug --no-web-resources-cdn --no-wasm-dry-run \
//     -t integration_test/journeys_test.dart -o build/journeys
//   node tool/journeys/run.mjs build/journeys          (needs emulators + seed)
//
// On an Android emulator: flutter test integration_test/journeys_test.dart
// Not covered here: the SMS code screen (Firebase has another way in browsers)
// and real push. Both are on the owner's phone check.
import 'dart:typed_data';

import 'package:bilmarra/core/routing/app_routes.dart';
import 'package:bilmarra/features/reviews/domain/review.dart';
import 'package:bilmarra/features/reviews/presentation/review_widgets.dart';
import 'package:bilmarra/features/support/domain/support_request.dart';
import 'package:bilmarra/shared/widgets/user_text.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

/// In a browser each journey gets its own page: `?journey=<name>`.
void journey(
  String name,
  Future<void> Function(Journey j) body, {
  String language = 'en',
}) {
  final String? only = Uri.base.queryParameters['journey'];
  if (only != null && only.isNotEmpty && only != name) return;
  testWidgets(name, (WidgetTester tester) async {
    final Journey j = Journey(tester, language);
    await j.start();
    await body(j);
    await j.signOut();
  }, timeout: const Timeout(Duration(minutes: 5)));
}

String details(String id) => '/orders/requests/$id';

/// Both people agree on 15 QAR. Ends as the traveler.
Future<(Person traveler, Person customer, String id)> agreed(Journey j) async {
  final Person traveler = await j.person('Tariq Traveler');
  final String tripId = await j.trip();
  final Person customer = await j.person('Celine Customer');
  final String id = await j.request(tripId);
  await j.be(traveler);
  await j.open(details(id));
  await j.tap(find.byWidgetPredicate(_isAccept(j)));
  await j.tapText(j.l.requestAcceptYes);
  await j.see(find.text(j.l.orderShopAction));
  return (traveler, customer, id);
}

bool Function(Widget) _isAccept(Journey j) {
  final String start = j.l.requestAccept('|').split('|').first;
  return (Widget w) =>
      w is Text && start.isNotEmpty && (w.data ?? '').startsWith(start);
}

/// From "I'm shopping" to "I'm here". Starts and ends as the traveler.
Future<void> bring(Journey j, String id) async {
  await j.tapText(j.l.orderShopAction);
  await j.serverSays('orders/$id', 'status', 'shopping');
  await j.gone(find.text(j.l.orderShopAction));
  await j.tapText(j.l.orderBuyAction);
  await j.see(find.text(j.l.orderBuyTitle));
  await j.tap(
    find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text(j.l.orderBuyAction),
    ),
  );
  await j.tapText(j.l.orderArriveAction);
  await j.see(find.text(j.l.orderTypeCodeAction));
}

/// Trip through the wizard, request through the form, another fee, the order
/// with the code, and both reviews.
Future<void> wholeOrder(Journey j) async {
  final Person traveler = await j.person('Tariq Traveler');
  final Person customer = await j.person('Celine Customer');

  // The traveler publishes a trip in the wizard.
  await j.be(traveler);
  await j.open(AppRoutes.tripWizard);
  await j.tap(
    find.textContaining(j.language == 'ar' ? 'فيلاجيو' : 'Villaggio'),
  );
  await j.tapText(j.l.wizardNext); // to category
  await j.tapText(j.l.wizardNext); // to departure
  for (int i = 0; i < 2; i++) {
    await j.tapText(j.l.pickDate);
    await j.tap(
      find.descendant(
        of: find.byType(DatePickerDialog),
        matching: find.byType(TextButton),
      ),
    );
    await j.tapText(j.l.wizardNext);
  }
  await j.tapText(j.l.cityDoha);
  await j.tapText(j.l.wizardNext); // to delivery
  await j.tapText(j.l.wizardNext); // to capacity
  await j.tapText(j.l.wizardNext); // to fee
  await j.type(find.byType(TextField), '10');
  await j.tapText(j.l.wizardNext); // to notes
  await j.type(find.byType(TextField), 'Ground floor');
  await j.tapText(j.l.wizardNext); // to review
  await j.tapText(j.l.wizardPublish);
  await j.see(find.text(j.l.publishSuccess));
  final String trip = j.route.split('/').last;

  // The customer asks for an item.
  await j.be(customer);
  await j.open('/trips/$trip');
  // A confirmed phone: the notes are visible.
  await j.see(find.textContaining('Ground floor'));
  await j.tapText(j.l.askToBring);
  await j.type(j.field(j.l.requestItemName), 'Blue perfume');
  await j.type(j.field(j.l.requestPrice), '40');
  await j.type(j.field(j.l.requestBudget), '60');
  await j.tapText(j.l.requestAllowedConfirm);
  await j.tapText(j.l.requestSend);
  await j.see(find.text(j.l.requestSentMessage));
  final String id = j.route.split('/').last;

  // Another fee, then agreed.
  await j.be(traveler);
  await j.open(details(id));
  await j.tapText(j.l.requestCounter);
  await j.type(j.field(j.l.requestCounterFee), '25');
  await j.tapText(j.l.requestCounterSend);
  await j.see(find.text(j.l.requestCounterSentMessage));
  await j.be(customer);
  await j.open(details(id));
  await j.tap(find.byWidgetPredicate(_isAccept(j)));
  await j.tapText(j.l.requestAcceptYes);
  await j.see(find.text(j.l.requestAcceptedMessage));
  await j.see(_agreedFee(25));

  // The order, up to the handover.
  await j.be(traveler);
  await j.open(details(id));
  await j.see(_agreedFee(25));
  await j.serverSays('orders/$id', 'agreedFeeQar', '25');
  await j.tapText(j.l.orderAcceptAction); // the customer said yes last
  await bring(j, id);
  await j.be(customer);
  await j.open(details(id));
  await j.tapText(j.l.orderShowCodeAction);
  await j.see(find.byWidgetPredicate(_isCode));
  final String code =
      (find.byWidgetPredicate(_isCode).evaluate().first.widget as Text).data!
          .replaceAll(RegExp(r'\D'), '');
  await j.be(traveler);
  await j.open(details(id));
  await j.tapText(j.l.orderTypeCodeAction);
  await j.type(find.byType(TextField), code);
  await j.tapText(j.l.orderCodeCheck);
  await j.see(find.text(j.l.orderDelivered));
  await j.be(customer);
  await j.open(details(id));
  await j.tapText(j.l.orderGotItAction);
  final Finder sure = find.descendant(
    of: find.byType(AlertDialog),
    matching: find.text(j.l.orderGotItAction),
  );
  if (sure.evaluate().isNotEmpty) await j.tap(sure);

  // 24 hours later the order completes by itself.
  await j.serverSays('orders/$id', 'status', 'customer_confirmed');
  await endWaitingTime(id);

  // Both write a review. The second one publishes both.
  await writeReview(j, 'Very kind');
  await j.be(traveler);
  await j.open(details(id));
  await writeReview(j, 'Clear and quick');
  await j.see(find.text(j.l.reviewPublished));
}

/// "Fee agreed: 25 QAR", in both languages.
Finder _agreedFee(int fee) => find.byWidgetPredicate(
  (Widget w) =>
      w is Text &&
      w.style?.fontWeight == FontWeight.w600 &&
      RegExp('(^|[^0-9])$fee([^0-9]|\$)').hasMatch(w.data ?? ''),
);

/// A message in the list, not the text in the input field.
Finder _message(String text) => find.descendant(
  of: find.byType(UserText),
  matching: find.textContaining(text, findRichText: true),
);

bool _isCode(Widget w) =>
    w is Text && RegExp(r'^\d{3}\s?\d{3}$').hasMatch((w.data ?? '').trim());

Future<void> writeReview(Journey j, String text) async {
  await j.tap(find.text(j.l.reviewLeave), seconds: 60);
  for (final ReviewScore s in ReviewScore.values) {
    await j.tap(
      find
          .descendant(
            of: find.byType(StarInput).at(s.index),
            matching: find.byType(InkResponse),
          )
          .at(4),
    );
  }
  await j.type(find.byType(TextField), text);
  await j.tapText(j.l.reviewSend);
  await j.gone(find.byType(StarInput));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  journey('account', (Journey j) async {
    final String email =
        'join-${DateTime.now().microsecondsSinceEpoch}@example.com';
    await j.tapText(j.l.navProfile);
    await j.tapText(j.l.authSignInOrCreate);
    await j.tapText(j.l.authContinueEmail);
    await j.tapText(j.l.authCreateAccount);
    await j.type(find.byType(TextFormField).at(0), email);
    await j.type(find.byType(TextFormField).at(1), password);
    await j.tap(j.button(j.l.authCreateAccount));
    await j.tapText(j.l.later);
    await j.type(j.field(j.l.profileNameLabel), 'Noor New');
    await j.tap(
      find.byWidgetPredicate((Widget w) => w is DropdownButtonFormField),
    );
    await j.tapText(j.l.cityDoha);
    await j.tapText(j.l.profileAgeConfirm);
    await j.tapText(j.l.profilePoliciesConfirm);
    await j.tapText(j.l.completeProfileSubmit);
    await j.open('/profile');
    await j.see(find.text('Noor New'));

    // A photo goes through the picker, the resize, Storage and the server.
    ImagePickerPlatform.instance = TestPhotoPicker(
      Uint8List.fromList(img.encodePng(img.Image(width: 640, height: 480))),
    );
    await j.open('/profile/edit');
    await j.tap(find.byTooltip(j.l.photoChange));
    await j.tapText(j.l.photoFromGallery);
    await j.photo(shown: true);
    await j.tap(find.byTooltip(j.l.photoChange));
    await j.tapText(j.l.photoRemove);
    await j.photo(shown: false);
    await j.type(j.field(j.l.profileNameLabel), 'Noor Changed');
    await j.tapText(j.l.save);
    await j.open('/profile');
    await j.see(find.text('Noor Changed'));

    // Out, in again, and the account is deleted.
    await j.signOut();
    await j.open('/sign-in/email');
    await j.type(find.byType(TextFormField).at(0), email);
    await j.type(find.byType(TextFormField).at(1), password);
    await j.tap(j.button(j.l.authSignIn));
    await j.gone(find.byType(TextFormField));
    await j.open('/profile/account');
    await j.tapText(j.l.deleteAccountButton);
    await j.tapText(j.l.deleteAccountUnderstand);
    await j.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text(j.l.deleteAccountButton),
      ),
    );
    await j.see(find.text(j.l.deleteAccountDone), seconds: 40);
    await expectLater(
      FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      ),
      throwsA(isA<FirebaseAuthException>()),
    );
  });

  journey('order-en', wholeOrder);
  journey('order-ar', wholeOrder, language: 'ar');

  journey('cancel', (Journey j) async {
    final (_, Person customer, String id) = await agreed(j);
    await j.be(customer);
    await j.open(details(id));
    // The only thing the customer can do now, so no menu.
    await j.tapText(j.l.orderCancelAction);
    await j.tap(find.byWidgetPredicate((Widget w) => w is RadioListTile).first);
    await j.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text(j.l.orderCancelAction),
      ),
    );
    await j.see(find.text(j.l.orderCancelled));
  });

  journey('problem', (Journey j) async {
    final (_, Person customer, String id) = await agreed(j);
    await bring(j, id);
    await j.be(customer);
    await j.open(details(id));
    await j.tap(find.byTooltip(j.l.orderMore));
    await j.tapText(j.l.orderProblemReport);
    await j.tap(find.byWidgetPredicate((Widget w) => w is RadioListTile).first);
    await j.tap(j.button(j.l.orderProblemReport));
    await j.see(find.text(j.l.orderProblemSent));
    await j.see(find.text(j.l.orderProblemSee));
  });

  journey('chat', (Journey j) async {
    final (Person traveler, Person customer, String id) = await agreed(j);
    final Finder number = find.textContaining(traveler.phone!.substring(4));
    // Before it is shared, the customer finds no number, also in the order.
    await j.be(customer);
    await j.open(details(id));
    await j.see(find.text(j.l.orderCancelAction));
    expect(number, findsNothing);
    await j.open('${details(id)}/chat');
    await j.see(find.text(j.l.chatInputHint));
    expect(number, findsNothing);
    await j.be(traveler);
    await j.open('${details(id)}/chat');
    await j.type(find.byType(TextField), 'Hello Celine');
    await j.tap(find.byTooltip(j.l.chatSend));
    await j.see(_message('Hello Celine'));
    await j.tap(find.byTooltip(j.l.chatMenu));
    await j.tapText(j.l.chatShareNumber);
    await j.tap(j.button(j.l.chatShareConfirm));
    await j.see(find.text(j.l.chatShared));

    // The customer reads it, sees the shared number, and reports the chat.
    await j.be(customer);
    await j.open('${details(id)}/chat');
    await j.see(_message('Hello Celine'));
    await j.see(number);
    await j.tap(find.byTooltip(j.l.chatMenu));
    await j.tapText(j.l.chatReport);
    await j.tap(find.byWidgetPredicate((Widget w) => w is RadioListTile).first);
    await j.tapText(j.l.reportSend);
    await j.see(find.text(j.l.reportSent));

    // Sharing ends: the number is gone for the customer.
    await j.be(traveler);
    await j.open('${details(id)}/chat');
    await j.tap(find.byTooltip(j.l.chatMenu));
    await j.tapText(j.l.chatStopSharing);
    await j.see(find.text(j.l.chatStopped));
    await j.be(customer);
    await j.open('${details(id)}/chat');
    await j.see(find.text(j.l.chatNumberNotShared));
    expect(number, findsNothing);
  });

  journey('help', (Journey j) async {
    await j.person('Hala Help');
    await j.open('/profile/help/new');
    await j.tap(
      find.byWidgetPredicate((Widget w) => w is DropdownButtonFormField),
    );
    await j.tapText(j.l.helpTopicName(SupportTopic.account.name));
    await j.type(j.field(j.l.helpText), 'How do I change my name in the app?');
    await j.tap(j.button(j.l.helpSend));
    await j.see(find.text(j.l.helpStatusWaiting));
  });

  journey('times', (Journey j) async {
    await j.person('Tariq Traveler');
    final String trip = await j.trip(notes: 'Secret note');
    // Without a confirmed phone (D4) the notes never reach the phone.
    final Person nora = await j.person('Nora NoPhone', phone: false);
    await j.open('/trips/$trip');
    await j.see(find.text(j.l.detailsTimesPhoneNote));
    expect(find.textContaining('Secret note'), findsNothing);
    // The phone is confirmed on another phone: after "try again" (here: a new
    // look at the account) the exact page opens, with a new token.
    await addPhone(nora.uid);
    await j.reloadAccount();
    await j.open('/');
    await j.open('/trips/$trip');
    await j.see(find.textContaining('Secret note'));
    await j.person('Celine Customer');
    await j.open('/trips/$trip');
    await j.see(find.textContaining('Secret note'));
  });
}
