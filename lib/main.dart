import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/firebase/firebase_bootstrap.dart';
import 'core/firebase/firebase_environment.dart';
import 'core/firebase/firebase_providers.dart';
import 'core/firebase/local_cleanup.dart';
import 'core/preferences/preferences_provider.dart';
import 'shared/utils/formatters.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Formatters.init();
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  final FirebaseEnvironment env = FirebaseEnvironment.fromDefines();
  final FirebaseServices firebase;
  try {
    firebase = await startFirebase(env);
    await finishLocalCleanup(prefs, firebase.firestore.clearPersistence);
  } on FirebaseNotConfiguredException {
    // Release build without a real Firebase project: refuse to start.
    runApp(const StartupErrorApp());
    return;
  } on Object catch (error, stack) {
    // Any other start-up failure: show the error screen, not a blank app.
    FlutterError.reportError(
      FlutterErrorDetails(exception: error, stack: stack),
    );
    runApp(const StartupErrorApp(notConfigured: false));
    return;
  }
  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        firebaseEnvironmentProvider.overrideWithValue(env),
        firebaseAuthProvider.overrideWithValue(firebase.auth),
        firestoreProvider.overrideWithValue(firebase.firestore),
        functionsProvider.overrideWithValue(firebase.functions),
        storageProvider.overrideWithValue(firebase.storage),
      ],
      child: const BilmarraApp(),
    ),
  );
}
