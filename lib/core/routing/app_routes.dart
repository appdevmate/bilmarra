import '../../features/profile/domain/policy.dart';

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

  // Discovery (Phase 3).
  static const String search = '/search';
  static const String travelersBase = '/travelers';
  static const String favorites = '/profile/favorites';

  static String tripDetails(String tripId) => '$trips/$tripId';
  static String traveler(String uid) => '$travelersBase/$uid';

  // Sign-in and account (Phase 2).
  static const String signIn = '/sign-in';
  static const String signInEmail = '/sign-in/email';
  static const String signInPhone = '/sign-in/phone';
  static const String forgotPassword = '/sign-in/forgot-password';
  static const String verifyEmail = '/verify-email';
  static const String completeProfile = '/complete-profile';
  static const String policyBase = '/policy';
  static const String profileEdit = '/profile/edit';
  static const String savedAddresses = '/profile/addresses';
  static const String account = '/profile/account';
  static const String addPhone = '/profile/account/phone';
  static const String addEmail = '/profile/account/email';
  static const String changePassword = '/profile/account/password';

  static String policy(PolicyType type) => '$policyBase/${type.name}';

  /// Sign-in screens: no account needed, signed-in users are sent on.
  static const Set<String> signInFlow = <String>{
    signIn,
    signInEmail,
    signInPhone,
    forgotPassword,
  };

  /// Need a signed-in user with a completed profile (owner decision D2:
  /// browse freely, sign in to post, request or chat).
  static const Set<String> protected = <String>{
    postTrip,
    tripWizard,
    orders,
    profileEdit,
    savedAddresses,
    account,
    addPhone,
    addEmail,
    changePassword,
    favorites,
  };

  /// Firestore-style document ids in paths (letters, digits, _ and -).
  static final RegExp _tripPath = RegExp(r'^/trips/[A-Za-z0-9_-]{1,128}$');
  static final RegExp _travelerPath = RegExp(
    r'^/travelers/[A-Za-z0-9_-]{1,128}$',
  );

  /// True when [path] needs a signed-in user with a profile. Matches route
  /// patterns too: traveler profiles are for signed-in users only (their
  /// photos and details are not public). Trip details are public.
  static bool isProtected(String path) =>
      protected.contains(path) || _travelerPath.hasMatch(path);

  /// Places a signed-in user may return to after signing in. Anything else
  /// in a `from` parameter is ignored (no open redirects).
  static const Set<String> returnTargets = <String>{
    home,
    trips,
    postTrip,
    orders,
    profile,
    tripWizard,
    profileEdit,
    savedAddresses,
    account,
    favorites,
    search,
  };

  /// Adds `?from=` to [path] when [from] is set.
  static String withFrom(String path, String? from) => from == null
      ? path
      : Uri(
          path: path,
          queryParameters: <String, String>{'from': from},
        ).toString();

  /// Returns [from] only when it is a known app route. Its query (for
  /// example a trips search) is kept; fragments are dropped.
  static String? safeReturnPath(String? from) {
    if (from == null) return null;
    final Uri? uri = Uri.tryParse(from);
    if (uri == null || uri.hasScheme || uri.hasAuthority) return null;
    final bool known =
        returnTargets.contains(uri.path) ||
        _tripPath.hasMatch(uri.path) ||
        _travelerPath.hasMatch(uri.path);
    if (!known) return null;
    return uri.hasQuery ? '${uri.path}?${uri.query}' : uri.path;
  }

  /// Trips tab with a search text or category filter.
  static String tripsFiltered({String? query, String? category}) => Uri(
    path: trips,
    queryParameters: <String, String>{
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
      'category': ?category,
    },
  ).toString();

  /// Trips tab with all search parameters (see TripQuery.toParameters).
  /// [map] opens the map view.
  static String tripsWith(Map<String, String> parameters, {bool map = false}) {
    final Map<String, String> p = <String, String>{
      ...parameters,
      if (map) 'view': 'map',
    };
    return p.isEmpty ? trips : Uri(path: trips, queryParameters: p).toString();
  }
}
