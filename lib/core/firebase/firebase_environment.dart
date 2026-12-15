import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Which Firebase backend the app talks to.
///
/// Until the owner approves a real Firebase project, the only backend is the
/// Firebase Local Emulator Suite with the demo project `demo-bilmarra`.
///
/// Safety rules (Phase 2 security review):
/// - Emulators are used only when [kReleaseMode] is false AND the
///   `USE_EMULATORS` define is true (default true in debug and profile).
/// - A release build never uses emulators or the demo options. With no real
///   project configured, a release build stops at start-up with a clear
///   error instead of running against nothing.
class FirebaseEnvironment {
  const FirebaseEnvironment({
    required this.useEmulators,
    required this.emulatorHost,
  });

  /// Reads the compile-time defines:
  /// `--dart-define=USE_EMULATORS=true|false`,
  /// `--dart-define=EMULATOR_HOST=192.168.1.20` (a real phone on Wi-Fi).
  factory FirebaseEnvironment.fromDefines({bool releaseMode = kReleaseMode}) {
    const bool wantsEmulators = bool.fromEnvironment(
      'USE_EMULATORS',
      defaultValue: true,
    );
    const String host = String.fromEnvironment('EMULATOR_HOST');
    return FirebaseEnvironment(
      useEmulators: wantsEmulators && !releaseMode,
      emulatorHost: host.isEmpty ? null : host,
    );
  }

  final bool useEmulators;

  /// Host of the PC running the emulators. Null means "localhost", which the
  /// Firebase plugins map to 10.0.2.2 on the Android emulator.
  final String? emulatorHost;

  /// Firebase project ID for the emulators. Not a secret.
  static const String demoProjectId = 'demo-bilmarra';

  static const int authPort = 9099;
  static const int firestorePort = 8080;
  static const int functionsPort = 5001;
  static const int storagePort = 9199;

  /// Region of the callable functions. Proposal (risk BLM-R-0004):
  /// me-central1, to be confirmed by the owner before the first deploy.
  static const String functionsRegion = 'me-central1';

  /// Demo options for the emulators. These values are placeholders that the
  /// emulators accept; they are not keys and grant no access to anything.
  static const FirebaseOptions demoOptions = FirebaseOptions(
    // Not a real key. Android's Functions SDK rejects keys that do not look
    // like a Google API key (AIza + 35 characters), even on the emulators.
    apiKey: 'AIzaDemoKeyForLocalEmulatorsOnlyNotReal',
    appId: '1:000000000000:android:0000000000000000000000',
    messagingSenderId: '000000000000',
    projectId: demoProjectId,
    storageBucket: '$demoProjectId.appspot.com',
  );

  /// Options to start Firebase with. Throws when no real project exists and
  /// the emulators are not allowed (release builds today).
  FirebaseOptions get options {
    if (useEmulators) return demoOptions;
    throw const FirebaseNotConfiguredException();
  }
}

/// Thrown when a build has no Firebase project to talk to.
class FirebaseNotConfiguredException implements Exception {
  const FirebaseNotConfiguredException();

  @override
  String toString() =>
      'No Firebase project is configured for this build. Use a debug build '
      'with the emulators until the owner approves a real project.';
}

/// Which App Check provider the app uses.
enum AppCheckMode {
  /// Emulators: App Check is off (the functions emulator does not check it).
  off,

  /// Real project, debug build: debug provider (token registered by hand).
  debug,

  /// Real project, release build: Play Integrity / App Attest.
  attested,
}

/// Chooses the App Check provider. A release build always uses [attested].
AppCheckMode chooseAppCheckMode({
  required bool useEmulators,
  required bool debugMode,
}) {
  if (useEmulators) return AppCheckMode.off;
  return debugMode ? AppCheckMode.debug : AppCheckMode.attested;
}
