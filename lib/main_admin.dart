import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/firebase/firebase_environment.dart';
import 'core/firebase/firebase_providers.dart';
import 'core/preferences/preferences_provider.dart';
import 'features/admin/presentation/admin_app.dart';
import 'shared/utils/formatters.dart';

/// Start of the admin dashboard, a website for the owner's PC (ADR 0013):
/// `tool\run_admin.ps1`. It starts only Auth and Functions, and it never
/// shares screens with the phone app.
///
/// Test servers only. Before any hosting: web App Check, a content security
/// policy, no framing, and two-step sign-in (BLM-R-0032).
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Formatters.init();
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  final FirebaseEnvironment env = FirebaseEnvironment.fromDefines();
  final FirebaseAuth auth;
  final FirebaseFunctions functions;
  try {
    // Throws in a release build: there is no real project.
    final FirebaseApp app = await Firebase.initializeApp(options: env.options);
    final String host = env.emulatorHost ?? 'localhost';
    auth = FirebaseAuth.instanceFor(app: app);
    await auth.useAuthEmulator(host, FirebaseEnvironment.authPort);
    // The sign-in ends when the browser tab closes.
    if (kIsWeb) await auth.setPersistence(Persistence.SESSION);
    functions = FirebaseFunctions.instanceFor(
      app: app,
      region: FirebaseEnvironment.functionsRegion,
    )..useFunctionsEmulator(host, FirebaseEnvironment.functionsPort);
  } on FirebaseNotConfiguredException {
    runApp(const AdminStartError(notInRelease: true));
    return;
  } on Object catch (error, stack) {
    FlutterError.reportError(
      FlutterErrorDetails(exception: error, stack: stack),
    );
    runApp(const AdminStartError());
    return;
  }
  runApp(
    ProviderScope(
      // A failed call is shown with "Try again". No silent repeats: private
      // looks are logged and limited per day.
      retry: (_, _) => null,
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        firebaseEnvironmentProvider.overrideWithValue(env),
        firebaseAuthProvider.overrideWithValue(auth),
        functionsProvider.overrideWithValue(functions),
      ],
      child: const AdminApp(),
    ),
  );
}
