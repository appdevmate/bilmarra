/// Route paths. Use these constants, never string literals in widgets.
abstract final class AppRoutes {
  static const String splash = '/splash';
  static const String language = '/language';
  static const String onboarding = '/onboarding';
  static const String home = '/home';
  static const String trips = '/trips';
  static const String postTrip = '/post-trip';
  static const String orders = '/orders';
  static const String profile = '/profile';
  static const String tripWizard = '/trip-wizard';

  /// Trips tab with a search text or category filter.
  static String tripsFiltered({String? query, String? category}) => Uri(
    path: trips,
    queryParameters: <String, String>{
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
      'category': ?category,
    },
  ).toString();
}
