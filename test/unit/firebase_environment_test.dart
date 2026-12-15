import 'package:bilmarra/core/firebase/firebase_environment.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('debug builds use the emulators by default', () {
    final FirebaseEnvironment env = FirebaseEnvironment.fromDefines(
      releaseMode: false,
    );
    expect(env.useEmulators, isTrue);
    expect(env.options.projectId, 'demo-bilmarra');
  });

  test('release builds never use the emulators or demo options', () {
    final FirebaseEnvironment env = FirebaseEnvironment.fromDefines(
      releaseMode: true,
    );
    expect(env.useEmulators, isFalse);
    expect(() => env.options, throwsA(isA<FirebaseNotConfiguredException>()));
  });

  test('demo project ID is a demo project (no real backend)', () {
    expect(FirebaseEnvironment.demoProjectId.startsWith('demo-'), isTrue);
    expect(
      FirebaseEnvironment.demoOptions.projectId,
      FirebaseEnvironment.demoProjectId,
    );
  });

  test(
    'App Check: off on emulators, debug in debug builds, attested in release',
    () {
      expect(
        chooseAppCheckMode(useEmulators: true, debugMode: true),
        AppCheckMode.off,
      );
      expect(
        chooseAppCheckMode(useEmulators: false, debugMode: true),
        AppCheckMode.debug,
      );
      expect(
        chooseAppCheckMode(useEmulators: false, debugMode: false),
        AppCheckMode.attested,
      );
    },
  );
}
