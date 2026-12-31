// Helpers of the app journeys (Phase 10). TEST ONLY, against the Firebase
// emulators (demo-bilmarra). Everything the journey checks goes through the
// real screens, repositories, rules and functions. Only the start position is
// made faster here: people are made with the Auth emulator.
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:bilmarra/core/localization/generated/app_localizations.dart';
import 'package:bilmarra/core/preferences/preferences_provider.dart';
import 'package:bilmarra/features/authentication/application/auth_providers.dart';
import 'package:bilmarra/features/profile/application/profile_providers.dart';
import 'package:bilmarra/main.dart' as app;
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _host = String.fromEnvironment(
  'EMULATOR_HOST',
  defaultValue: 'localhost',
);
const String _project = 'demo-bilmarra';
const String password = 'Goodpass1';

/// Unique per run, so journeys can run at the same time and again.
final int _stamp = DateTime.now().microsecondsSinceEpoch;
int _people = 0;

class Person {
  const Person(this.uid, this.name, this.email, this.phone);

  final String uid;
  final String name;
  final String email;
  final String? phone;
}

/// One running app with a person in front of it.
class Journey {
  Journey(this.tester, this.language);

  final WidgetTester tester;
  final String language;

  /// The texts of the app, so a journey runs in English and in Arabic.
  late final AppLocalizations l = lookupAppLocalizations(Locale(language));

