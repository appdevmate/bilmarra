import 'package:material_ui/material_ui.dart';

import '../domain/admin_query.dart';
import '../l10n/generated/admin_localizations.dart';

/// Addresses of the dashboard. They hold ids only, never an email, a phone
/// number or a search text (they stay in the browser history).
abstract final class AdminRoutes {
  static const String signIn = '/sign-in';
  static const String overview = '/overview';
  static const String settings = '/settings';

  /// In the address for "every status" of a list that opens on its queue.
  static const String allStatuses = 'all';

  static String list(
    AdminListKind kind, {
    String? status,
    String? userId,
    DateTimeRange? dates,
  }) {
    final Map<String, String> query = <String, String>{
      'status': ?status,
      'user': ?userId,
      if (dates != null) ...<String, String>{
        'from': _day(dates.start),
        'to': _day(dates.end),
      },
    };
    return Uri(
      path: '/${kind.name}',
      queryParameters: query.isEmpty ? null : query,
    ).toString();
  }

  static String _day(DateTime d) => d.toIso8601String().substring(0, 10);

  /// The days in an address; null when they are missing or wrong.
  static DateTimeRange? dates(Map<String, String> query) {
    final RegExp day = RegExp(r'^\d{4}-\d{2}-\d{2}$');
    DateTime? read(String key) =>
        day.hasMatch(query[key] ?? '') ? DateTime.tryParse(query[key]!) : null;
    final DateTime? from = read('from');
    final DateTime? to = read('to');
    return from == null || to == null || to.isBefore(from)
        ? null
        : DateTimeRange(start: from, end: to);
  }

  static String page(AdminPageKind kind, String id) =>
      '/${sectionOf(kind).name}/$id';

  static AdminListKind sectionOf(AdminPageKind kind) => switch (kind) {
    AdminPageKind.report => AdminListKind.reports,
    AdminPageKind.problem => AdminListKind.problems,
    AdminPageKind.request => AdminListKind.requests,
    AdminPageKind.support => AdminListKind.support,
    AdminPageKind.identity => AdminListKind.identity,
    AdminPageKind.user => AdminListKind.users,
    AdminPageKind.trip => AdminListKind.trips,
    AdminPageKind.settings => throw ArgumentError.value(kind),
  };
}

/// Name and icon of a list, in the menu and as a page title.
extension AdminListLabels on AdminListKind {
  String label(AdminLocalizations l) => switch (this) {
    AdminListKind.signals => l.navSignals,
    AdminListKind.reports => l.navReports,
    AdminListKind.problems => l.navProblems,
    AdminListKind.users => l.navUsers,
    AdminListKind.trips => l.navTrips,
    AdminListKind.requests => l.navRequests,
    AdminListKind.support => l.navSupport,
    AdminListKind.identity => l.navIdentity,
    AdminListKind.log => l.navLog,
  };

  IconData get icon => switch (this) {
    AdminListKind.signals => Icons.manage_search,
    AdminListKind.reports => Icons.flag_outlined,
    AdminListKind.problems => Icons.report_problem_outlined,
    AdminListKind.users => Icons.people_outline,
    AdminListKind.trips => Icons.directions_car_outlined,
    AdminListKind.requests => Icons.shopping_bag_outlined,
    AdminListKind.support => Icons.support_agent,
    AdminListKind.identity => Icons.badge_outlined,
    AdminListKind.log => Icons.history,
  };
}
