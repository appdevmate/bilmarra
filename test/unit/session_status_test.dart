import 'package:bilmarra/features/authentication/application/auth_providers.dart';
import 'package:bilmarra/features/profile/application/profile_providers.dart';
import 'package:bilmarra/features/profile/domain/qatar_area.dart';
import 'package:bilmarra/features/profile/domain/user_profile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';
import '../helpers/test_app.dart';

void main() {
  Future<SessionStatus> settle(ProviderContainer c) async {
    final ProviderSubscription<SessionStatus> sub = c.listen(
      sessionStatusProvider,
      (_, _) {},
    );
    for (int i = 0; i < 5; i++) {
      await Future<void>.delayed(Duration.zero);
    }
    final SessionStatus s = c.read(sessionStatusProvider);
    sub.close();
    return s;
  }

  ProviderContainer container(
    FakeAuthRepository auth,
    FakeProfileRepository profiles,
  ) {
    final ProviderContainer c = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        profileRepositoryProvider.overrideWithValue(profiles),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  test('signed out', () async {
    expect(
      await settle(container(FakeAuthRepository(), FakeProfileRepository())),
      SessionStatus.signedOut,
    );
  });

  test('signed in without a profile needs one', () async {
    expect(
      await settle(
        container(
          FakeAuthRepository(signedIn: kTestUser),
          FakeProfileRepository(),
        ),
      ),
      SessionStatus.needsProfile,
    );
  });

  test('signed in with a profile is ready, and follows sign-out', () async {
    final FakeAuthRepository auth = FakeAuthRepository(signedIn: kTestUser);
    final ProviderContainer c = container(
      auth,
      FakeProfileRepository(
        profiles: <String, PublicProfile>{
          kTestUser.uid: PublicProfile(
            uid: kTestUser.uid,
            displayName: 'Sara',
            city: QatarArea.doha,
          ),
        },
      ),
    );
    final ProviderSubscription<SessionStatus> sub = c.listen(
      sessionStatusProvider,
      (_, _) {},
    );
    addTearDown(sub.close);
    expect(await settle(c), SessionStatus.ready);
    await auth.signOut();
    expect(await settle(c), SessionStatus.signedOut);
  });
}