  Future<void> start() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await prefs.setString(PrefKeys.localeCode, language);
    await prefs.setBool(PrefKeys.onboardingSeen, true);
    await app.main();
    await see(find.byType(NavigationBar), seconds: 60);
  }

  // ------------------------------------------------------------- looking

  /// Waits: a real server answers here. `pumpAndSettle` would hang on loaders.
  Future<void> see(Finder finder, {int seconds = 20}) async {
    final DateTime end = DateTime.now().add(Duration(seconds: seconds));
    while (DateTime.now().isBefore(end)) {
      await tester.pump(const Duration(milliseconds: 50));
      if (finder.evaluate().isNotEmpty) return;
    }
    throw TestFailure('Not on screen after $seconds s: $finder\n${_texts()}');
  }

  Future<void> seeText(String text) => see(find.textContaining(text));

  Future<void> gone(Finder finder, {int seconds = 20}) async {
    final DateTime end = DateTime.now().add(Duration(seconds: seconds));
    while (DateTime.now().isBefore(end)) {
      await tester.pump(const Duration(milliseconds: 50));
      if (finder.evaluate().isEmpty) return;
    }
    throw TestFailure('Still on screen: $finder\n${_texts()}');
  }

  /// What a failed journey was looking at.
  String _texts() => find
      .byType(Text)
      .evaluate()
      .map((Element e) => (e.widget as Text).data)
      .whereType<String>()
      .take(90)
      .join(' | ');

  /// Lets page changes and dialogs finish.
  Future<void> rest([int ms = 500]) async {
    for (int i = 0; i < ms ~/ 50; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  // --------------------------------------------------------------- doing

  /// Scrolls to it when it is further down, and taps the last one.
  Future<void> tap(Finder finder, {int seconds = 20}) async {
    await _find(finder, seconds);
    await Scrollable.maybeOf(tester.element(finder.last))?.position
        .ensureVisible(tester.renderObject(finder.last), alignment: 0.5);
    await rest(150);
    // A message at the bottom can cover a button for a few seconds.
    for (int i = 0; i < 40 && finder.hitTestable().evaluate().isEmpty; i++) {
      await rest(200);
    }
    final Finder free = finder.hitTestable();
    if (free.evaluate().isEmpty) {
      throw TestFailure('Covered, cannot be tapped: $finder\n${_texts()}');
    }
    await tester.tap(free.last);
    await rest();
  }

  Future<void> tapText(String text) => tap(find.text(text));

  Future<void> _find(Finder finder, int seconds) async {
    final DateTime end = DateTime.now().add(Duration(seconds: seconds));
    while (DateTime.now().isBefore(end)) {
      await rest(200);
      if (finder.evaluate().isNotEmpty) return;
      // Lazy lists make a row only when it is near the screen.
      for (final ScrollableState s
          in tester
              .stateList<ScrollableState>(find.byType(Scrollable))
              .toList()
              .reversed) {
        if (s.position.axis != Axis.vertical || !s.position.hasPixels) continue;
        if (s.position.maxScrollExtent <= 0) continue;
        final double next = s.position.pixels + 300;
        s.position.jumpTo(next > s.position.maxScrollExtent ? 0 : next);
        await tester.pump();
        if (finder.evaluate().isNotEmpty) return;
      }
    }
    throw TestFailure('Not found: $finder\n${_texts()}');
  }

  Future<void> type(Finder field, String text) async {
    await _find(field, 20);
    await tester.ensureVisible(field.last);
    await tester.enterText(field.last, text);
    await rest(200);
  }

  Finder field(String label) => find.widgetWithText(TextField, label);
  Finder button(String label) => find.widgetWithText(FilledButton, label);

  Future<void> open(String route) async {
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(route);
    await rest(700);
  }

  String get route =>
      GoRouter.of(tester.element(find.byType(Scaffold).first))
          .routerDelegate
          .currentConfiguration
          .uri
          .path;

  ProviderContainer get providers =>
      ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));

  /// Waits until [field] of a document is [value] on the server: a button
  /// that is gone does not prove that the step worked.
  Future<void> serverSays(String path, String field, String value) async {
    Object? last;
    for (int i = 0; i < 40; i++) {
      final http.Response r = await http.get(
        Uri.parse(
          'http://$_host:8080/v1/projects/$_project/databases/(default)'
          '/documents/$path',
        ),
        headers: const <String, String>{'Authorization': 'Bearer owner'},
      );
      final Object? fields =
          (jsonDecode(r.body) as Map<String, Object?>)['fields'];
      last = fields is Map ? (fields[field] as Map?)?.values.first : null;
      if ('$last' == value) return;
      await rest();
    }
    throw TestFailure('$path $field is $last, not $value\n${_texts()}');
  }

  /// The own profile has a photo, or has none.
  Future<void> photo({required bool shown}) => _until(
    () => (providers.read(myProfileProvider).value?.photoPath != null) == shown,
    shown ? 'the photo is saved' : 'the photo is gone',
  );

  /// What "Update" on the account page does.
  Future<void> reloadAccount() async {
    await providers.read(authRepositoryProvider).reloadUser();
    await rest();
  }

  // -------------------------------------------------------------- people

  /// Signs this phone in as [person] and waits for the profile.
  Future<void> be(Person person) async {
    await signOut();
    await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: person.email,
      password: password,
    );
    await _until(
      () =>
          providers.read(myProfileProvider).value?.uid == person.uid &&
          providers.read(sessionStatusProvider) == SessionStatus.ready,
      'signed in as ${person.name}',
    );
    await rest();
  }

  Future<void> signOut() async {
    if (FirebaseAuth.instance.currentUser == null) return;
    await open('/');
    await FirebaseAuth.instance.signOut();
    await _until(
      () => providers.read(sessionStatusProvider) == SessionStatus.signedOut,
      'signed out',
    );
  }

  Future<void> _until(bool Function() done, String what) async {
    for (int i = 0; i < 400; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (done()) return;
    }
    throw TestFailure('Never: $what\n${_texts()}');
  }

  /// A finished account, made without the screens.
  Future<Person> person(String name, {bool phone = true}) async {
    final Person p = await account(name, phone: phone);
    await signOut();
    await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: p.email,
      password: password,
    );
    final DateTime end = DateTime.now().add(const Duration(seconds: 20));
    while (true) {
      try {
        await call('createProfile', <String, Object?>{
          'displayName': name,
          'city': 'doha',
          'preferredLanguage': language,
          'bio': null,
          'ageConfirmed18': true,
          'acceptedPolicyVersions': await _policies(),
        });
        break;
      } on FirebaseFunctionsException {
        if (DateTime.now().isAfter(end)) rethrow;
        await rest();
      }
    }
    return p;
  }

  Future<Object?> _policies() async =>
      (await providers.read(policyVersionsProvider.future)).toJson();

  /// A callable as the person who is signed in.
  Future<Map<String, Object?>> call(String name, Object? data) async {
    final HttpsCallableResult<Object?> r = await FirebaseFunctions.instanceFor(
      region: 'me-central1',
    ).httpsCallable(name).call<Object?>(data);
    return (r.data as Map<Object?, Object?>?)?.cast<String, Object?>() ??
        <String, Object?>{};
  }

  /// An open trip of the person who is signed in. It starts in [startsIn],
  /// so the shopping can begin (from 1 hour before).
  Future<String> trip({
    Duration startsIn = const Duration(minutes: 50),
    String? notes,
  }) async {
    final DateTime start = DateTime.now().add(startsIn);
    final Map<String, Object?> r = await call('publishTrip', <String, Object?>{
      'placeId': 'villaggio',
      'category': 'malls',
      'departureAt': start.millisecondsSinceEpoch,
      'expectedReturnAt': start
          .add(const Duration(hours: 3))
          .millisecondsSinceEpoch,
      'startAreaId': 'doha',
      'deliveryMethods': <String>['meetPublic'],
      'capacity': <String, Object?>{
        'maxRequests': 3,
        'smallItemsOnly': false,
        'noFragile': false,
        'maxWeightKg': null,
      },
      'minServiceFeeQar': 10,
      'notes': notes,
    });
    return r['tripId']! as String;
  }

  Future<String> request(String tripId, {String item = 'Perfume'}) async =>
      (await call('createRequest', <String, Object?>{
            'tripId': tripId,
            'itemName': item,
            'description': null,
            'quantity': 1,
            'estimatedPriceQar': 40,
            'maxBudgetQar': 50,
            'suggestedFeeQar': 15,
            'productUrl': null,
            'brand': null,
            'altAllowed': true,
            'deliveryMethod': 'meetPublic',
            'instructions': null,
            'allowedItemConfirmed': true,
          }))['requestId']!
          as String;
}

