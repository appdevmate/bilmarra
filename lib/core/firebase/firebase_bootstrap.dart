import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

import 'firebase_environment.dart';

/// The started Firebase services.
class FirebaseServices {
  const FirebaseServices({
    required this.auth,
    required this.firestore,
    required this.functions,
    required this.storage,
  });

  final FirebaseAuth auth;
  final FirebaseFirestore firestore;
  final FirebaseFunctions functions;
  final FirebaseStorage storage;
}

/// Starts Firebase once, before the first use, and connects the emulators
/// when [FirebaseEnvironment.useEmulators] is true.
Future<FirebaseServices> startFirebase(FirebaseEnvironment env) async {
  final FirebaseApp app = await Firebase.initializeApp(options: env.options);
  final FirebaseAuth auth = FirebaseAuth.instanceFor(app: app);
  final FirebaseFirestore firestore = FirebaseFirestore.instanceFor(app: app);
  final FirebaseFunctions functions = FirebaseFunctions.instanceFor(
    app: app,
    region: FirebaseEnvironment.functionsRegion,
  );
  final FirebaseStorage storage = FirebaseStorage.instanceFor(app: app);

  if (env.useEmulators) {
    final String host = env.emulatorHost ?? 'localhost';
    // A real phone needs the PC address as-is; "localhost" is mapped to
    // 10.0.2.2 on the Android emulator by the plugins.
    final bool mapHost = env.emulatorHost == null;
    await auth.useAuthEmulator(
      host,
      FirebaseEnvironment.authPort,
      automaticHostMapping: mapHost,
    );
    firestore.useFirestoreEmulator(
      host,
      FirebaseEnvironment.firestorePort,
      automaticHostMapping: mapHost,
    );
    functions.useFunctionsEmulator(
      host,
      FirebaseEnvironment.functionsPort,
      automaticHostMapping: mapHost,
    );
    await storage.useStorageEmulator(
      host,
      FirebaseEnvironment.storagePort,
      automaticHostMapping: mapHost,
    );
  } else {
    // Real project (after owner approval): App Check with the debug provider
    // in debug builds only, Play Integrity / App Attest in release builds.
    final bool debug =
        chooseAppCheckMode(useEmulators: false, debugMode: kDebugMode) ==
        AppCheckMode.debug;
    await FirebaseAppCheck.instanceFor(app: app).activate(
      providerAndroid: debug
          ? const AndroidDebugProvider()
          : const AndroidPlayIntegrityProvider(),
      providerApple: debug
          ? const AppleDebugProvider()
          : const AppleAppAttestWithDeviceCheckFallbackProvider(),
    );
  }
  return FirebaseServices(
    auth: auth,
    firestore: firestore,
    functions: functions,
    storage: storage,
  );
}
