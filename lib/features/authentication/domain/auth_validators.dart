import '../../../shared/utils/digits.dart';

/// Validation for sign-in forms. Returns null when valid. Screens map the
/// result to localized text.
enum AuthFieldError {
  required,
  invalidEmail,
  weakPassword,
  invalidPhone,
  invalidCode,
}

abstract final class AuthValidators {
  static const int minPasswordLength = 8;

  static final RegExp _email = RegExp(
    r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$',
  );

  static AuthFieldError? email(String? value) {
    final String v = (value ?? '').trim();
    if (v.isEmpty) return AuthFieldError.required;
    if (v.length > 254 || !_email.hasMatch(v)) {
      return AuthFieldError.invalidEmail;
    }
    return null;
  }

  /// At least 8 characters with a letter and a digit.
  static AuthFieldError? newPassword(String? value) {
    final String v = value ?? '';
    if (v.isEmpty) return AuthFieldError.required;
    final bool hasLetter = RegExp(r'[A-Za-z؀-ۿ]').hasMatch(v);
    final bool hasDigit = RegExp(r'[0-9]').hasMatch(normalizeDigits(v));
    if (v.length < minPasswordLength || !hasLetter || !hasDigit) {
      return AuthFieldError.weakPassword;
    }
    return null;
  }

  static AuthFieldError? existingPassword(String? value) =>
      (value ?? '').isEmpty ? AuthFieldError.required : null;

  static AuthFieldError? qatarPhone(String? value) {
    if ((value ?? '').trim().isEmpty) return AuthFieldError.required;
    return toQatarE164(value!) == null ? AuthFieldError.invalidPhone : null;
  }

  static AuthFieldError? smsCode(String? value) {
    final String v = normalizeDigits((value ?? '').trim());
    if (v.isEmpty) return AuthFieldError.required;
    return RegExp(r'^[0-9]{6}$').hasMatch(v)
        ? null
        : AuthFieldError.invalidCode;
  }

  /// Turns a Qatar mobile number typed in any common way into E.164
  /// (+974XXXXXXXX). Accepts Arabic digits, spaces, dashes, a leading
  /// +974 or 00974. Qatar mobiles have 8 digits starting with 3, 5, 6 or 7.
  /// Returns null if it is not a Qatar mobile number.
  static String? toQatarE164(String input) {
    String digits = normalizeDigits(input).replaceAll(RegExp(r'[\s\-()]'), '');
    if (digits.startsWith('+974')) {
      digits = digits.substring(4);
    } else if (digits.startsWith('00974')) {
      digits = digits.substring(5);
    } else if (digits.length == 11 && digits.startsWith('974')) {
      digits = digits.substring(3);
    }
    if (!RegExp(r'^[3567][0-9]{7}$').hasMatch(digits)) return null;
    return '+974$digits';
  }
}
