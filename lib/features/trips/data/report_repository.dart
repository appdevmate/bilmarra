import 'package:cloud_functions/cloud_functions.dart';

import '../domain/trip_report.dart';

/// Sends a report about a trip, a review or a person through the
/// `reportContent` callable. The app can never read or write `reports`
/// (firestore.rules); the admin sees them on the dashboard.
abstract interface class ReportRepository {
  Future<void> reportTrip(String tripId, ReportReason reason, String? note);

  /// A published review by somebody else (Phase 8).
  Future<void> reportReview(String reviewId, ReportReason reason, String? note);

  /// A person, from their profile (Phase 9).
  Future<void> reportPerson(String uid, ReportReason reason, String? note);
}

class FirebaseReportRepository implements ReportRepository {
  FirebaseReportRepository(this._fn);

  final FirebaseFunctions _fn;

  @override
  Future<void> reportTrip(String tripId, ReportReason reason, String? note) =>
      _report('trip', tripId, reason, note);

  @override
  Future<void> reportReview(
    String reviewId,
    ReportReason reason,
    String? note,
  ) => _report('review', reviewId, reason, note);

  @override
  Future<void> reportPerson(String uid, ReportReason reason, String? note) =>
      _report('user', uid, reason, note);

  Future<void> _report(
    String type,
    String id,
    ReportReason reason,
    String? note,
  ) async {
    try {
      await _fn.httpsCallable('reportContent').call<Object?>(<String, Object?>{
        'targetType': type,
        'targetId': id,
        'reason': reason.id,
        'note': note == null || note.trim().isEmpty ? null : note.trim(),
      });
    } on FirebaseFunctionsException catch (e) {
      throw ReportException(switch (e.code) {
        'already-exists' => ReportFailure.alreadyReported,
        'resource-exhausted' => ReportFailure.tooManyRequests,
        'not-found' => ReportFailure.notFound,
        'unavailable' || 'deadline-exceeded' => ReportFailure.network,
        _ => ReportFailure.unknown,
      });
    }
  }
}
