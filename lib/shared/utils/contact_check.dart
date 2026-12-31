/// Finds contact details in texts that other people see. Same idea as the
/// backend (functions/src/validation.ts), which has the last word.
abstract final class ContactCheck {
  static final RegExp _digits = RegExp('[0-9٠-٩۰-۹]{8,}');
  static final RegExp _separators = RegExp(r'[\s.\-]');
  static final RegExp _email = RegExp(r'[^\s@]+@[^\s@]+\.[^\s@]+');
  static final RegExp _link = RegExp(
    r'(https?://|www\.|\bwa\.me\b|\bt\.me\b|\b[a-z0-9-]+\.(com|net|org|qa|me|io|ly|app|co|info|biz)\b)',
    caseSensitive: false,
  );
  static final RegExp _handle = RegExp(r'(^|[^\w@])@[A-Za-z0-9_.]{3,}');

  /// Whole words in Latin letters: "instant" and "install" are fine.
  static final RegExp _apps = RegExp(
    r'(\b(whats\s*app|wh?ats?ap|telegram|insta(gram)?|snap(chat)?|tik\s*tok)\b|واتس|واتساب|تلغرام|تليجرام|انستا|إنستا|سناب|تيك\s*توك)',
    caseSensitive: false,
  );

  /// Phone numbers and emails.
  static bool hasContactInfo(String text) =>
      _digits.hasMatch(text.replaceAll(_separators, '')) ||
      _email.hasMatch(text);

  /// Also links, @names and messaging apps.
  static bool hasContactOrLink(String text) =>
      hasContactInfo(text) ||
      _link.hasMatch(text) ||
      _handle.hasMatch(text) ||
      _apps.hasMatch(text);
}
