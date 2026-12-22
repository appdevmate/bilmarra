/// Why a chat action failed. Screens turn each code into Arabic or English
/// text. Never shows backend detail.
enum ChatFailureCode {
  /// The chat is read-only (request closed or chat closed). Never says why.
  chatClosed,

  /// Text holds a phone number, email, link or social handle (D2).
  contactInfo,

  /// The customer wrote their live delivery code (Phase 7).
  codeInText,

  /// The photo could not be used.
  photoInvalid,

  /// "Share my number" waits until the fee is agreed (D2).
  notAgreed,

  /// No phone number on the account.
  phoneRequired,

  /// Receipt photos: the traveler, after the fee is agreed.
  receiptNotAllowed,

  /// Another photo is still sending (one upload slot).
  photoBusy,

  /// Already reported by this user.
  alreadyReported,
  invalidInput,
  rateLimited,
  notFound,
  suspended,
  signInRequired,
  network,
  unknown,
}

class ChatFailure implements Exception {
  const ChatFailure(this.code);

  final ChatFailureCode code;

  @override
  String toString() => 'ChatFailure($code)';
}

/// Maps a callable error to [ChatFailure]. Pure: unit tested.
ChatFailure mapChatCallableError(String code, String? message) {
  final ChatFailureCode failure = switch ((code, message)) {
    ('failed-precondition', 'chat-closed') => ChatFailureCode.chatClosed,
    ('failed-precondition', 'not-agreed') => ChatFailureCode.notAgreed,
    ('failed-precondition', 'phone-required') => ChatFailureCode.phoneRequired,
    ('failed-precondition', 'receipt-not-allowed') =>
      ChatFailureCode.receiptNotAllowed,
    ('failed-precondition', 'photo-missing') => ChatFailureCode.photoInvalid,
    ('failed-precondition', 'profile-required') ||
    ('unauthenticated', _) => ChatFailureCode.signInRequired,
    ('failed-precondition', _) => ChatFailureCode.chatClosed,
    ('invalid-argument', 'contact-info') => ChatFailureCode.contactInfo,
    ('invalid-argument', 'code-in-text') => ChatFailureCode.codeInText,
    ('invalid-argument', 'invalid-photo') => ChatFailureCode.photoInvalid,
    ('invalid-argument', _) => ChatFailureCode.invalidInput,
    ('already-exists', _) => ChatFailureCode.alreadyReported,
    ('resource-exhausted', _) => ChatFailureCode.rateLimited,
    ('not-found', _) => ChatFailureCode.notFound,
    ('permission-denied', 'account-suspended') => ChatFailureCode.suspended,
    ('permission-denied', _) => ChatFailureCode.notFound,
    ('unavailable', _) || ('deadline-exceeded', _) => ChatFailureCode.network,
    _ => ChatFailureCode.unknown,
  };
  return ChatFailure(failure);
}
