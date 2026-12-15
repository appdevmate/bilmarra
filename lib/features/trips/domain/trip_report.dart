/// Reasons a user can report a trip (same list as functions/src/config.ts).
enum ReportReason { prohibitedItem, scam, contactInfo, offensive, other }

extension ReportReasonId on ReportReason {
  /// The id stored by the backend.
  String get id => switch (this) {
    ReportReason.prohibitedItem => 'prohibited_item',
    ReportReason.scam => 'scam',
    ReportReason.contactInfo => 'contact_info',
    ReportReason.offensive => 'offensive',
    ReportReason.other => 'other',
  };
}

enum ReportFailure {
  alreadyReported,
  tooManyRequests,
  notFound,
  network,
  unknown,
}

class ReportException implements Exception {
  const ReportException(this.failure);

  final ReportFailure failure;

  @override
  String toString() => 'ReportException($failure)';
}

/// Longest optional note on a report.
const int reportNoteMax = 300;
