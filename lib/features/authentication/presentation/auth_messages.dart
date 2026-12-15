import '../../../core/localization/generated/app_localizations.dart';
import '../../profile/domain/profile_validators.dart';
import '../domain/auth_failure.dart';
import '../domain/auth_validators.dart';

/// Localized text for account errors and form errors.
extension AuthMessages on AppLocalizations {
  String authFailure(AuthFailureCode code) => switch (code) {
    AuthFailureCode.invalidCredentials => authErrorInvalidCredentials,
    AuthFailureCode.emailInUse => authErrorEmailInUse,
    AuthFailureCode.weakPassword => authErrorWeakPassword,
    AuthFailureCode.invalidEmail => authErrorInvalidEmail,
    AuthFailureCode.invalidPhone => authErrorInvalidPhone,
    AuthFailureCode.invalidCode => authErrorInvalidCode,
    AuthFailureCode.codeExpired => authErrorCodeExpired,
    AuthFailureCode.tooManyRequests => authErrorTooManyRequests,
    AuthFailureCode.network => authErrorNetwork,
    AuthFailureCode.requiresRecentSignIn => authErrorRecentSignIn,
    AuthFailureCode.credentialInUse => authErrorCredentialInUse,
    AuthFailureCode.cancelled => authErrorCancelled,
    AuthFailureCode.notAvailable => authErrorNotAvailable,
    AuthFailureCode.policyOutdated => authErrorPolicyOutdated,
    AuthFailureCode.profileExists => authErrorProfileExists,
    AuthFailureCode.unknown => errorGeneric,
  };

  String? authField(AuthFieldError? error) => switch (error) {
    null => null,
    AuthFieldError.required => fieldRequired,
    AuthFieldError.invalidEmail => authErrorInvalidEmail,
    AuthFieldError.weakPassword => authPasswordRule,
    AuthFieldError.invalidPhone => authErrorInvalidPhone,
    AuthFieldError.invalidCode => authErrorInvalidCode,
  };

  String? profileField(ProfileFieldError? error, {int? max}) => switch (error) {
    null => null,
    ProfileFieldError.required => fieldRequired,
    ProfileFieldError.tooShort => profileNameTooShort,
    ProfileFieldError.tooLong => fieldTooLong(max ?? 0),
    ProfileFieldError.contactInfo => profileNoContactInfo,
  };
}
