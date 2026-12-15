import 'package:bilmarra/features/authentication/domain/auth_validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('email', () {
    test('accepts normal addresses, trims spaces', () {
      expect(AuthValidators.email('sara@example.com'), isNull);
      expect(AuthValidators.email('  a.b+c@mail.qa '), isNull);
    });

    test('rejects empty and malformed', () {
      expect(AuthValidators.email(''), AuthFieldError.required);
      expect(AuthValidators.email(null), AuthFieldError.required);
      for (final String bad in <String>[
        'sara',
        'sara@',
        '@x.com',
        'a@b',
        'a b@c.com',
      ]) {
        expect(
          AuthValidators.email(bad),
          AuthFieldError.invalidEmail,
          reason: bad,
        );
      }
    });
  });

  group('new password', () {
    test('needs 8+ characters with a letter and a digit', () {
      expect(AuthValidators.newPassword('abcdefg1'), isNull);
      expect(AuthValidators.newPassword('كلمةسر١٢٣٤'), isNull);
      expect(AuthValidators.newPassword('abc1'), AuthFieldError.weakPassword);
      expect(
        AuthValidators.newPassword('abcdefgh'),
        AuthFieldError.weakPassword,
      );
      expect(
        AuthValidators.newPassword('12345678'),
        AuthFieldError.weakPassword,
      );
      expect(AuthValidators.newPassword(''), AuthFieldError.required);
    });

    test('existing password only needs to be filled', () {
      expect(AuthValidators.existingPassword('x'), isNull);
      expect(AuthValidators.existingPassword(''), AuthFieldError.required);
    });
  });

  group('Qatar mobile number', () {
    test('normalises common ways of typing it', () {
      expect(AuthValidators.toQatarE164('55512345'), '+97455512345');
      expect(AuthValidators.toQatarE164('5551 2345'), '+97455512345');
      expect(AuthValidators.toQatarE164('+974 3312-3456'), '+97433123456');
      expect(AuthValidators.toQatarE164('0097466123456'), '+97466123456');
      expect(AuthValidators.toQatarE164('97477123456'), '+97477123456');
      expect(AuthValidators.toQatarE164('٥٥٥١٢٣٤٥'), '+97455512345');
      expect(AuthValidators.toQatarE164('۷۷۱۲۳۴۵۶'), '+97477123456');
    });

    test('rejects numbers that are not Qatar mobiles', () {
      for (final String bad in <String>[
        '4441234',
        '44412345',
        '555123456',
        '+971501234567',
        'abc',
      ]) {
        expect(AuthValidators.toQatarE164(bad), isNull, reason: bad);
        expect(
          AuthValidators.qatarPhone(bad),
          AuthFieldError.invalidPhone,
          reason: bad,
        );
      }
      expect(AuthValidators.qatarPhone(''), AuthFieldError.required);
    });
  });

  test('SMS code is exactly 6 digits, Arabic digits allowed', () {
    expect(AuthValidators.smsCode('123456'), isNull);
    expect(AuthValidators.smsCode('١٢٣٤٥٦'), isNull);
    expect(AuthValidators.smsCode('12345'), AuthFieldError.invalidCode);
    expect(AuthValidators.smsCode('12a456'), AuthFieldError.invalidCode);
    expect(AuthValidators.smsCode(''), AuthFieldError.required);
  });
}
