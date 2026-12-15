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
    case SessionStatus.unavailable:
      return null;
    case SessionStatus.signedOut:
      if (AppRoutes.protected.contains(path)) {
        return AppRoutes.withFrom(AppRoutes.signIn, path);
      }
      if (onProfileSetup) return AppRoutes.withFrom(AppRoutes.signIn, from);
      return null;
    case SessionStatus.needsProfile:
      if (onProfileSetup || onPolicy) return null;
      final String? back = onSignIn ? from : AppRoutes.safeReturnPath(path);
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
