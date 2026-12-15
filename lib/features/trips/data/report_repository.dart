import 'package:cloud_functions/cloud_functions.dart';

import '../domain/trip_report.dart';

/// Sends a trip report through the `reportContent` callable. The app can
/// never read or write `reports` (firestore.rules); moderators see them in
/// Phase 9.
abstract interface class ReportRepository {
  Future<void> reportTrip(String tripId, ReportReason reason, String? note);
}

class FirebaseReportRepository implements ReportRepository {
  FirebaseReportRepository(this._fn);

  final FirebaseFunctions _fn;

  @override
  Future<void> reportTrip(
    String tripId,
    ReportReason reason,
    String? note,
  ) async {
    try {
      await _fn.httpsCallable('reportContent').call<Object?>(<String, Object?>{
        'targetType': 'trip',
        'targetId': tripId,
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
