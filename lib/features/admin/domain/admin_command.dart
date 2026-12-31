/// One change by the admin: the callable and its data. The server checks
/// every rule again and writes the log entry with the change.
class AdminCommand {
  const AdminCommand(this.function, this.data);

  AdminCommand.decideReport(String id, {required bool resolved, String? note})
    : this('decideReport', <String, Object?>{
        'reportId': id,
        'decision': resolved ? 'resolved' : 'dismissed',
        'note': note,
      });

  AdminCommand.resolveProblem({
    required String orderId,
    required String problemId,
    required bool completed,
    String? note,
  }) : this('resolveDispute', <String, Object?>{
         'orderId': orderId,
         'disputeId': problemId,
         'result': completed ? 'completed' : 'cancelled',
         'note': note,
       });

  AdminCommand.moderateReview(
    String id, {
    required bool hide,
    String? reason,
    String? note,
  }) : this('moderateReview', <String, Object?>{
         'reviewId': id,
         'hide': hide,
         'reason': reason,
         'note': note,
       });

  AdminCommand.suspend(String uid, {String? reason, String? note})
    : this('setSuspension', <String, Object?>{
        'uid': uid,
        'suspended': true,
        'reason': reason,
        'note': note,
      });

  AdminCommand.liftSuspension(String uid, {String? note})
    : this('setSuspension', <String, Object?>{
        'uid': uid,
        'suspended': false,
        'note': note,
      });

  AdminCommand.clearProfile(
    String uid, {
    required bool photo,
    String? reason,
    String? note,
  }) : this('clearProfileContent', <String, Object?>{
         'uid': uid,
         'field': photo ? 'photo' : 'bio',
         'reason': reason,
         'note': note,
       });

  AdminCommand.cancelTrip(String id, {String? reason, String? note})
    : this('adminCancelTrip', <String, Object?>{
        'tripId': id,
        'reason': reason,
        'note': note,
      });

  AdminCommand.cancelRequest(String id, {String? reason, String? note})
    : this('adminCancelRequest', <String, Object?>{
        'requestId': id,
        'reason': reason,
        'note': note,
      });

  AdminCommand.decideIdentity(
    String uid, {
    required String decision,
    String? reason,
    String? note,
  }) : this('decideIdentityCheck', <String, Object?>{
         'uid': uid,
         'decision': decision,
         'reason': ?reason,
         'note': note,
       });

  AdminCommand.answerSupport(String id, String text)
    : this('answerSupport', <String, Object?>{
        'supportId': id,
        'text': text.trim(),
      });

  AdminCommand.closeSupport(String id)
    : this('closeSupport', <String, Object?>{'supportId': id});

  AdminCommand.updateWords({
    required List<String> refuse,
    required List<String> check,
  }) : this('updateBlockedWords', <String, Object?>{
         'refuse': refuse,
         'check': check,
       });

  AdminCommand.setInvites({required bool enabled})
    : this('updateSettings', <String, Object?>{'referralEnabled': enabled});

  /// [contact]: a phone number or an email. The server keeps neither.
  /// [all]: every sign-in of the same person, for a wrong suspension.
  AdminCommand.removeRejoinBlock(
    String contact, {
    required bool all,
    String? note,
  }) : this('removeRejoinBlock', <String, Object?>{
         'contact': contact.trim(),
         'all': all,
         'note': note,
       });

  /// The admin looked at the signals of a person (Phase 10, D2).
  AdminCommand.lookedAtSignal(String uid, {String? note})
    : this('lookedAtSignal', <String, Object?>{'uid': uid, 'note': note});

  final String function;
  final Map<String, Object?> data;
}

/// Limits and reasons. Keep in sync with functions/src/config.ts.
abstract final class AdminRules {
  static const int noteMin = 5;
  static const int noteMax = 500;
  static const int answerMax = 1000;
  static const int wordsMax = 500;
  static const int wordMin = 2;
  static const int wordMax = 40;

  static const List<String> suspendReasons = <String>[
    'prohibited_items',
    'scam',
    'offensive',
    'fake_account',
    'other',
  ];
  static const List<String> removalReasons = <String>[
    'prohibited_item',
    'scam',
    'contact_info',
    'offensive',
    'other',
  ];
  static const List<String> hideReviewReasons = <String>[
    'offensive',
    'contact_info',
    'false_review',
    'other',
  ];
  static const List<String> showReviewReasons = <String>['mistake', 'other'];
  static const List<String> identityReasons = <String>[
    'unclear',
    'no_match',
    'other',
  ];

  /// Steps where an admin can still cancel (move M22, before purchase).
  static const Set<String> cancellable = <String>{
    'submitted',
    'reviewing',
    'negotiating',
    'quote_accepted',
    'traveler_accepted',
    'shopping',
  };
  static const Set<String> endedOrders = <String>{
    'completed',
    'cancelled',
    'expired',
  };

  /// One word or phrase per line. Null: a line breaks a limit.
  static List<String>? parseWords(String text) {
    final Set<String> words = <String>{
      for (final String line in text.split('\n'))
        if (line.trim().isNotEmpty) line.trim(),
    };
    return words.length <= wordsMax && badWordLine(text) == null
        ? words.toList()
        : null;
  }

  /// A Qatar number (with or without +974), an international one or an email.
  /// Arabic digits are fine: the server reads them too.
  static bool isContact(String text) {
    final String t = text.trim();
    final String phone = t.replaceAll(RegExp(r'[\s()-]'), '');
    return RegExp(r'^[^\s@]{1,64}@[^\s@]{1,190}$').hasMatch(t) ||
        RegExp(r'^(\+[0-9\u0660-\u0669]{8,15}|[0-9\u0660-\u0669]{8})$')
            .hasMatch(phone);
  }

  static final RegExp _letter = RegExp(r'\p{L}', unicode: true);

  /// The first line that breaks a rule (from 1), or null.
  static int? badWordLine(String text) {
    for (final (int i, String line) in text.split('\n').indexed) {
      final String w = line.trim();
      if (w.isEmpty) continue;
      if (w.length < wordMin || w.length > wordMax || !_letter.hasMatch(w)) {
        return i + 1;
      }
    }
    return null;
  }
}
