import 'package:material_ui/material_ui.dart';

import '../domain/admin_query.dart';
import '../l10n/generated/admin_localizations.dart';

/// Addresses of the dashboard. They hold ids only, never an email, a phone
/// number or a search text (they stay in the browser history).
abstract final class AdminRoutes {
  static const String signIn = '/sign-in';
  static const String overview = '/overview';
  static const String settings = '/settings';

  static String list(AdminListKind kind, {String? status, String? userId}) =>
      Uri(
        path: '/${kind.name}',
        queryParameters: status == null && userId == null
            ? null
            : <String, String>{'status': ?status, 'user': ?userId},
      ).toString();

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
