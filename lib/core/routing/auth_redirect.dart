import '../../features/profile/application/profile_providers.dart';
import 'app_routes.dart';

/// Sign-in guard. Returns where to go instead of [uri], or null to stay.
///
/// - Signed-out users can browse; protected routes send them to sign-in
///   and back afterwards (`from`).
/// - Signed-in users without a profile must complete it first (email
///   sign-ups see "verify your email" first, which they may skip).
/// - Signed-in users with a profile leave the sign-in screens.
/// - While loading, nothing moves (no redirect loops, no flashes).
/// - If the profile cannot be loaded, protected routes fall back to home.
String? authRedirect(
  SessionStatus status,
  Uri uri, {
  bool needsEmailVerification = false,
}) {
  final String path = uri.path;
  final String? from = AppRoutes.safeReturnPath(uri.queryParameters['from']);
  final bool onSignIn = AppRoutes.signInFlow.contains(path);
  final bool onProfileSetup =
      path == AppRoutes.completeProfile || path == AppRoutes.verifyEmail;
  final bool onPolicy = path.startsWith('${AppRoutes.policyBase}/');

  switch (status) {
    case SessionStatus.loading:
      return null;
    case SessionStatus.unavailable:
      // The profile cannot be read (for example no connection): do not show
      // account screens without one.
      return AppRoutes.isProtected(path) ? AppRoutes.home : null;
    case SessionStatus.signedOut:
      if (AppRoutes.isProtected(path)) {
        // With the query (`?as=customer`), when the page is a known one.
        return AppRoutes.withFrom(
          AppRoutes.signIn,
          AppRoutes.safeReturnPath(uri.toString()) ?? path,
        );
      }
      if (onProfileSetup) return AppRoutes.withFrom(AppRoutes.signIn, from);
      return null;
    case SessionStatus.needsProfile:
      // Help stays open: someone who cannot make a profile can ask why.
      if (onProfileSetup || onPolicy || AppRoutes.isHelp(path)) return null;
      final String? back = onSignIn
          ? from
          : AppRoutes.safeReturnPath(uri.toString());
      return AppRoutes.withFrom(
        needsEmailVerification
            ? AppRoutes.verifyEmail
            : AppRoutes.completeProfile,
        back,
      );
    case SessionStatus.ready:
      if (onSignIn || path == AppRoutes.completeProfile) {
        return from ?? AppRoutes.home;
      }
      return null;
  }
}