/// A sign-in (email, password, phone) in the Auth emulator, without a profile.
Future<Person> account(String name, {bool phone = true}) async {
  final int n = _people++;
  final String email = 'j$_stamp-$n@example.com';
  // Random: journeys that start in the same moment had the same number.
  final String digits = '${1000000 + Random.secure().nextInt(9000000)}';
  final String? number = phone ? '+9745$digits' : null;
  const String api =
      'http://$_host:9099/identitytoolkit.googleapis.com/v1/projects/$_project';
  final http.Response made = await http.post(
    Uri.parse('$api/accounts'),
    headers: const <String, String>{
      'Authorization': 'Bearer owner',
      'Content-Type': 'application/json',
    },
    body: jsonEncode(<String, Object?>{
      'email': email,
      'password': password,
      'emailVerified': true,
      'phoneNumber': ?number,
    }),
  );
  if (made.statusCode != 200) throw StateError('no account: ${made.body}');
  final Object? uid =
      (jsonDecode(made.body) as Map<String, Object?>)['localId'];
  return Person(uid! as String, name, email, number);
}

/// Gives [uid] a confirmed phone, as if it was done on another phone.
Future<void> addPhone(String uid) async {
  final String digits = '${DateTime.now().microsecondsSinceEpoch}';
  final http.Response r = await http.post(
    Uri.parse(
      'http://$_host:9099/identitytoolkit.googleapis.com/v1/projects/$_project/accounts:update',
    ),
    headers: const <String, String>{
      'Authorization': 'Bearer owner',
      'Content-Type': 'application/json',
    },
    body: jsonEncode(<String, Object?>{
      'localId': uid,
      'phoneNumber': '+9746${digits.substring(digits.length - 7)}',
    }),
  );
  if (r.statusCode != 200) throw StateError('no phone: ${r.body}');
}

/// Moves the time limit of [orderId] to the past and has the 15-minute job
/// run once. The Functions emulator runs no schedules, so the runner
/// (tool/journeys/run.mjs) does it when it reads this line. On an Android
/// emulator: run `npm --prefix functions run tick` when the line appears.
Future<void> endWaitingTime(String orderId) async {
  final http.Response r = await http.patch(
    Uri.parse(
      'http://$_host:8080/v1/projects/$_project/databases/(default)/documents'
      '/orders/$orderId?updateMask.fieldPaths=deadlineAt',
    ),
    headers: const <String, String>{
      'Authorization': 'Bearer owner',
      'Content-Type': 'application/json',
    },
    body: jsonEncode(<String, Object?>{
      'fields': <String, Object?>{
        'deadlineAt': <String, Object?>{
          'timestampValue': DateTime.now()
              .toUtc()
              .subtract(const Duration(minutes: 1))
              .toIso8601String(),
        },
      },
    }),
  );
  if (r.statusCode != 200) throw StateError('not changed: ${r.body}');
  // ignore: avoid_print
  print('JOURNEY NEEDS: tick');
}

/// Stands in for the camera and the gallery of the phone.
class TestPhotoPicker extends ImagePickerPlatform {
  TestPhotoPicker(this.photo);

  final Uint8List photo;

  XFile get _file =>
      XFile.fromData(photo, name: 'photo.png', mimeType: 'image/png');

  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async => _file;

  @override
  Future<LostDataResponse> getLostData() async => LostDataResponse.empty();
}
