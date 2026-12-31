import '../../../core/localization/generated/app_localizations.dart';
import '../../profile/domain/profile_validators.dart';
import '../../../core/errors/app_failure.dart';
import '../domain/auth_validators.dart';

/// Localized text for account errors and form errors.
extension AuthMessages on AppLocalizations {
  String authFailure(AppFailureCode code) => switch (code) {
    AppFailureCode.invalidCredentials => authErrorInvalidCredentials,
    AppFailureCode.emailInUse => authErrorEmailInUse,
    AppFailureCode.weakPassword => authErrorWeakPassword,
    AppFailureCode.invalidEmail => authErrorInvalidEmail,
    AppFailureCode.invalidPhone => authErrorInvalidPhone,
    AppFailureCode.invalidCode => authErrorInvalidCode,
    AppFailureCode.codeExpired => authErrorCodeExpired,
    AppFailureCode.tooManyRequests => authErrorTooManyRequests,
    AppFailureCode.network => authErrorNetwork,
    AppFailureCode.requiresRecentSignIn => authErrorRecentSignIn,
    AppFailureCode.credentialInUse => authErrorCredentialInUse,
    AppFailureCode.cancelled => authErrorCancelled,
    AppFailureCode.notAvailable => authErrorNotAvailable,
    AppFailureCode.policyOutdated => authErrorPolicyOutdated,
    AppFailureCode.profileExists => authErrorProfileExists,
    AppFailureCode.textNotAllowed => profileTextNotAllowed,
    AppFailureCode.contactInText => profileContactNotAllowed,
    AppFailureCode.suspended => tripActionSuspended,
    AppFailureCode.blocked => accountBlocked,
    AppFailureCode.unknown => errorGeneric,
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
