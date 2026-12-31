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
  static String tripEdit(String tripId) => '$trips/$tripId/edit';

  /// A person's public profile. [asCustomer] opens their reviews as a
  /// customer first.
  static String traveler(String uid, {bool asCustomer = false}) =>
      '$travelersBase/$uid${asCustomer ? '?as=customer' : ''}';

  // Requests (Phase 5).
  static String tripRequest(String tripId) => '$trips/$tripId/request';
  static String requestDetails(String requestId) =>
      '$orders/requests/$requestId';

  // Chat (Phase 6).
  static String requestChat(String requestId) =>
      '$orders/requests/$requestId/chat';

  // Orders (Phase 7). The order page is the request page.
  static String orderHandover(String orderId) =>
      '$orders/requests/$orderId/handover';
  static String orderMeeting(String orderId) =>
      '$orders/requests/$orderId/meeting';
  static String orderProblem(String orderId) =>
      '$orders/requests/$orderId/problem';
  static const String blockedPeople = '/profile/blocked';

  // Reviews, notifications and invites (Phase 8).
  static String orderReview(String orderId) =>
      '$orders/requests/$orderId/review';
  static const String notifications = '/notifications';
  static const String notificationSettings = '/profile/notifications';
  static const String invite = '/profile/invite';

  // Help (Phase 9). The page is public; writing needs an account.
  static const String help = '/profile/help';
  static const String helpNew = '/profile/help/new';
  static String helpNewAbout({String? orderId, String? topic}) => Uri(
    path: helpNew,
    queryParameters: <String, String>{'order': ?orderId, 'topic': ?topic},
  ).toString();
  static String helpRequest(String id) => '$help/requests/$id';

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
  static const String yourData = '/profile/data';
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
    blockedPeople,
    notifications,
    notificationSettings,
    invite,
    helpNew,
  };

  /// Firestore-style document ids in paths (letters, digits, _ and -).
  static final RegExp _tripPath = RegExp(r'^/trips/[A-Za-z0-9_-]{1,128}$');
  static final RegExp _travelerPath = RegExp(
    r'^/travelers/[A-Za-z0-9_-]{1,128}$',
  );
  static final RegExp _tripEditPath = RegExp(
    r'^/trips/[A-Za-z0-9_-]{1,128}/edit$',
  );
  static final RegExp _tripRequestPath = RegExp(
    r'^/trips/([A-Za-z0-9_-]{1,128})/request$',
  );
  static final RegExp _requestPath = RegExp(
    r'^/orders/requests/[A-Za-z0-9_-]{1,128}$',
  );

  /// Chat (Phase 6), the order steps (Phase 7) and the review (Phase 8) of a
  /// request.
  static final RegExp _requestStepPath = RegExp(
    r'^/orders/requests/[A-Za-z0-9_-]{1,128}'
    r'/(chat|handover|meeting|problem|review)$',
  );

  static final RegExp _helpRequestPath = RegExp(
    r'^/profile/help/requests/[A-Za-z0-9_-]{1,128}$',
  );

  /// The help pages: open for a signed-in person without a profile too.
  static bool isHelp(String path) =>
      path == help || path == helpNew || _helpRequestPath.hasMatch(path);

  /// True when [path] needs a signed-in user with a profile. Matches route
  /// patterns too: traveler profiles are for signed-in users only (their
  /// photos and details are not public), and so are editing a trip, the
  /// request form and request pages (Phase 5). Trip details are public.
  static bool isProtected(String path) =>
      protected.contains(path) ||
      _travelerPath.hasMatch(path) ||
      _tripEditPath.hasMatch(path) ||
      _tripRequestPath.hasMatch(path) ||
      _requestPath.hasMatch(path) ||
      _requestStepPath.hasMatch(path) ||
      _helpRequestPath.hasMatch(path);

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
    blockedPeople,
    notifications,
    notificationSettings,
    invite,
    help,
    helpNew,
  };

  /// Where a guest goes to sign in, coming back to [from] afterwards.
  ///
  /// Open it with `context.go`, never `context.push`: GoRouter runs the
  /// sign-in guard on the base location, which a push does not change, so a
  /// pushed sign-in screen loses its `from` (bug found in the Phase 3 owner
  /// check: sign-up from a trip landed on the Trips tab).
  static String signInFrom(String from) => withFrom(signIn, from);

  /// Where a guest goes when they leave sign-in without signing in: back to
  /// [from] if a guest may see it (a trip, the Trips tab), else Home.
  static String guestReturnPath(String? from) {
    final String? back = safeReturnPath(from);
    if (back == null) return home;
    final String path = Uri.parse(back).path;
    // Leaving sign-in from the request form goes back to the trip.
    final RegExpMatch? form = _tripRequestPath.firstMatch(path);
    if (form != null) return tripDetails(form.group(1)!);
    if (isProtected(path)) return home;
    return back;
  }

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
        _tripEditPath.hasMatch(uri.path) ||
        _tripRequestPath.hasMatch(uri.path) ||
        _requestPath.hasMatch(uri.path) ||
        _requestStepPath.hasMatch(uri.path) ||
        _travelerPath.hasMatch(uri.path) ||
        _helpRequestPath.hasMatch(uri.path);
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
