import 'package:bilmarra/features/profile/data/profile_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reads the level from the map type the phone platforms return', () {
    // Android and iOS return Map<Object?, Object?>, not Map<String, dynamic>.
    final Map<Object?, Object?> native = <Object?, Object?>{
      'verificationLevel': 1,
    };
    expect(verificationLevelFrom(native), 1);
    expect(verificationLevelFrom(<String, dynamic>{'verificationLevel': 2}), 2);
    expect(verificationLevelFrom(null), 0);
    expect(verificationLevelFrom(<Object?, Object?>{}), 0);
    expect(verificationLevelFrom('x'), 0);
  });
}
