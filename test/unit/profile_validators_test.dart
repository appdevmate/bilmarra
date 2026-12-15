import 'package:bilmarra/features/profile/domain/policy.dart';
import 'package:bilmarra/features/profile/domain/profile_validators.dart';
import 'package:bilmarra/features/profile/domain/qatar_area.dart';
import 'package:bilmarra/features/profile/domain/saved_location.dart';
import 'package:bilmarra/features/profile/domain/user_profile.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('display name', () {
    test('valid names, Arabic too', () {
      expect(ProfileValidators.displayName('Sara'), isNull);
      expect(ProfileValidators.displayName('Sa'), isNull);
      expect(ProfileValidators.displayName('x' * 50), isNull);
      expect(ProfileValidators.displayName('سارة الكواري'), isNull);
    });

    test('length and contact details', () {
      expect(ProfileValidators.displayName(''), ProfileFieldError.required);
      expect(ProfileValidators.displayName('S'), ProfileFieldError.tooShort);
      expect(
        ProfileValidators.displayName('x' * 51),
        ProfileFieldError.tooLong,
      );
      expect(
        ProfileValidators.displayName('Sara 55512345'),
        ProfileFieldError.contactInfo,
      );
      expect(
        ProfileValidators.displayName('sara@mail.com'),
        ProfileFieldError.contactInfo,
      );
    });
  });

  test('bio is optional, max 300, no contact details', () {
    expect(ProfileValidators.bio(''), isNull);
    expect(ProfileValidators.bio('I go to Lusail on Fridays'), isNull);
    expect(ProfileValidators.bio('x' * 300), isNull);
    expect(ProfileValidators.bio('x' * 301), ProfileFieldError.tooLong);
    expect(
      ProfileValidators.bio('واتساب ٥٥٥١٢٣٤٥'),
      ProfileFieldError.contactInfo,
    );
    expect(ProfileValidators.hasContactInfo('call 3344 5566'), isTrue);
    expect(ProfileValidators.hasContactInfo('call 3344-55.66'), isTrue);
    expect(ProfileValidators.hasContactInfo('Trip on 12/1'), isFalse);
  });

  test('address label and note limits', () {
    expect(ProfileValidators.addressLabel('Home'), isNull);
    expect(ProfileValidators.addressLabel('x' * 40), isNull);
    expect(ProfileValidators.addressLabel(' '), ProfileFieldError.required);
    expect(ProfileValidators.addressLabel('x' * 41), ProfileFieldError.tooLong);
    expect(ProfileValidators.addressDetails('x' * 200), isNull);
    expect(
      ProfileValidators.addressDetails('x' * 201),
      ProfileFieldError.tooLong,
    );
  });

  group('saved address slots', () {
    test('first free slot, max 10', () {
      expect(SavedLocation.freeSlotId('u1', <String>[]), 'u1_0');
      expect(SavedLocation.freeSlotId('u1', <String>['u1_0', 'u1_2']), 'u1_1');
      expect(
        SavedLocation.freeSlotId(
          'u1',
          List<String>.generate(10, (int i) => 'u1_$i'),
        ),
        isNull,
      );
    });

    test('ignores other users and bad IDs', () {
      expect(SavedLocation.slotOf('u1', 'u2_0'), isNull);
      expect(SavedLocation.slotOf('u1', 'u1_x'), isNull);
      expect(SavedLocation.freeSlotId('u1', <String>['u2_0', 'u2_1']), 'u1_0');
    });
  });

  test('Qatar areas round-trip by id', () {
    for (final QatarArea area in QatarArea.values) {
      expect(QatarArea.fromId(area.id), area);
    }
    expect(QatarArea.fromId('dubai'), isNull);
  });

  test('policy versions fall back per field', () {
    final PolicyVersions v = PolicyVersions.fromJson(<String, Object>{
      'terms': '2027-01',
    });
    expect(v.terms, '2027-01');
    expect(v.privacy, PolicyVersions.fallback.privacy);
    expect(
      PolicyVersions.fromJson(null).guidelines,
      PolicyVersions.fallback.guidelines,
    );
  });

  test('createProfile data has exactly the fields the backend accepts', () {
    const NewProfile p = NewProfile(
      displayName: ' Sara ',
      city: QatarArea.alWakrah,
      preferredLanguage: 'ar',
      ageConfirmed18: true,
      acceptedPolicies: <String, String>{
        'terms': 'a',
        'privacy': 'b',
        'guidelines': 'c',
      },
    );
    final Map<String, Object?> data = p.toCallableData();
    expect(data.keys.toSet(), <String>{
      'displayName',
      'city',
      'preferredLanguage',
      'bio',
      'ageConfirmed18',
      'acceptedPolicyVersions',
    });
    expect(data['displayName'], 'Sara');
    expect(data['city'], 'al_wakrah');
  });

  test('public profile keeps only public fields and safe defaults', () {
    // Even if a document held private data by mistake, the model has no
    // field for it, so the UI cannot show it.
    final PublicProfile p = PublicProfile.fromJson('u', <String, Object?>{
      'displayName': 'Sara',
      'city': 'riyadh',
      'verificationLevel': 1,
      'email': 'leak@example.com',
      'phone': '+97455512345',
    });
    expect(p.verificationLevel, 1);
    expect(p.city, isNull, reason: 'unknown areas are ignored');
    expect(p.isSuspended, isFalse);
    expect(p.ratingCount, 0);
    final PublicProfile empty = PublicProfile.fromJson(
      'u',
      <String, Object?>{},
    );
    expect(empty.displayName, '');
    expect(empty.verificationLevel, 0);
  });
}
