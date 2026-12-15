/// Validation for profile and address forms (same limits as the backend
/// and the security rules). Returns null when valid.
enum ProfileFieldError { required, tooShort, tooLong, contactInfo }

abstract final class ProfileValidators {
  static const int nameMin = 2;
  static const int nameMax = 50;
  static const int bioMax = 300;

  static final RegExp _digits = RegExp('[0-9٠-٩۰-۹]{8,}');
  static final RegExp _separators = RegExp(r'[\s.\-]');
  static final RegExp _email = RegExp(r'[^\s@]+@[^\s@]+\.[^\s@]+');

  /// Phone numbers and emails are not allowed in public text: contact
  /// details stay private (golden rule).
  static bool hasContactInfo(String text) =>
      _digits.hasMatch(text.replaceAll(_separators, '')) ||
      _email.hasMatch(text);

  static ProfileFieldError? displayName(String? value) {
    final String v = (value ?? '').trim().replaceAll(RegExp(r'\s+'), ' ');
    if (v.isEmpty) return ProfileFieldError.required;
    if (v.length < nameMin) return ProfileFieldError.tooShort;
    if (v.length > nameMax) return ProfileFieldError.tooLong;
    if (hasContactInfo(v)) return ProfileFieldError.contactInfo;
    return null;
  }

  static ProfileFieldError? bio(String? value) {
    final String v = (value ?? '').trim();
    if (v.length > bioMax) return ProfileFieldError.tooLong;
    if (hasContactInfo(v)) return ProfileFieldError.contactInfo;
    return null;
  }

  static ProfileFieldError? addressLabel(String? value) {
    final String v = (value ?? '').trim();
    if (v.isEmpty) return ProfileFieldError.required;
    if (v.length > 40) return ProfileFieldError.tooLong;
    return null;
  }

  static ProfileFieldError? addressDetails(String? value) =>
      (value ?? '').trim().length > 200 ? ProfileFieldError.tooLong : null;
}
