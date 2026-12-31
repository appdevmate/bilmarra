// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Bilmarra';

  @override
  String get appSlogan =>
      'Going somewhere? Earn money by bringing something for someone else.';

  @override
  String get loading => 'Loading';

  @override
  String get errorGeneric => 'Something went wrong.';

  @override
  String get retry => 'Try again';

  @override
  String get comingSoon => 'Coming soon';

  @override
  String get languageTitle => 'Choose your language';

  @override
  String get languageSubtitle => 'You can change it later in your account.';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageEnglish => 'English';

  @override
  String get continueButton => 'Continue';

  @override
  String get onboardingTitle1 => 'Going somewhere?';

  @override
  String get onboardingBody1 =>
      'Post where you are going and bring items for people nearby.';

  @override
  String get onboardingTitle2 => 'Need something?';

  @override
  String get onboardingBody2 =>
      'Find someone already going there and ask them to bring it.';

  @override
  String get onboardingTitle3 => 'Agree and stay safe';

  @override
  String get onboardingBody3 =>
      'You agree on the fee and payment together. The app does not handle money. Meet in public places.';

  @override
  String get onboardingNext => 'Next';

  @override
  String get onboardingSkip => 'Skip';

  @override
  String get onboardingStart => 'Get started';

  @override
  String onboardingPageLabel(int current, int total) {
    return 'Page $current of $total';
  }

  @override
  String get navHome => 'Home';

  @override
  String get navTrips => 'Trips';

  @override
  String get navPostTrip => 'Post trip';

  @override
  String get navOrders => 'Orders';

  @override
  String get navProfile => 'Profile';

  @override
  String get homeWelcome => 'Where are you going today?';

  @override
  String get homeSearchHint => 'Search places, malls or shops';

  @override
  String get homeCurrentCity => 'Your area';

  @override
  String get cityDoha => 'Doha';

  @override
  String get homeNotifications => 'Notifications';

  @override
  String get homeCategories => 'Categories';

  @override
  String get categoryMalls => 'Malls';

  @override
  String get categoryCoffee => 'Coffee Shops';

  @override
  String get categoryRestaurants => 'Restaurants';

  @override
  String get categorySupermarkets => 'Supermarkets';

  @override
  String get categoryElectronics => 'Electronics';

  @override
  String get categoryPharmacies => 'Pharmacies';

  @override
  String get categoryCinema => 'Cinema';

  @override
  String get categoryTravel => 'Travel';

  @override
  String get categoryOther => 'Other Places';

  @override
  String get sectionNearYou => 'Trips Near You';

  @override
  String get sectionToday => 'Happening Today';

  @override
  String get sectionPopular => 'Popular Destinations';

  @override
  String get sectionInternational => 'International Travelers';

  @override
  String get sectionRecent => 'Recently Posted Trips';

  @override
  String get seeAll => 'See all';

  @override
  String get imGoing => 'I\'m Going';

  @override
  String get sampleDataBanner =>
      'Sample data for testing. These are not real trips.';

  @override
  String get emptyTrips => 'No trips yet.';

  @override
  String get emptyTripsHint => 'Be the first to post a trip.';

  @override
  String tripDeparts(String time) {
    return 'Leaves $time';
  }

  @override
  String tripReturns(String time) {
    return 'Back $time';
  }

  @override
  String tripDistanceKm(String km) {
    return 'About $km km from your area';
  }

  @override
  String tripDistanceFromArea(String km, String area) {
    return 'About $km km from your area ($area)';
  }

  @override
  String tripSpotsLeft(int available, int total) {
    return '$available of $total spots left';
  }

  @override
  String tripAccepted(int count) {
    return '$count accepted';
  }

  @override
  String tripFeeFrom(String amount) {
    return 'Fee from $amount';
  }

  @override
  String currencyAmount(String amount) {
    return '$amount QAR';
  }

  @override
  String ratingLabel(String rating) {
    return 'Rating $rating';
  }

  @override
  String get newTraveler => 'New traveler';

  @override
  String verifiedLevel(int level) {
    return 'Verified level $level';
  }

  @override
  String get notVerified => 'Not verified';

  @override
  String get tripsTitle => 'Trips';

  @override
  String tripsResultsFor(String query) {
    return 'Results for \"$query\"';
  }

  @override
  String get clearFilter => 'Clear';

  @override
  String get postTripTitle => 'Post a trip';

  @override
  String get postTripIntro =>
      'Going somewhere? Tell people and bring items for them.';

  @override
  String get wizardTitle => 'New trip';

  @override
  String wizardStepOf(int step, int total) {
    return 'Step $step of $total';
  }

  @override
  String get wizardBack => 'Back';

  @override
  String get wizardNext => 'Next';

  @override
  String get wizardPublish => 'Publish trip';

  @override
  String get wizardClose => 'Close';

  @override
  String get stepDestinationTitle => 'Where are you going?';

  @override
  String get stepDestinationSearchHint => 'Search a place';

  @override
  String get stepDestinationPlacesNote =>
      'Choose from our list of places. More places come later.';

  @override
  String get stepDestinationNoResults => 'No places found.';

  @override
  String get stepCategoryTitle => 'What kind of place is it?';

  @override
  String get stepDepartureTitle => 'When do you leave?';

  @override
  String get stepReturnTitle => 'When will you be back?';

  @override
  String get pickDate => 'Pick date';

  @override
  String get pickTime => 'Pick time';

  @override
  String get notSelected => 'Not selected yet';

  @override
  String get stepStartAreaTitle => 'Which area do you start from?';

  @override
  String get stepStartAreaNote =>
      'Only the area is shown, never your exact location.';

  @override
  String get stepDeliveryTitle => 'How will you hand over items?';

  @override
  String get deliveryMeetPublic => 'Meet at a public location';

  @override
  String get deliveryToCustomer => 'Deliver to customer';

  @override
  String get deliveryPickup => 'Arrange pickup';

  @override
  String get deliveryPublicTip => 'Public places are safer.';

  @override
  String get stepCapacityTitle => 'How much can you carry?';

  @override
  String get capacityMaxRequests => 'Maximum requests';

  @override
  String get capacitySmallOnly => 'Small items only';

  @override
  String get capacityNoFragile => 'No fragile items';

  @override
  String get capacityMaxKg => 'Maximum weight in kg (optional)';

  @override
  String get decrease => 'Decrease';

  @override
  String get increase => 'Increase';

  @override
  String get stepFeeTitle => 'Minimum service fee';

  @override
  String get stepFeeLabel => 'Fee in QAR';

  @override
  String get stepFeeInfo =>
      'For information only. The app does not handle money. You and the customer agree on the fee and payment yourselves.';

  @override
  String get stepNotesTitle => 'Notes (optional)';

  @override
  String get stepNotesHint =>
      'For example: I can only shop on the ground floor.';

  @override
  String get stepReviewTitle => 'Check and publish';

  @override
  String get safetyReminder =>
      'Safety: agree before buying, keep receipts, and meet in public.';

  @override
  String get reviewDestination => 'Destination';

  @override
  String get reviewCategory => 'Category';

  @override
  String get reviewDeparture => 'Leaves';

  @override
  String get reviewReturn => 'Back';

  @override
  String get reviewStartArea => 'Starts from';

  @override
  String get reviewDelivery => 'Handover';

  @override
  String get reviewCapacity => 'Capacity';

  @override
  String get reviewFee => 'Minimum fee';

  @override
  String get reviewNotes => 'Notes';

  @override
  String get reviewNone => 'None';

  @override
  String capacitySummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Up to $count requests',
      one: 'Up to 1 request',
    );
    return '$_temp0';
  }

  @override
  String capacityKgSummary(int kg) {
    return 'Max $kg kg';
  }

  @override
  String get publishSuccess => 'Trip published.';

  @override
  String get publishError => 'Could not publish the trip.';

  @override
  String get errorDestinationRequired => 'Choose a destination.';

  @override
  String get errorCategoryRequired => 'Choose a category.';

  @override
  String get errorDepartureRequired => 'Choose when you leave.';

  @override
  String get errorDepartureInPast => 'Departure must be in the future.';

  @override
  String get errorReturnRequired => 'Choose when you will be back.';

  @override
  String get errorReturnBeforeDeparture => 'Return must be after departure.';

  @override
  String get errorStartAreaRequired => 'Choose a starting area.';

  @override
  String get errorDeliveryRequired => 'Choose at least one handover option.';

  @override
  String errorMaxRequestsRange(int min, int max) {
    return 'Choose between $min and $max requests.';
  }

  @override
  String errorMaxKgInvalid(int min, int max) {
    return 'Enter a weight from $min to $max kg.';
  }

  @override
  String get errorFeeRequired => 'Enter a fee.';

  @override
  String errorFeeInvalid(int min, int max) {
    return 'Enter a whole number from $min to $max.';
  }

  @override
  String errorNotesTooLong(int max) {
    return 'Notes must be $max characters or less.';
  }

  @override
  String get profileTitle => 'My account';

  @override
  String get profileGuest => 'Guest';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get travelerYou => 'You';

  @override
  String get discardTitle => 'Discard this trip?';

  @override
  String get discardBody => 'What you entered will be lost.';

  @override
  String get discardConfirm => 'Discard';

  @override
  String get keepEditing => 'Keep editing';

  @override
  String get testServerBanner =>
      'Test mode: local test servers. Accounts here are not real and nothing is sent.';

  @override
  String get startupNotConfigured =>
      'This build is not connected to a server yet. Please use a test build.';

  @override
  String get startupFailed =>
      'Bilmarra could not start. Check your connection, then close and open the app again.';

  @override
  String get fieldRequired => 'Required';

  @override
  String fieldTooLong(int max) {
    return 'Too long (max $max characters)';
  }

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get saved => 'Saved';

  @override
  String get delete => 'Delete';

  @override
  String get add => 'Add';

  @override
  String get later => 'Later';

  @override
  String get signOut => 'Sign out';

  @override
  String get signOutConfirmTitle => 'Sign out?';

  @override
  String get signOutConfirmBody =>
      'You can sign in again any time. Your account and data stay.';

  @override
  String resendIn(int seconds) {
    return 'Resend in ${seconds}s';
  }

  @override
  String get stepDone => 'done';

  @override
  String get stepNotDone => 'not done yet';

  @override
  String verificationStepStatus(String step, String status) {
    return '$step: $status';
  }

  @override
  String get authWelcomeTitle => 'Sign in to Bilmarra';

  @override
  String get authWelcomeBody =>
      'Sign in to post trips, request items and chat. You can browse without an account.';

  @override
  String get authContinuePhone => 'Continue with phone';

  @override
  String get authContinueEmail => 'Continue with email';

  @override
  String get authContinueGoogle => 'Continue with Google';

  @override
  String get authContinueApple => 'Continue with Apple';

  @override
  String get authProviderGoogle => 'Google';

  @override
  String get authProviderApple => 'Apple';

  @override
  String get authContinue => 'Continue';

  @override
  String get authBrowseAsGuest => 'Browse without an account';

  @override
  String get authPoliciesNote => 'By continuing you agree to:';

  @override
  String get authSignIn => 'Sign in';

  @override
  String get authCreateAccount => 'Create account';

  @override
  String get authSignInOrCreate => 'Sign in or create an account';

  @override
  String get authEmailLabel => 'Email';

  @override
  String get authPasswordLabel => 'Password';

  @override
  String get authPasswordRule =>
      'At least 8 characters, with a letter and a number.';

  @override
  String get authShowPassword => 'Show password';

  @override
  String get authHidePassword => 'Hide password';

  @override
  String get authForgotPassword => 'Forgot password?';

  @override
  String get authResetTitle => 'Reset password';

  @override
  String get authResetBody =>
      'Enter your email. We will send you a link to set a new password.';

  @override
  String get authResetSend => 'Send link';

  @override
  String get authResetSentTitle => 'Check your email';

  @override
  String get authResetSentBody =>
      'If an account uses this email, a reset link is on its way.';

  @override
  String authTestAccountTitle(String provider) {
    return 'Test $provider account';
  }

  @override
  String get authTestAccountBody =>
      'Test mode: real sign-in is switched on later. Type any email to make a test account.';

  @override
  String get authErrorInvalidCredentials => 'Wrong email or password.';

  @override
  String get authErrorEmailInUse =>
      'Could not create the account. If you already have one, sign in instead.';

  @override
  String get authErrorWeakPassword => 'Choose a stronger password.';

  @override
  String get authErrorInvalidEmail => 'Enter a valid email.';

  @override
  String get authErrorInvalidPhone => 'Enter a Qatar mobile number (8 digits).';

  @override
  String get authErrorInvalidCode => 'The code is not correct.';

  @override
  String get authErrorCodeExpired => 'The code expired. Ask for a new one.';

  @override
  String get authErrorTooManyRequests =>
      'Too many tries. Wait a little and try again.';

  @override
  String get authErrorNetwork =>
      'No connection. Check the internet and try again.';

  @override
  String get authErrorRecentSignIn => 'For your safety, sign in again first.';

  @override
  String get authErrorCredentialInUse =>
      'This is already linked to another account.';

  @override
  String get authErrorCancelled => 'Sign-in was cancelled.';

  @override
  String get authErrorNotAvailable => 'This option is not available yet.';

  @override
  String get authErrorPolicyOutdated =>
      'The terms were updated. Please read and accept them again.';

  @override
  String get accountBlocked =>
      'You can\'t use this account on Bilmarra right now. If you think this is a mistake, write to us.';

  @override
  String get profileTextNotAllowed =>
      'This text is not allowed on Bilmarra. Please change it.';

  @override
  String get completeProfileWrite => 'Problem with your account? Write to us';

  @override
  String get detailsTimesPhoneNote =>
      'Times are rounded to the hour. Confirm your phone number to see the exact times and the traveler\'s notes.';

  @override
  String get authErrorProfileExists => 'Your profile already exists.';

  @override
  String get phoneLabel => 'Mobile number';

  @override
  String get phoneHint => '5555 1234';

  @override
  String get phonePrefix => '+974 ';

  @override
  String get phoneEnterBody =>
      'We will send a 6-digit code to your Qatar mobile number.';

  @override
  String get phoneSendCode => 'Send code';

  @override
  String phoneCodeSentTo(String phone) {
    return 'Enter the 6-digit code sent to $phone.';
  }

  @override
  String get phoneTestCodeHint =>
      'Test mode: no SMS is sent. Find the code in the Firebase Emulator UI (Authentication) or its log.';

  @override
  String get phoneCodeLabel => 'Code';

  @override
  String get phoneConfirm => 'Confirm';

  @override
  String get phoneChangeNumber => 'Change number';

  @override
  String get phoneResendCode => 'Resend code';

  @override
  String get phoneAddTitle => 'Add mobile number';

  @override
  String get phoneAdded => 'Mobile number added and verified.';

  @override
  String get verifyEmailTitle => 'Verify your email';

  @override
  String verifyEmailBody(String email) {
    return 'We sent a link to $email. Open it, then come back here.';
  }

  @override
  String get verifyEmailTestHint =>
      'Test mode: the link is in the Firebase Emulator log.';

  @override
  String get verifyEmailDone => 'I opened the link';

  @override
  String get verifyEmailResend => 'Send the link again';

  @override
  String get verifyEmailSent => 'Verification email sent.';

  @override
  String get verifyEmailNotYet =>
      'Not verified yet. Open the link in the email first.';

  @override
  String get completeProfileTitle => 'Your profile';

  @override
  String get completeProfileBody =>
      'A few details so people know who they deal with. Your email and phone stay private.';

  @override
  String get completeProfileSubmit => 'Save and continue';

  @override
  String get profileNameLabel => 'Full name';

  @override
  String get profileNameHelper => 'Shown to other users.';

  @override
  String get profileNameTooShort => 'Too short';

  @override
  String get profileNoContactInfo =>
      'Do not add phone numbers or emails here. They stay private.';

  @override
  String get profileCityLabel => 'City / area';

  @override
  String get profileCountry => 'Country: Qatar';

  @override
  String get profileBioLabel => 'Short bio (optional)';

  @override
  String get profileBioHelper => 'For example: I drive to Lusail every Friday.';

  @override
  String get profileAgeConfirm => 'I am 18 years old or older.';

  @override
  String get profileAgeRequired => 'You must be 18 or older to use Bilmarra.';

  @override
  String get profilePoliciesConfirm =>
      'I accept the Terms of Service, Privacy Policy and Community Guidelines.';

  @override
  String get profilePoliciesRequired => 'Please accept to continue.';

  @override
  String policyTitle(String type) {
    String _temp0 = intl.Intl.selectLogic(type, {
      'terms': 'Terms of Service',
      'privacy': 'Privacy Policy',
      'guidelines': 'Community Guidelines',
      'other': 'Policy',
    });
    return '$_temp0';
  }

  @override
  String get policyDraftBanner =>
      'DRAFT for testing. A lawyer must review this text before launch.';

  @override
  String policyBody(String type) {
    String _temp0 = intl.Intl.selectLogic(type, {
      'terms': 'Bilmarra connects people who are already going somewhere with people who need something brought. Bilmarra does not handle payments. The item price, the fee and how to pay are agreed privately between users, and Bilmarra is not a party to that agreement. You must be 18 or older. Do not request or carry prohibited items. Meet in public places, keep receipts, and agree before buying. We may suspend accounts that break these terms.',
      'privacy': 'We collect your name, email, phone number, city, profile photo and the content you add. Your email and phone number are private: other users never see them, unless you choose to share your number in an order chat. We do not show your live location. Photos are cleaned of location data before upload. You can delete your account at any time in Account and security; this deletes your profile, private details, saved addresses and photo. Chats and item details are deleted 6 months after an order ends, trips and orders after 24 months, and reports with their proof (this can include a name, a text or a photo) 12 months after our decision, also after you delete your account. If a report or problem is open, we keep what it needs until it is decided. Questions to our team are deleted after 12 months. If an account was suspended when it is deleted, we keep a coded form of its phone number, email and sign-in for 12 months, so that the person cannot simply come back. The history of suspensions stays 12 months after the account is deleted. Internal logs with account numbers stay up to 24 months. Stars you gave stay without your name.',
      'guidelines': 'Be honest and respectful. Describe items truthfully. No illegal, dangerous, counterfeit or restricted items. No contact details in public profiles or trip notes. Meet in public places. Report anything suspicious. Repeated or serious breaches lead to suspension.',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get profileGuestBody =>
      'Sign in to post trips, request items and see your orders.';

  @override
  String get profileFinishTitle => 'Finish your profile';

  @override
  String get profileFinishBody =>
      'Add your name and area to post trips, send requests and chat.';

  @override
  String get profileFinishButton => 'Finish profile';

  @override
  String get profileEdit => 'Edit profile';

  @override
  String get viewModeTitle => 'I am using Bilmarra as';

  @override
  String get viewModeCustomer => 'Customer';

  @override
  String get viewModeTraveler => 'Traveler';

  @override
  String get viewModeHelp => 'One account does both. Switch any time.';

  @override
  String get photoChange => 'Change photo';

  @override
  String get photoFromGallery => 'Choose from gallery';

  @override
  String get photoFromCamera => 'Take a photo';

  @override
  String get photoRemove => 'Remove photo';

  @override
  String get photoInvalid => 'This photo cannot be used. Try another one.';

  @override
  String get photoPickFailed =>
      'Could not open your photos or camera. Check the app\'s permissions in Settings.';

  @override
  String get photoPrivacyNote =>
      'Location data is removed from photos before upload.';

  @override
  String get addressesTitle => 'Saved addresses';

  @override
  String get addressesAdd => 'Add address';

  @override
  String get addressesEdit => 'Edit address';

  @override
  String addressesFull(int max) {
    return 'You have $max saved addresses, the limit. Delete one to add another.';
  }

  @override
  String get addressesEmptyTitle => 'No saved addresses';

  @override
  String get addressesEmptyBody =>
      'Save places you often get items delivered to.';

  @override
  String get addressesPrivacyNote => 'Only you can see your saved addresses.';

  @override
  String get addressesDeleteTitle => 'Delete address?';

  @override
  String addressesDeleteBody(String label) {
    return '\"$label\" will be removed.';
  }

  @override
  String get addressLabel => 'Name';

  @override
  String get addressLabelHint => 'For example: Home, Work';

  @override
  String get addressArea => 'Area';

  @override
  String get addressDetails => 'Note (optional)';

  @override
  String get addressDetailsHint => 'For example: near the main gate';

  @override
  String areaName(String area) {
    String _temp0 = intl.Intl.selectLogic(area, {
      'doha': 'Doha',
      'al_rayyan': 'Al Rayyan',
      'al_wakrah': 'Al Wakrah',
      'al_khor': 'Al Khor',
      'al_shamal': 'Al Shamal',
      'umm_salal': 'Umm Salal',
      'al_daayen': 'Al Daayen',
      'al_shahaniya': 'Al Shahaniya',
      'other': 'Qatar',
    });
    return '$_temp0';
  }

  @override
  String get accountTitle => 'Account and security';

  @override
  String get accountPrivateNote =>
      'Your email and phone number are private. Other users never see them.';

  @override
  String get accountNotAdded => 'Not added';

  @override
  String get accountVerified => 'Verified';

  @override
  String get accountNotVerified => 'Not verified';

  @override
  String get accountVerify => 'Verify';

  @override
  String get emailAddTitle => 'Add email';

  @override
  String get passwordChangeTitle => 'Change password';

  @override
  String get passwordCurrent => 'Current password';

  @override
  String get passwordNew => 'New password';

  @override
  String get passwordChanged => 'Password changed.';

  @override
  String get verificationLevel1Help =>
      'Level 1 needs a verified email and a verified mobile number.';

  @override
  String get verificationStepEmail => 'Email verified';

  @override
  String get verificationStepPhone => 'Mobile number verified';

  @override
  String get verificationCheckAgain => 'Update my level';

  @override
  String get deleteAccountTitle => 'Delete account';

  @override
  String get deleteAccountBody =>
      'Deletes your profile, private details, saved addresses and photo. This cannot be undone.';

  @override
  String get deleteAccountButton => 'Delete my account';

  @override
  String get deleteAccountConfirmTitle => 'Delete your account?';

  @override
  String get deleteAccountConfirmBody =>
      'Your profile, private details, saved addresses and photo are deleted for good. Some records, such as old orders, reports and their proof, stay for a limited time. If your account is suspended, your phone number, email and sign-in stay blocked for 12 months. The Privacy Policy explains it.';

  @override
  String get deleteAccountUnderstand => 'I understand this cannot be undone.';

  @override
  String get deleteAccountWorking => 'Deleting your account…';

  @override
  String get deleteAccountDone => 'Your account was deleted.';

  @override
  String get deleteAccountSignInAgainTitle => 'Sign in again';

  @override
  String get deleteAccountSignInAgainBody =>
      'For your safety, sign in again, then delete your account.';

  @override
  String get yourDataTitle => 'Your data';

  @override
  String get yourDataIntro =>
      'What we keep, for how long, and what you can do.';

  @override
  String get yourDataKeepTitle => 'How long we keep it';

  @override
  String get yourDataChats => 'Chats and item details';

  @override
  String get yourDataChatsBody =>
      'Deleted 6 months after the order or request ends. The item name, the fee and the status stay longer.';

  @override
  String get yourDataOrders => 'Trips and orders';

  @override
  String get yourDataOrdersBody => 'Deleted 24 months after they end.';

  @override
  String get yourDataReports => 'Reports and problems';

  @override
  String get yourDataReportsBody =>
      'Deleted 12 months after our decision, with their proof.';

  @override
  String get yourDataHelp => 'Your questions to our team';

  @override
  String get yourDataHelpBody =>
      'Deleted 12 months after the question is closed.';

  @override
  String get yourDataAccount => 'Profile, reviews, addresses, favorites';

  @override
  String get yourDataAccountBody =>
      'Kept until you delete your account. Stars you gave stay without your name.';

  @override
  String get yourDataOpenNote =>
      'If a report or problem is open, we keep what it needs until it is decided. Reports and problems stay 12 months after the decision, even if you delete your account. The history of suspensions stays 12 months after you delete your account, and internal logs up to 24 months.';

  @override
  String get yourDataSafetyTitle => 'Safety checks';

  @override
  String get yourDataSafetyBody =>
      'To keep people safe, we count some things, for example reports, blocks, cancelled orders and refused texts. If something looks unusual, a person from our team looks at it. We delete these counts 30 days after the last use. The app never suspends anyone by itself.';

  @override
  String get yourDataChoicesTitle => 'What you can do';

  @override
  String get yourDataPrivateNote =>
      'Your email and phone number are private. Other people see your number only if you share it in an order chat.';

  @override
  String get chatRemovedTitle => 'Messages deleted';

  @override
  String get chatRemovedBody =>
      'We delete chats 6 months after an order or request ends.';

  @override
  String get askToBring => 'Ask Them to Bring It';

  @override
  String get availabilityAccepting => 'Accepting requests';

  @override
  String get availabilityClosed => 'Closed';

  @override
  String get availabilityFull => 'Full';

  @override
  String get clearAll => 'Clear all';

  @override
  String get clearFilters => 'Clear filters';

  @override
  String get close => 'Close';

  @override
  String get detailsCapacity => 'What they can carry';

  @override
  String get detailsDelivery => 'Delivery';

  @override
  String get detailsFee => 'Service fee';

  @override
  String get detailsFeeNote =>
      'Information only. You agree the fee and how to pay with the traveler. The app does not handle money.';

  @override
  String get detailsLocationPrivacy =>
      'Only the approximate area is shown. The traveler\'s exact location is never shared.';

  @override
  String get detailsNotes => 'Notes';

  @override
  String get detailsTimesRoundedNote =>
      'Times are rounded to the hour. Sign in to see the exact times.';

  @override
  String get detailsTraveler => 'Traveler';

  @override
  String get detailsTripClosed => 'This trip is closed';

  @override
  String get detailsTripFull => 'This trip is full';

  @override
  String get detailsWhen => 'When';

  @override
  String get detailsWhere => 'Where';

  @override
  String get detailsYourTrip => 'This is your trip';

  @override
  String get favoritesDestinations => 'Places';

  @override
  String get favoritesLimit =>
      'You can save up to 100 favorites. Remove one first.';

  @override
  String get favoritesNoDestinations => 'No saved places yet.';

  @override
  String get favoritesNoDestinationsHint =>
      'Save a place from a trip page to find its trips quickly.';

  @override
  String get favoritesNoTravelers => 'You are not following anyone yet.';

  @override
  String get favoritesNoTravelersHint =>
      'Follow travelers you trust from their trip or profile.';

  @override
  String get favoritesSeeTrips => 'See trips to this place';

  @override
  String get favoritesTitle => 'Favorites';

  @override
  String get favoritesTravelers => 'Travelers';

  @override
  String get filterAcceptingOnly => 'Only trips accepting requests';

  @override
  String get filterAfternoon => 'Afternoon';

  @override
  String get filterAny => 'Any';

  @override
  String get filterAnyArea => 'Any area';

  @override
  String get filterApply => 'Show results';

  @override
  String get filterCategory => 'Category';

  @override
  String get filterDay => 'Day';

  @override
  String get filterEvening => 'Evening';

  @override
  String get filterFee => 'Service fee (QAR)';

  @override
  String get filterFeeHint =>
      'The lowest fee each traveler expects. Information only.';

  @override
  String get filterFeeMax => 'Up to';

  @override
  String get filterFeeMin => 'From';

  @override
  String get filterFeeOrder => 'Must be more than \"From\".';

  @override
  String get filterMorning => 'Morning';

  @override
  String get filterNight => 'Night';

  @override
  String get filterRating => 'Traveler rating';

  @override
  String get filterRemove => 'Remove filter';

  @override
  String get filterReset => 'Reset';

  @override
  String get filterStartArea => 'Starting area';

  @override
  String get filterTimeOfDay => 'Time of day';

  @override
  String get filterTitle => 'Filters';

  @override
  String get filterToday => 'Today';

  @override
  String get filterTomorrow => 'Tomorrow';

  @override
  String get filterVerifiedOnly => 'Verified travelers only';

  @override
  String get followTraveler => 'Follow';

  @override
  String get homeAreaHint =>
      'Used for \"near you\" and distances. We do not use your GPS location.';

  @override
  String get homeAreaTitle => 'Your area';

  @override
  String get loadMore => 'Load more';

  @override
  String get loadMoreFailed => 'Could not load more trips.';

  @override
  String get mapNoPlaces => 'No trips to show on the map.';

  @override
  String get mapSimpleNote =>
      'Simple map. Pins show public places with trips, not people.';

  @override
  String get mapTapPin => 'Tap a pin to see its trips.';

  @override
  String get moreOptions => 'More options';

  @override
  String get ok => 'OK';

  @override
  String get reportAlready => 'You already reported this trip. Thank you.';

  @override
  String get reportAlreadyThis => 'You already reported this. Thank you.';

  @override
  String get reportChooseReason => 'Choose a reason.';

  @override
  String get reportNoteLabel => 'More details (optional)';

  @override
  String get reportReasonContact => 'Shares phone or contact details';

  @override
  String get reportReasonOffensive => 'Offensive or abusive';

  @override
  String get reportReasonOther => 'Something else';

  @override
  String get reportReasonProhibited => 'Prohibited or illegal items';

  @override
  String get reportReasonScam => 'Looks like a scam';

  @override
  String get reportSend => 'Send report';

  @override
  String get reportSent => 'Report sent. Our team will review it.';

  @override
  String get reportTrip => 'Report trip';

  @override
  String get reportTripBody =>
      'Tell us what is wrong. The traveler will not see who reported.';

  @override
  String get reportTripTitle => 'Report this trip';

  @override
  String get saveDestination => 'Save place';

  @override
  String get searchClearRecent => 'Clear';

  @override
  String get searchClearText => 'Clear text';

  @override
  String get searchNoPlaces => 'No matching places';

  @override
  String get searchNoPlacesHint =>
      'Try another spelling, or search the place in English or Arabic.';

  @override
  String get searchNoResults => 'No trips match';

  @override
  String get searchNoResultsHint => 'Try fewer filters or another place.';

  @override
  String get searchNoneYet => 'Nothing in the first trips';

  @override
  String get searchNoneYetHint =>
      'There are more trips. Tap Load more, or try fewer filters.';

  @override
  String get searchNoneYetSortHint =>
      'We looked at the first trips only. Try fewer filters, or sort by Ending soonest.';

  @override
  String get searchPlaces => 'Places';

  @override
  String get searchRecent => 'Recent searches';

  @override
  String get searchRecentPrivacy => 'Kept on this phone only.';

  @override
  String get searchRemoveRecent => 'Remove';

  @override
  String get searchTitle => 'Search';

  @override
  String get sectionForYou => 'For You';

  @override
  String get sectionForYouHint =>
      'Based on your saved places, followed travelers and searches.';

  @override
  String get sortEndingSoonest => 'Ending soonest';

  @override
  String get sortEndingSoonestNote => 'Sorted by expected return time.';

  @override
  String get sortHighestRating => 'Highest rating';

  @override
  String get sortLowestFee => 'Lowest fee';

  @override
  String get sortNearest => 'Nearest';

  @override
  String get sortNewest => 'Newest';

  @override
  String get sortTitle => 'Sort';

  @override
  String get travelerNoTrips => 'No upcoming trips.';

  @override
  String get travelerNotFound => 'This profile is not available.';

  @override
  String get travelerProfileTitle => 'Profile';

  @override
  String get travelerUpcomingTrips => 'Upcoming trips';

  @override
  String get tripDetailsTitle => 'Trip details';

  @override
  String get tripNotFound => 'This trip is not available.';

  @override
  String get tripNotFoundHint => 'It may have ended or been removed.';

  @override
  String get unfollowTraveler => 'Following';

  @override
  String get unsaveDestination => 'Saved';

  @override
  String get viewList => 'List';

  @override
  String get viewMap => 'Map';

  @override
  String filterFeeChip(String min, String max) {
    return 'Fee $min to $max';
  }

  @override
  String filterFeeInvalid(int max) {
    return 'Enter 0 to $max.';
  }

  @override
  String filterRatingAtLeast(int rating) {
    return '$rating+ stars';
  }

  @override
  String filterTitleCount(int count) {
    return 'Filters ($count)';
  }

  @override
  String homeAreaChangeLabel(String area) {
    return 'Your area: $area. Change';
  }

  @override
  String mapPinLabel(String place, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trips',
      one: '1 trip',
    );
    return '$place, $_temp0';
  }

  @override
  String mapTripsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trips',
      one: '1 trip',
    );
    return '$_temp0';
  }

  @override
  String ratingWithCount(String rating, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'from $count people',
      one: 'from 1 person',
    );
    return 'Rating $rating ($_temp0)';
  }

  @override
  String searchNoPlaceTrips(String query) {
    return 'No place matches \"$query\"';
  }

  @override
  String sortBy(String sort) {
    return 'Sort: $sort';
  }

  @override
  String sortWindowNote(int count) {
    return 'Sorted from the first $count trips. Use filters to narrow the list.';
  }

  @override
  String timeAbout(String time) {
    return 'about $time';
  }

  @override
  String tripFromArea(String area) {
    return 'From $area';
  }

  @override
  String searchPlacesCappedNote(int count) {
    return 'Showing trips for the first $count matching places. Type more to narrow it down.';
  }

  @override
  String joinDot(String first, String second) {
    return '$first · $second';
  }

  @override
  String get unfollowAction => 'Unfollow';

  @override
  String get unsaveAction => 'Remove from saved';

  @override
  String get placesLoadFailed => 'Could not load places.';

  @override
  String get refreshFailed => 'Could not refresh. Showing the last list.';

  @override
  String get placeNotAvailable => 'This place is not available.';

  @override
  String errorDepartureTooFar(int days) {
    return 'Choose a time within the next $days days.';
  }

  @override
  String errorTripTooLong(int days) {
    return 'The return must be within $days days of leaving.';
  }

  @override
  String get wizardEditTitle => 'Edit trip';

  @override
  String get wizardSaveChanges => 'Save changes';

  @override
  String get tripUpdated => 'Trip updated.';

  @override
  String get draftResumeTitle => 'Continue your trip?';

  @override
  String get draftResumeBody =>
      'You have an unfinished trip saved on this phone.';

  @override
  String get draftResumeContinue => 'Continue';

  @override
  String get draftResumeStartOver => 'Start again';

  @override
  String get phoneNeededTitle => 'Add your phone number first';

  @override
  String get phoneNeededBody =>
      'To post a trip, your account needs a phone number. Nobody sees it unless you choose to share it in an order chat.';

  @override
  String get phoneNeededAction => 'Add phone number';

  @override
  String get myTripsTitle => 'My trips';

  @override
  String get myTripsOpen => 'Open trips';

  @override
  String get myTripsPast => 'Past trips';

  @override
  String get myTripsEmpty => 'You have not posted a trip yet.';

  @override
  String myTripsOpenCount(int count, int max) {
    return 'Open trips: $count of $max';
  }

  @override
  String get myTripsLoadFailed => 'Could not load your trips.';

  @override
  String get tripStatusDraft => 'Draft';

  @override
  String get tripStatusPublished => 'Published';

  @override
  String get tripStatusActive => 'On the way';

  @override
  String get tripStatusCompleted => 'Done';

  @override
  String get tripStatusCancelled => 'Cancelled';

  @override
  String get tripStatusExpired => 'Ended';

  @override
  String get tripEdit => 'Edit trip';

  @override
  String get tripCancel => 'Cancel trip';

  @override
  String get tripCancelConfirmTitle => 'Cancel this trip?';

  @override
  String get tripCancelConfirmBody =>
      'It will be removed from search. You cannot undo this.';

  @override
  String get tripCancelKeep => 'Keep trip';

  @override
  String get tripCancelled => 'Trip cancelled.';

  @override
  String get notNow => 'Not now';

  @override
  String get tripMarkDone => 'Mark as done';

  @override
  String get tripMarkDoneConfirmTitle => 'Mark this trip as done?';

  @override
  String get tripMarkDoneConfirmBody => 'It will be removed from search.';

  @override
  String get tripMarkedDone => 'Trip marked as done.';

  @override
  String get tripActionPhoneRequired =>
      'Add a phone number to your account first.';

  @override
  String tripActionOpenLimit(int max) {
    return 'You already have $max open trips. Cancel or finish one first.';
  }

  @override
  String get tripActionRateLimited =>
      'Too many tries. Please wait a while and try again.';

  @override
  String get tripActionNotEditable => 'This trip can no longer be changed.';

  @override
  String get tripActionHasCommitments =>
      'This trip has accepted requests, so it cannot be changed.';

  @override
  String get tripActionHasPurchasedOrders =>
      'You already bought an item for this trip. Finish your orders first.';

  @override
  String get tripActionNotAllowedNow =>
      'This cannot be done for this trip right now.';

  @override
  String get tripActionContactInfo =>
      'Notes cannot include phone numbers, emails, links or social media names.';

  @override
  String get tripActionPlaceNotFound =>
      'This place is no longer in the list. Choose another place.';

  @override
  String get tripActionInvalid =>
      'Some details are not valid. Please check them.';

  @override
  String get tripActionInternational =>
      'Trips outside Qatar are not available yet.';

  @override
  String get tripActionNotFound => 'Trip not found.';

  @override
  String get tripActionSuspended => 'Your account is suspended.';

  @override
  String get tripActionSignIn => 'Please sign in again.';

  @override
  String get tripActionNetwork =>
      'No connection. Check your internet and try again.';

  @override
  String get tripActionUnknown => 'Something went wrong. Please try again.';

  @override
  String get accountGoneSignedOut =>
      'You were signed out because your account is no longer available.';

  @override
  String mapGroupTrips(int count) {
    return 'Trips here: $count';
  }

  @override
  String get mapGroupHint => 'Zoom in or choose a trip.';

  @override
  String get draftSaveForLater => 'Save for later';

  @override
  String get reviewChange => 'Change';

  @override
  String get editDiscardTitle => 'Leave without saving?';

  @override
  String get editDiscardBody => 'Your changes will be lost.';

  @override
  String get editNotPossible => 'This trip can no longer be edited.';

  @override
  String get backToTrip => 'Back to the trip';

  @override
  String get requestsTitle => 'My requests';

  @override
  String get requestsSent => 'I asked';

  @override
  String get requestsReceived => 'For my trips';

  @override
  String get requestsSentEmpty => 'You have not asked anyone yet.';

  @override
  String get requestsSentEmptyHint =>
      'Find a trip and ask the traveler to bring your item.';

  @override
  String get requestsReceivedEmpty => 'No requests for your trips yet.';

  @override
  String get requestsReceivedEmptyHint =>
      'When someone asks you to bring something, it shows here.';

  @override
  String get requestsFindTrip => 'Find a trip';

  @override
  String get requestsLoadMoreFailed => 'Could not load more requests.';

  @override
  String requestStatus(String status) {
    String _temp0 = intl.Intl.selectLogic(status, {
      'submitted': 'Sent',
      'reviewing': 'Seen by the traveler',
      'negotiating': 'Discussing the fee',
      'quoteAccepted': 'Fee agreed',
      'rejected': 'Declined',
      'cancelled': 'Cancelled',
      'expired': 'Expired',
      'other': 'Request',
    });
    return '$_temp0';
  }

  @override
  String requestCloseReason(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'declined': 'The traveler declined this request.',
      'tripFull': 'The trip became full.',
      'byCustomer': 'The customer cancelled this request.',
      'byTraveler': 'The traveler cancelled this request.',
      'tripCancelled': 'The trip was cancelled.',
      'tripClosed': 'The trip ended.',
      'offerExpired': 'The last offer expired with no answer.',
      'suspended': 'An account was suspended.',
      'accountDeleted': 'An account was deleted.',
      'closed': 'This request was closed.',
      'orderExpired': 'The time ran out.',
      'adminDecision': 'Our team decided to cancel it.',
      'other': 'This request is closed.',
    });
    return '$_temp0';
  }

  @override
  String declineReasonLabel(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'notAvailable': 'I can\'t do it any more',
      'itemNotFound': 'The item is not sold there',
      'tooFar': 'The hand-over is too far for me',
      'feeTooLow': 'The fee is too low',
      'other': 'Another reason',
    });
    return '$_temp0';
  }

  @override
  String offerStatusLabel(String status) {
    String _temp0 = intl.Intl.selectLogic(status, {
      'open': 'Waiting for an answer',
      'countered': 'Answered with another offer',
      'accepted': 'Accepted',
      'expired': 'Expired',
      'closed': 'Closed',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get requestFormTitle => 'Ask them to bring it';

  @override
  String get requestItemName => 'Item name';

  @override
  String get requestItemNameHint => 'For example: Starbucks coffee';

  @override
  String get requestDescription => 'Description (optional)';

  @override
  String get requestQuantity => 'Quantity';

  @override
  String get requestPrice => 'Estimated item price (QAR)';

  @override
  String get requestBudget => 'Maximum budget (QAR)';

  @override
  String get requestBudgetHint =>
      'The most the traveler may spend on the item.';

  @override
  String get requestFee => 'Your suggested fee (QAR)';

  @override
  String requestFeeHint(String fee) {
    return 'The traveler asks from $fee. You can agree on another fee.';
  }

  @override
  String get requestBrand => 'Preferred brand (optional)';

  @override
  String get requestAltAllowed => 'A similar item is OK';

  @override
  String get requestAltAllowedHint => 'If the exact item is not there.';

  @override
  String get requestAltNo => 'Only this exact item';

  @override
  String get requestLink => 'Product link (optional)';

  @override
  String get requestLinkHint => 'A shop link that starts with https://';

  @override
  String get requestDelivery => 'How to hand it over';

  @override
  String get requestInstructions => 'Special instructions (optional)';

  @override
  String get requestPhoto => 'Item photo (optional)';

  @override
  String get requestPhotoAdd => 'Add a photo';

  @override
  String get requestPhotoRemove => 'Remove the photo';

  @override
  String get requestPhotoPrivacy =>
      'Only you and this traveler can see it. Location data is removed.';

  @override
  String get requestAllowedConfirm =>
      'This item is allowed: it is not on the prohibited list.';

  @override
  String get requestSeeGuidelines => 'Read the Community Guidelines';

  @override
  String get requestSafetyTitle => 'Before the traveler buys';

  @override
  String get requestSafetyNote =>
      'Agree how and when you pay before the traveler buys. Bilmarra does not handle payments. Keep receipts and meet in public places.';

  @override
  String requestTotalInfo(String total, String price, String fee) {
    return 'About $total in total: item $price + fee $fee. Information only.';
  }

  @override
  String get requestSend => 'Send request';

  @override
  String get requestSentMessage => 'Request sent.';

  @override
  String get requestFormClosed => 'You can\'t ask on this trip now.';

  @override
  String get requestPhoneNeededBody =>
      'To send a request, your account needs a phone number. Nobody sees it unless you choose to share it in an order chat.';

  @override
  String get requestFixErrors => 'Please check the marked fields.';

  @override
  String get requestRepeatPrefilled =>
      'Filled in from your earlier request. Check the details.';

  @override
  String get requestErrorRequired => 'Required';

  @override
  String get requestErrorTooShort => 'Too short';

  @override
  String requestErrorTooLong(int max) {
    return 'Too long (at most $max characters)';
  }

  @override
  String requestErrorRange(int min, int max) {
    return 'Enter a whole number from $min to $max';
  }

  @override
  String get requestErrorBudget =>
      'The budget must be at least the item price.';

  @override
  String get requestErrorContact =>
      'No phone numbers, emails, links or social media names.';

  @override
  String get requestErrorLink => 'Use a shop link that starts with https://';

  @override
  String get requestErrorAllowed => 'Please confirm the item is allowed.';

  @override
  String get requestErrorDelivery => 'Choose how to hand it over.';

  @override
  String get requestDetailsTitle => 'Request';

  @override
  String get requestNotAvailable => 'This request is not available.';

  @override
  String get requestNotAvailableHint =>
      'It may belong to someone else, or it was removed.';

  @override
  String get requestSectionItem => 'Item';

  @override
  String get requestSectionTrip => 'Trip';

  @override
  String get requestSectionPeople => 'People';

  @override
  String get requestSectionOffers => 'Fee offers';

  @override
  String requestQuantityLine(int count) {
    return 'Quantity: $count';
  }

  @override
  String requestBrandLine(String brand) {
    return 'Brand: $brand';
  }

  @override
  String requestLinkLine(String host) {
    return 'Link: $host';
  }

  @override
  String get requestLinkCopy => 'Copy link';

  @override
  String get requestLinkCopied => 'Link copied. Check it before you open it.';

  @override
  String requestPriceLine(String amount) {
    return 'Estimated item price: $amount';
  }

  @override
  String requestBudgetLine(String amount) {
    return 'Maximum budget: $amount';
  }

  @override
  String requestInstructionsLine(String text) {
    return 'Instructions: $text';
  }

  @override
  String get requestDeletedUser => 'Deleted user';

  @override
  String get requestTextRemoved => 'Details removed';

  @override
  String requestCustomerLine(String name) {
    return 'Asked by: $name';
  }

  @override
  String requestTravelerLine(String name) {
    return 'Traveler: $name';
  }

  @override
  String requestCurrentOffer(String amount) {
    return 'Offer on the table: $amount';
  }

  @override
  String requestOfferExpires(String time) {
    return 'Answer by $time';
  }

  @override
  String requestAgreedTitle(String amount) {
    return 'Fee agreed: $amount';
  }

  @override
  String get requestFeeInfoNote =>
      'Fees are information only. Bilmarra does not handle payments.';

  @override
  String get requestWaitingOther =>
      'Waiting for the other person to answer your offer.';

  @override
  String requestOfferYou(String amount) {
    return 'You offered $amount';
  }

  @override
  String requestOfferCustomer(String amount) {
    return 'The customer offered $amount';
  }

  @override
  String requestOfferTraveler(String amount) {
    return 'The traveler offered $amount';
  }

  @override
  String requestOfferNote(String note) {
    return 'Note: $note';
  }

  @override
  String requestAccept(String amount) {
    return 'Accept $amount';
  }

  @override
  String get requestCounter => 'Offer another fee';

  @override
  String get requestDecline => 'Decline';

  @override
  String get requestCancelAction => 'Cancel request';

  @override
  String requestAcceptTitle(String amount) {
    return 'Agree on $amount?';
  }

  @override
  String requestAcceptBody(String total) {
    return 'The fee is recorded for you both. With the item it is about $total in total. Agree how and when to pay before buying. Bilmarra does not handle payments.';
  }

  @override
  String get requestAcceptYes => 'Agree';

  @override
  String get requestAcceptedMessage => 'Fee agreed.';

  @override
  String get requestCounterFee => 'Fee (QAR)';

  @override
  String get requestCounterNote => 'Short note (optional)';

  @override
  String get requestCounterSend => 'Send offer';

  @override
  String get requestCounterSentMessage => 'Offer sent.';

  @override
  String requestOffersLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count offers left',
      one: '1 offer left',
    );
    return '$_temp0';
  }

  @override
  String get requestDeclineTitle => 'Decline this request?';

  @override
  String get requestDeclineReason => 'Reason (optional)';

  @override
  String get requestDeclinedMessage => 'Request declined.';

  @override
  String get requestCancelTitle => 'Cancel this request?';

  @override
  String get requestCancelBody => 'The traveler will see that you cancelled.';

  @override
  String get requestCancelledMessage => 'Request cancelled.';

  @override
  String get requestKeep => 'Keep it';

  @override
  String get requestAgain => 'Request again';

  @override
  String get requestAgainHint =>
      'Choose an open trip to the same place. Your details are filled in.';

  @override
  String get requestViewTrip => 'View the trip';

  @override
  String requestTripRequests(int count) {
    return 'Requests ($count)';
  }

  @override
  String get requestTripRequestsTitle => 'Requests for this trip';

  @override
  String get requestTripRequestsEmpty => 'No requests for this trip yet.';

  @override
  String requestCardFee(String amount) {
    return 'Fee $amount';
  }

  @override
  String requestFailure(String code) {
    String _temp0 = intl.Intl.selectLogic(code, {
      'phoneRequired': 'Add a phone number first.',
      'ownTrip': 'This is your own trip.',
      'tripClosed': 'This trip no longer takes requests.',
      'tripFull': 'This trip is full.',
      'declinedBefore': 'The traveler declined your request on this trip.',
      'openRequestOnTrip': 'You already have an open request on this trip.',
      'openRequestsLimit':
          'You have 10 open requests. Wait for answers or cancel one.',
      'tripWaitingLimit':
          'This trip has too many waiting requests. Try again later.',
      'offersLimit':
          'No more offers on this request. Accept, decline or cancel it.',
      'offerExpired': 'This offer expired.',
      'offerChanged': 'The offer changed. Please check it again.',
      'ownOffer': 'You made this offer. Wait for the answer.',
      'notOpen': 'This request is no longer open.',
      'otherUnavailable': 'The other person is not available.',
      'contactInfo': 'No phone numbers, emails, links or social media names.',
      'itemNotAllowed': 'This is not allowed on Bilmarra. Change the text, or see the list of items that are not allowed.',
      'badLink':
          'This link is not allowed. Use a shop link that starts with https://',
      'photoInvalid': 'The photo could not be used. Choose another one.',
      'invalidInput': 'Some details are not valid. Please check them.',
      'rateLimited': 'Too many tries. Please wait a while and try again.',
      'notFound': 'This request is not available.',
      'suspended': 'Your account is suspended.',
      'blocked': 'You can\'t use this account on Bilmarra right now. If you think this is a mistake, write to us.',
      'signInRequired': 'Please sign in again.',
      'network': 'No connection. Check your internet and try again.',
      'other': 'Something went wrong. Please try again.',
    });
    return '$_temp0';
  }

  @override
  String get sampleDataTag => 'Sample data';

  @override
  String get requestYourTurn => 'Your turn: answer this offer.';

  @override
  String get requestOfferExpiredWaiting =>
      'This offer expired with no answer. The request will close soon.';

  @override
  String get requestNotNow => 'Not now';

  @override
  String get requestTripRequestsAll => 'Requests';

  @override
  String get requestTripRequestsMany => 'Requests (20+)';

  @override
  String get requestOffersEmpty => 'No offers yet.';

  @override
  String get requestMoreDetails => 'More details (optional)';

  @override
  String get requestMoreDetailsHint =>
      'Description, brand, link, instructions and photo.';

  @override
  String get chatTitle => 'Chat';

  @override
  String get chatNotAvailable => 'This chat is not available';

  @override
  String get chatMenu => 'Chat options';

  @override
  String get chatOpen => 'Chat';

  @override
  String chatOpenUnread(int count) {
    return 'Chat ($count new)';
  }

  @override
  String chatUnreadTab(String tab, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unread messages',
      one: '1 unread message',
    );
    return '$tab, $_temp0';
  }

  @override
  String chatUnreadCount(int count) {
    return '$count new';
  }

  @override
  String get chatNotSent => 'Not sent';

  @override
  String chatCaptionTooLong(int max) {
    return 'A caption can have up to $max characters.';
  }

  @override
  String get chatLiveError =>
      'Messages stopped updating. Check your connection.';

  @override
  String get chatSafety =>
      'Agree how and when you pay before anything is bought. Bilmarra does not handle payments. Never share card or bank details.';

  @override
  String get chatShareTip =>
      'To talk by phone, use Share my number in the menu.';

  @override
  String get chatEmptyTitle => 'No messages yet';

  @override
  String get chatEmptyBody => 'Say hello and agree the details.';

  @override
  String get chatReadOnly =>
      'This request is closed. The chat is now read-only.';

  @override
  String get chatInputHint => 'Write a message';

  @override
  String get chatSend => 'Send';

  @override
  String get chatAddPhoto => 'Add a photo';

  @override
  String get chatSendPhoto => 'Photo';

  @override
  String get chatSendReceipt => 'Receipt photo';

  @override
  String get chatReceiptHint =>
      'Hide card numbers and personal details before you send a receipt.';

  @override
  String get chatReceiptTag => 'Receipt';

  @override
  String get chatPhotoLabel => 'Photo in the chat';

  @override
  String get chatToday => 'Today';

  @override
  String get chatYesterday => 'Yesterday';

  @override
  String get chatLoadOlder => 'Load older messages';

  @override
  String get chatLoadOlderFailed => 'Could not load. Try again';

  @override
  String get chatMessageDeleted => 'This message was deleted.';

  @override
  String get chatMessageUnsupported => 'Update the app to see this message.';

  @override
  String get chatSending => 'Sending…';

  @override
  String get chatSeen => 'Seen';

  @override
  String get chatRetry => 'Retry';

  @override
  String get chatDiscard => 'Discard';

  @override
  String chatMessageSemantics(String name, String time) {
    return 'Message from $name, $time';
  }

  @override
  String get chatShareNumber => 'Share my number';

  @override
  String get chatStopSharing => 'Stop sharing my number';

  @override
  String get chatShareTitle => 'Share your number?';

  @override
  String chatShareBody(String phone, String name) {
    return 'Your number $phone will show in this chat. Only $name will see it. You can stop sharing at any time, but what they already saw cannot be taken back.';
  }

  @override
  String get chatShareConfirm => 'Share';

  @override
  String get chatShared => 'Your number is shared in this chat.';

  @override
  String get chatStopped => 'Your number is no longer shared.';

  @override
  String get chatYouSharedNumber => 'You shared your number';

  @override
  String get chatTheySharedNumber => 'Shared their number';

  @override
  String get chatNumberNotShared => 'No longer shared.';

  @override
  String get chatCall => 'Call';

  @override
  String get chatCallFailed => 'Could not open the phone app.';

  @override
  String get chatCopy => 'Copy';

  @override
  String get chatNumberCopied => 'Number copied.';

  @override
  String get chatReport => 'Report this chat';

  @override
  String get chatReportTitle => 'Report this chat';

  @override
  String get chatReportBody =>
      'Our team will see the latest messages of this chat. The other person is not told who reported.';

  @override
  String get chatBlock => 'Block';

  @override
  String chatBlockTitle(String name) {
    return 'Block $name?';
  }

  @override
  String get chatBlockBody =>
      'You will not be able to message each other, and you cannot send each other new requests. Your open requests with this person will close. Orders that are not bought yet are cancelled. Orders with a bought item go on hold. They are not told that you blocked them.';

  @override
  String get chatBlockConfirm => 'Block';

  @override
  String get chatBlocked => 'Blocked. This chat is closed.';

  @override
  String chatFailure(String code) {
    String _temp0 = intl.Intl.selectLogic(code, {
      'chatClosed': 'This chat is closed.',
      'contactInfo': 'No phone numbers, emails or links in chat. To share your number, use Share my number.',
      'photoInvalid': 'The photo could not be used. Choose another one.',
      'notAgreed': 'You can share your number while an order is open.',
      'phoneRequired': 'Add a phone number to your account first.',
      'codeInText': 'Do not write your delivery code in the chat. Show it only when you have the item.',
      'receiptNotAllowed':
          'Receipt photos can be sent by the traveler while the order is open.',
      'photoBusy': 'Please wait until the other photo is sent.',
      'alreadyReported': 'You already reported this chat.',
      'invalidInput': 'This message cannot be sent. Please check it.',
      'rateLimited': 'Too many messages. Please wait a moment.',
      'notFound': 'This chat is not available.',
      'suspended': 'Your account is suspended.',
      'signInRequired': 'Please sign in again.',
      'network': 'No connection. Check your internet and try again.',
      'other': 'Something went wrong. Please try again.',
    });
    return '$_temp0';
  }

  @override
  String get blockedTitle => 'Blocked people';

  @override
  String get blockedEmptyTitle => 'No one is blocked';

  @override
  String get blockedEmptyBody => 'People you block from a chat show here.';

  @override
  String get blockedHint =>
      'Unblocking does not reopen closed chats or requests.';

  @override
  String get blockedUnblock => 'Unblock';

  @override
  String blockedUnblockTitle(String name) {
    return 'Unblock $name?';
  }

  @override
  String get blockedUnblockBody =>
      'You can send each other new requests again. Closed chats stay closed.';

  @override
  String get blockedUnblocked => 'Unblocked.';

  @override
  String orderStatusLabel(String status) {
    String _temp0 = intl.Intl.selectLogic(status, {
      'quoteAccepted': 'Fee agreed',
      'travelerAccepted': 'Traveler confirmed',
      'shopping': 'Shopping',
      'itemPurchased': 'Item bought',
      'readyForHandover': 'Ready to hand over',
      'delivered': 'Delivered',
      'customerConfirmed': 'Received',
      'completed': 'Completed',
      'disputed': 'On hold',
      'cancelled': 'Cancelled',
      'expired': 'Expired',
      'other': 'Order',
    });
    return '$_temp0';
  }

  @override
  String orderNext(String key) {
    String _temp0 = intl.Intl.selectLogic(key, {
      'customerQuoteAccepted': 'Waiting for the traveler to confirm.',
      'travelerQuoteAccepted': 'Confirm that you will bring this item.',
      'customerTravelerAccepted': 'The traveler will bring your item. Agree how and when you pay before it is bought.',
      'travelerTravelerAccepted': 'Agree how and when you pay before you buy. You can start from 1 hour before the trip.',
      'customerShopping': 'The traveler is shopping now.',
      'travelerShopping': 'Tap “I bought it” when you have the item.',
      'customerItemPurchased': 'Your item is bought. Agree on a meeting point.',
      'travelerItemPurchased':
          'Agree on a meeting point. Tap “I\'m here” when you arrive.',
      'customerReadyForHandover': 'The traveler is at the meeting point. Check the item, then show your code.',
      'travelerReadyForHandover':
          'Give the item, ask for the code, then type it.',
      'customerDelivered':
          'The item was handed over with your code. Tap “I got it” to confirm.',
      'travelerDelivered':
          'The item is handed over. Waiting for the customer to confirm.',
      'customerCustomerConfirmed':
          'You have the item. The order completes by itself.',
      'travelerCustomerConfirmed':
          'The customer has the item. The order completes by itself.',
      'customerDisputed': 'This order is on hold. Tap “See the problem”.',
      'travelerDisputed': 'This order is on hold. Tap “See the problem”.',
      'customerCompleted': 'This order is complete. Thank you!',
      'travelerCompleted': 'This order is complete. Thank you!',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String orderDeadline(String key, String time) {
    String _temp0 = intl.Intl.selectLogic(key, {
      'travelerQuoteAccepted': 'Confirm before $time',
      'customerQuoteAccepted': 'The traveler confirms before $time',
      'beforePurchase':
          'The item must be bought before $time, or the order expires',
      'afterPurchase':
          'The handover must be done before $time, or the order goes on hold',
      'handedOver': 'You can report a problem until $time',
      'other': 'Until $time',
    });
    return '$_temp0';
  }

  @override
  String orderLate(String key) {
    String _temp0 = intl.Intl.selectLogic(key, {
      'afterPurchase': 'Time is over. This order goes on hold soon.',
      'handedOver':
          'The time to report a problem is over. The order completes soon.',
      'other': 'Time is over. This order expires soon.',
    });
    return '$_temp0';
  }

  @override
  String get orderYourTurn => 'Your turn';

  @override
  String get orderNotAvailable => 'This order is not available.';

  @override
  String get orderTitle => 'Order';

  @override
  String orderStepState(String state) {
    String _temp0 = intl.Intl.selectLogic(state, {
      'done': 'Done',
      'current': 'Now',
      'upcoming': 'Later',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get orderMeetingPickTime => 'Choose a time';

  @override
  String get orderBack => 'Back to the order';

  @override
  String get orderProgressTitle => 'Progress';

  @override
  String get orderAcceptAction => 'I\'ll bring it';

  @override
  String get orderShopAction => 'I\'m shopping';

  @override
  String get orderBuyAction => 'I bought it';

  @override
  String get orderBuyTitle => 'Did you buy the item?';

  @override
  String get orderBuyBody =>
      'After this, nobody can cancel the order. If something goes wrong, use “Report a problem”.';

  @override
  String get orderArriveAction => 'I\'m here';

  @override
  String get orderShowCodeAction => 'Show my code';

  @override
  String get orderTypeCodeAction => 'Type the code';

  @override
  String get orderReceiptAction => 'Send the receipt photo';

  @override
  String get orderGotItAction => 'I got it';

  @override
  String get orderGotItTitle => 'Do you have the item?';

  @override
  String get orderGotItBody =>
      'Tap “I got it” only after you have the item and checked it. You can\'t undo this.';

  @override
  String get orderMore => 'More options';

  @override
  String get orderCancelAction => 'Cancel the order';

  @override
  String get orderCancelTitle => 'Cancel this order?';

  @override
  String get orderCancelBody =>
      'The other person sees that you cancelled. The place on the trip opens again.';

  @override
  String get orderCancelReasonTitle => 'Why?';

  @override
  String get orderCancelled => 'Order cancelled.';

  @override
  String get orderProblemReport => 'Report a problem';

  @override
  String get orderProblemSee => 'See the problem';

  @override
  String get orderProblemTitle => 'Problem with the order';

  @override
  String get orderProblemWhat => 'What is the problem?';

  @override
  String get orderProblemBody =>
      'The order goes on hold. The other person sees the reason, not your note. Bilmarra does not handle payments and cannot check them.';

  @override
  String get orderProblemNote => 'Note for our team (optional)';

  @override
  String get orderProblemReasonNeeded => 'Choose a reason.';

  @override
  String get orderProblemSent => 'Problem reported. The order is on hold.';

  @override
  String get orderProblemByYou => 'You reported a problem.';

  @override
  String get orderProblemByCustomer => 'The customer reported a problem.';

  @override
  String get orderProblemByTraveler => 'The traveler reported a problem.';

  @override
  String get orderProblemBySystem => 'The order was put on hold.';

  @override
  String get orderProblemWait => 'Our team decides if you two cannot solve it.';

  @override
  String get orderProblemWithdraw => 'The problem is solved';

  @override
  String get orderProblemWithdrawTitle => 'Take the problem back?';

  @override
  String get orderProblemWithdrawBody =>
      'The order continues from where it was.';

  @override
  String get orderProblemWithdrawn => 'The order continues.';

  @override
  String get orderProblemAddSide => 'Add your side';

  @override
  String get orderProblemAddSideBody =>
      'You can send this once. After that, the problem can\'t be taken back and our team decides. Only our team reads your note.';

  @override
  String get orderProblemSideAdded => 'You added your side.';

  @override
  String get orderProblemOtherAdded => 'The other person added their side.';

  @override
  String get orderSend => 'Send';

  @override
  String get orderCodeTitle => 'Delivery code';

  @override
  String get orderCodeWarning =>
      'Check the item first. Give this code only after you have the item.';

  @override
  String get orderCodeExpired => 'This code has run out.';

  @override
  String get orderCodeNew => 'New code';

  @override
  String get orderCodeNewHint => 'A new code stops the old one.';

  @override
  String get orderCodeCannot =>
      'Can\'t use the code? If you have the item, tap “I got it”.';

  @override
  String get orderCodeTypeHint =>
      'Give the item to the customer, then ask for the 6-digit code.';

  @override
  String get orderCodeField => '6-digit code';

  @override
  String get orderCodeCheck => 'Check the code';

  @override
  String get orderCodeShort => 'Type all 6 digits.';

  @override
  String get orderCodeNoneLeft =>
      'Wrong code. Ask the customer to tap “New code”.';

  @override
  String get orderCodeNotLive =>
      'This code does not work now. Ask the customer to tap “New code”.';

  @override
  String get orderCodeStopped =>
      'The code can no longer be used. Ask the customer to tap “I got it”. If they don\'t, report a problem.';

  @override
  String get orderDelivered => 'Delivered.';

  @override
  String get orderMeetingTitle => 'Meeting point';

  @override
  String get orderMeetingNone => 'No meeting point yet.';

  @override
  String get orderMeetingSuggest => 'Suggest a meeting point';

  @override
  String get orderMeetingChange => 'Change';

  @override
  String get orderMeetingAgree => 'Agree';

  @override
  String get orderMeetingAgreed => 'You both agreed.';

  @override
  String get orderMeetingWaiting => 'Waiting for the other person to agree.';

  @override
  String get orderMeetingAsk => 'The other person suggested this place.';

  @override
  String get orderMeetingSafety => 'Meet in a public place with people around.';

  @override
  String get orderMeetingPlace => 'A public place';

  @override
  String get orderMeetingAddress => 'My address';

  @override
  String get orderMeetingAddressField => 'Address';

  @override
  String get orderMeetingAddressHint =>
      'Only the traveler of this order sees it. It is deleted after delivery.';

  @override
  String get orderMeetingAddressLater =>
      'You can type your address after the item is bought.';

  @override
  String get orderMeetingSearch => 'Search for a place';

  @override
  String get orderMeetingNoPlace => 'No place found.';

  @override
  String get orderMeetingChoose => 'Choose a place.';

  @override
  String get orderMeetingWhen => 'When (optional)';

  @override
  String get orderMeetingClearTime => 'Remove the time';

  @override
  String get orderMeetingPast => 'Choose a later time.';

  @override
  String get orderMeetingNote => 'Note (optional)';

  @override
  String get orderMeetingNoteHint => 'For example: main gate, next to the cafe';

  @override
  String get orderMeetingSent => 'Meeting point sent.';

  @override
  String orderClosedStep(String status) {
    return 'This step is closed. Order status: $status';
  }

  @override
  String orderCodeLeft(String time) {
    return 'Works for $time';
  }

  @override
  String orderCodeSemantics(String digits) {
    return 'Your code: $digits';
  }

  @override
  String orderCodeWrong(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Wrong code. $count tries left.',
      one: 'Wrong code. 1 try left.',
    );
    return '$_temp0';
  }

  @override
  String orderMeetingNoteLine(String note) {
    return 'Note: $note';
  }

  @override
  String orderAddressLength(int min, int max) {
    return 'Write $min to $max characters.';
  }

  @override
  String orderCompletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count completed orders',
      one: '1 completed order',
      zero: 'No completed orders yet',
    );
    return '$_temp0';
  }

  @override
  String orderCancelReason(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'changedPlans': 'My plans changed',
      'itemNotFound': 'The item was not found',
      'priceChanged': 'The price changed',
      'noReply': 'The other person does not reply',
      'other': 'Another reason',
    });
    return '$_temp0';
  }

  @override
  String orderDisputeReason(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'notReceived': 'I did not get the item',
      'wrongItem': 'Wrong item',
      'damaged': 'The item is damaged',
      'noShow': 'The other person did not come',
      'payment': 'A payment problem between us',
      'other': 'Something else',
    });
    return '$_temp0';
  }

  @override
  String orderDisputeReasonShown(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'notReceived': 'Reason: item not received',
      'wrongItem': 'Reason: wrong item',
      'damaged': 'Reason: item damaged',
      'noShow': 'Reason: one person did not come',
      'payment': 'Reason: a payment problem between you two',
      'other': 'Reason: something else',
    });
    return '$_temp0';
  }

  @override
  String orderFailure(String code) {
    String _temp0 = intl.Intl.selectLogic(code, {
      'changed': 'This order just changed. Please look again.',
      'notAllowed': 'This step is not possible now.',
      'late': 'The time for this step is over.',
      'tripClosed': 'The trip was cancelled.',
      'tripNotStarted': 'You can do this from 1 hour before the trip starts.',
      'meetingClosed': 'The meeting point can\'t be changed now.',
      'addressNotAllowed':
          'The customer can type an address after the item is bought.',
      'notReady': 'The traveler is not at the meeting point yet.',
      'codeLocked':
          'No more codes for this order. If you have the item, tap “I got it”.',
      'codeInText': 'Do not write your delivery code here. Show it only when you have the item.',
      'otherAnswered':
          'The other person added their side, so our team decides now.',
      'alreadyAnswered': 'You already added your side.',
      'disputesLimit': 'You already reported 2 problems on this order.',
      'cannotWithdraw': 'You can\'t take this back now. Our team decides.',
      'contactInfo': 'No phone numbers, emails or links here.',
      'invalidInput': 'Some details are not valid. Please check them.',
      'rateLimited': 'Too many tries. Please wait a while and try again.',
      'notFound': 'This order is not available.',
      'suspended': 'Your account is suspended.',
      'signInRequired': 'Please sign in again.',
      'network': 'No connection. Check your internet and try again.',
      'other': 'Something went wrong. Please try again.',
    });
    return '$_temp0';
  }

  @override
  String get reviewTitle => 'Review';

  @override
  String get reviewsTitle => 'Reviews';

  @override
  String get reviewsMine => 'My public profile and reviews';

  @override
  String get reviewAskTitle => 'How did it go?';

  @override
  String reviewAskPerson(String name) {
    return 'How was it with $name?';
  }

  @override
  String reviewUntil(String date) {
    return 'You can review until $date.';
  }

  @override
  String get reviewLeave => 'Leave a review';

  @override
  String get reviewSee => 'See reviews';

  @override
  String get reviewSeeMine => 'See my review';

  @override
  String reviewSaved(String date) {
    return 'Your review is saved. It appears when both of you have written, or on $date.';
  }

  @override
  String get reviewSavedShort => 'Your review is saved.';

  @override
  String get reviewPublished => 'Both reviews are published.';

  @override
  String reviewHiddenHint(String date) {
    return 'Nobody sees your review until you have both written one, or until $date. You can\'t change it after you send it.';
  }

  @override
  String reviewScoreName(String score) {
    String _temp0 = intl.Intl.selectLogic(score, {
      'communication': 'Communication',
      'reliability': 'Reliability',
      'timeliness': 'On time',
      'overall': 'Overall',
      'other': 'Score',
    });
    return '$_temp0';
  }

  @override
  String reviewStars(int count) {
    return '$count of 5';
  }

  @override
  String reviewStarsFor(String name, int count) {
    return '$name: $count of 5';
  }

  @override
  String get reviewStarsNeeded => 'Choose stars for all four lines.';

  @override
  String get reviewText => 'A few words (optional)';

  @override
  String get reviewTextHint =>
      'Everyone with an account can read this. No phone numbers or links.';

  @override
  String get reviewSend => 'Send review';

  @override
  String get reviewYours => 'Your review';

  @override
  String get reviewTheirs => 'Their review of you';

  @override
  String get reviewTheirsNone =>
      'There is no review from the other person to show.';

  @override
  String get reviewTimeOver => 'The time to review is over.';

  @override
  String get reviewNotYet => 'You can review after the order is completed.';

  @override
  String get reviewHiddenByTeam => 'Our team hid this review.';

  @override
  String reviewFailure(String code) {
    String _temp0 = intl.Intl.selectLogic(code, {
      'notCompleted': 'You can review after the order is completed.',
      'closed': 'The time to review is over.',
      'alreadyReviewed': 'You already reviewed this order.',
      'otherUnavailable': 'This person no longer has an account.',
      'contactInfo': 'No phone numbers, emails, links or social media names.',
      'suspended': 'Your account cannot do this now.',
      'rateLimited': 'Too many tries. Wait a little and try again.',
      'network': 'No connection. Check the internet and try again.',
      'other': 'Something went wrong. Please try again.',
    });
    return '$_temp0';
  }

  @override
  String get reviewsAsTraveler => 'As a traveler';

  @override
  String get reviewsAsCustomer => 'As a customer';

  @override
  String get reviewsEmpty => 'No reviews yet.';

  @override
  String get reviewsMoreFailed => 'Could not load more reviews.';

  @override
  String get reviewReport => 'Report this review';

  @override
  String get reviewReportBody =>
      'Tell us what is wrong with it. The writer does not see who reported it.';

  @override
  String get reportGone => 'This is not available any more.';

  @override
  String customerRatingLine(String rating) {
    return 'As a customer: $rating';
  }

  @override
  String get customerRatingNone => 'New customer';

  @override
  String get trustedTraveler => 'Trusted traveler';

  @override
  String get trustedTravelerBody =>
      'This traveler delivered to at least 5 different customers, has good ratings, and has a verified email and phone. It is not an identity check.';

  @override
  String get savedWhenOnline =>
      'No connection. It will be saved when you are online again.';

  @override
  String get notificationsEmpty => 'No notifications yet';

  @override
  String get notificationsEmptyBody =>
      'News about your trips, requests and reviews shows here.';

  @override
  String get notificationsKept => 'Notifications stay here for 30 days.';

  @override
  String get notificationsMarkAll => 'Mark all as read';

  @override
  String notificationsUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Notifications, $count unread',
      one: 'Notifications, 1 unread',
      zero: 'Notifications',
    );
    return '$_temp0';
  }

  @override
  String get notificationUnread => 'Unread';

  @override
  String get notificationOpen => 'Open';

  @override
  String notificationBefore(String time) {
    return 'Before $time';
  }

  @override
  String get notificationSettingsTitle => 'Notification settings';

  @override
  String get notificationSettingsBody =>
      'Choose what we may send to your phone. News about your requests and reviews always shows in the app.';

  @override
  String notificationGroup(String group) {
    String _temp0 = intl.Intl.selectLogic(group, {
      'orders': 'Requests and orders',
      'messages': 'Messages',
      'reviews': 'Reviews and invites',
      'tripAlerts': 'New trips to saved places',
      'other': 'Other',
    });
    return '$_temp0';
  }

  @override
  String notificationGroupHint(String group) {
    String _temp0 = intl.Intl.selectLogic(group, {
      'orders': 'Offers, steps, meeting points and time limits',
      'messages': 'New chat messages. In the app you see them in the chat.',
      'reviews': 'New reviews and friends who joined',
      'tripAlerts': 'For places in your favorites. At most 1 a day for each place. When off, they do not show in the app either.',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get notificationsNotConnected =>
      'Phone notifications are not connected yet (test version). You see new notifications inside the app.';

  @override
  String get notificationsPhoneOff =>
      'Phone notifications are off. You can turn them on in the settings of your phone.';

  @override
  String get notificationsAskTitle => 'Get news on your phone?';

  @override
  String get notificationsAskBody =>
      'We tell you about answers, new messages and time limits. We never show names or items on the locked screen. The app works without it too.';

  @override
  String get notificationsTurnOn => 'Turn on';

  @override
  String get inviteTitle => 'Invite a friend';

  @override
  String get inviteBody =>
      'Give this code to a friend. They type it when they make their profile.';

  @override
  String get inviteNoReward =>
      'There is no reward. You help more people find trips.';

  @override
  String get inviteCodeLabel => 'Your code';

  @override
  String get inviteCopy => 'Copy code';

  @override
  String get inviteCopied => 'Code copied.';

  @override
  String inviteJoined(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count friends joined.',
      one: '1 friend joined.',
      zero: 'No friends joined yet.',
    );
    return '$_temp0';
  }

  @override
  String get inviteOff => 'Invites are off now.';

  @override
  String get inviteCodeField => 'Invite code (optional)';

  @override
  String get inviteCodeHelper => '8 letters and numbers from a friend';

  @override
  String get inviteCodeInvalid =>
      'This does not look like a code. Check it or leave it empty.';

  @override
  String get inviteCodeUnknown =>
      'Your profile is ready. We did not find the invite code.';

  @override
  String notificationTitle(String type) {
    String _temp0 = intl.Intl.selectLogic(type, {
      'newRequest': 'New request',
      'newOffer': 'New fee offer',
      'offerAccepted': 'Request accepted',
      'confirmOrder': 'Please confirm',
      'requestRejected': 'Request not accepted',
      'requestClosed': 'Request closed',
      'requestExpired': 'Request ended',
      'orderConfirmed': 'Order confirmed',
      'itemPurchased': 'Item bought',
      'travelerArriving': 'The traveler is here',
      'delivered': 'Delivered',
      'customerConfirmed': 'The customer got the item',
      'orderExpired': 'Order ended',
      'orderOnHold': 'Order on hold',
      'problemOpened': 'A problem was reported',
      'problemUpdate': 'Problem update',
      'meetingSuggested': 'Meeting point',
      'meetingAgreed': 'Meeting point agreed',
      'tripStarting': 'Trip starting soon',
      'offerReminder': 'Offer ends soon',
      'orderReminder': 'Time is running out',
      'leaveReview': 'How did it go?',
      'newReview': 'New review',
      'friendJoined': 'A friend joined',
      'tripAlert': 'New trip',
      'tripRemoved': 'Your trip was removed',
      'supportReply': 'Bilmarra support',
      'identityResult': 'Identity check',
      'other': 'Notification',
    });
    return '$_temp0';
  }

  @override
  String notificationBody(String type) {
    String _temp0 = intl.Intl.selectLogic(type, {
      'newRequest': 'Someone wants you to bring an item.',
      'newOffer': 'You have a new offer to answer.',
      'offerAccepted': 'The traveler will bring your item.',
      'confirmOrder':
          'Your offer was accepted. Confirm that you will bring the item.',
      'requestRejected': 'You can ask another traveler.',
      'requestClosed': 'This request was closed.',
      'requestExpired': 'The time to answer is over.',
      'orderConfirmed': 'The traveler will bring your item.',
      'itemPurchased': 'The traveler bought your item.',
      'travelerArriving': 'Check your item, then show your code.',
      'delivered': 'Is everything fine? Confirm or report a problem.',
      'customerConfirmed': 'The customer confirmed the delivery.',
      'orderExpired': 'The time limit passed.',
      'orderOnHold': 'Open the order to see what you can do.',
      'problemOpened': 'Open the order to add your side.',
      'problemUpdate': 'There is news about a problem on this order.',
      'meetingSuggested': 'A meeting point was suggested. Do you agree?',
      'meetingAgreed': 'You both agreed on the meeting point.',
      'tripStarting': 'The trip starts in less than 1 hour.',
      'offerReminder': 'This offer is waiting for your answer.',
      'orderReminder': 'This order needs a step from you.',
      'leaveReview': 'You can review for 7 days after the order is completed.',
      'newReview': 'You have a new review.',
      'friendJoined': 'Someone joined with your invite code.',
      'tripAlert': 'There is a new trip to a place you saved.',
      'tripRemoved':
          'Our team removed it because it does not follow the rules.',
      'supportReply': 'We answered your question.',
      'identityResult': 'There is news about your identity check.',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get helpTitle => 'Help';

  @override
  String get helpQuestions => 'Common questions';

  @override
  String get helpWrite => 'Write to us';

  @override
  String get helpWriteBody =>
      'Did not find your answer? Send us a question. The answer comes here in the app.';

  @override
  String get helpWriteSignIn => 'Sign in to write to us';

  @override
  String get helpMine => 'My questions';

  @override
  String get helpMineEmpty => 'No questions yet';

  @override
  String get helpNew => 'New question';

  @override
  String get helpTopic => 'What is it about?';

  @override
  String helpTopicName(String topic) {
    String _temp0 = intl.Intl.selectLogic(topic, {
      'account': 'My account',
      'order': 'An order',
      'trip': 'A trip',
      'safety': 'Safety',
      'suspension': 'My suspension',
      'other': 'Something else',
    });
    return '$_temp0';
  }

  @override
  String get helpText => 'Your question';

  @override
  String get helpTextHint =>
      'Write 10 to 1000 characters. Do not write passwords.';

  @override
  String get helpTextInvalid => 'Write 10 to 1000 characters.';

  @override
  String get helpTopicRequired => 'Choose what it is about.';

  @override
  String helpAboutOrder(String item) {
    return 'About this order: $item';
  }

  @override
  String get helpAboutOrderNoName => 'About one of your orders';

  @override
  String get helpSend => 'Send';

  @override
  String get helpSent => 'Sent. We will answer here.';

  @override
  String get helpReply => 'Write a reply';

  @override
  String get helpStatusWaiting => 'Waiting for our answer';

  @override
  String get helpStatusAnswered => 'Answered';

  @override
  String get helpStatusClosed => 'Closed';

  @override
  String get helpClosedNote =>
      'This question is closed. You can send a new one.';

  @override
  String get helpFull =>
      'This question has the most messages allowed. Please send a new one.';

  @override
  String get helpFromUs => 'Bilmarra support';

  @override
  String get helpFromYou => 'You';

  @override
  String get helpOpenLimit =>
      'You already have 3 open questions. Please wait for our answer first.';

  @override
  String get helpRateLimit =>
      'You sent many messages today. Please try again tomorrow.';

  @override
  String get helpGone => 'This question is not available.';

  @override
  String get helpWithOrder => 'Get help with this order';

  @override
  String get suspendedTitle => 'Your account is suspended';

  @override
  String suspendedReason(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'prohibited_items': 'Reason: items that are not allowed.',
      'scam': 'Reason: it looked like a scam.',
      'offensive': 'Reason: offensive behavior.',
      'fake_account': 'Reason: the account does not look real.',
      'other': 'Reason: our rules were not followed.',
    });
    return '$_temp0';
  }

  @override
  String get suspendedBody =>
      'You cannot post trips, send requests or chat. You can still read, add your side to a problem, and write to us.';

  @override
  String get suspendedWrite => 'Write to us';

  @override
  String get reportPerson => 'Report this person';

  @override
  String get reportPersonBody =>
      'Tell us what is wrong. The person will not see who reported.';

  @override
  String get itemNotAllowed =>
      'This is not allowed on Bilmarra. Change the text, or see the list of items that are not allowed.';

  @override
  String get identityTitle => 'Confirm your identity (Level 2)';

  @override
  String get identityTestNote =>
      'Test version: no document is asked for and nothing is really checked.';

  @override
  String get identityAsk => 'Ask for a check';

  @override
  String get identityPending => 'Your check is waiting for our team.';

  @override
  String identityRejected(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'unclear': 'Your check was not accepted: it was not clear.',
      'no_match': 'Your check was not accepted: the details did not match.',
      'other': 'Your check was not accepted.',
    });
    return '$_temp0';
  }

  @override
  String get identityRevoked => 'Level 2 was removed. You can ask again.';

  @override
  String get identitySent => 'Sent. We will tell you the result.';

  @override
  String get faqWhatQ => 'What is Bilmarra?';

  @override
  String get faqWhatA =>
      'People who are already going somewhere can bring an item for you. You agree on a small fee with them.';

  @override
  String get faqAskQ => 'How do I ask for an item?';

  @override
  String get faqAskA =>
      'Find a trip, open it and tap the request button. Write the item, your budget and the fee you offer. The traveler can accept, decline or suggest another fee.';

  @override
  String get faqTripQ => 'How do I bring items for others?';

  @override
  String get faqTripA =>
      'Post your trip: where, when and how many requests you can take. You need a mobile number on your account. People then send you requests.';

  @override
  String get faqPayQ => 'How do we pay?';

  @override
  String get faqPayA =>
      'Not in the app. You agree on the price and how to pay between yourselves. The amounts in the app are information only.';

  @override
  String get faqCodeQ => 'What is the delivery code?';

  @override
  String get faqCodeA =>
      'When you meet, the customer checks the item and shows a 6-digit code. The traveler types it in the app. Never send the code before you have the item.';

  @override
  String get faqCancelQ => 'Can I cancel an order?';

  @override
  String get faqCancelA =>
      'Yes, until the traveler buys the item. After that, report a problem on the order page.';

  @override
  String get faqProblemQ => 'Something is wrong with my order';

  @override
  String get faqProblemA =>
      'Open the order and report a problem. After delivery you have 24 hours. The order waits while our team looks at both sides.';

  @override
  String get faqItemsQ => 'Which items are not allowed?';

  @override
  String get faqItemsA =>
      'For example drugs, weapons, alcohol, tobacco, vapes, prescription medicine and fake goods. The full list is on the page of items that are not allowed.';

  @override
  String get faqPhoneQ => 'Can others see my phone number?';

  @override
  String get faqPhoneA =>
      'No. The other person sees it only if you tap to share it in the chat of an order. You can stop sharing.';

  @override
  String get faqReportQ => 'How do I block or report someone?';

  @override
  String get faqReportA =>
      'Open the chat to block or report. You can also report a trip, a review or a profile. The other person does not see who reported.';

  @override
  String get faqLevelsQ => 'What do the levels and the badge mean?';

  @override
  String get faqLevelsA =>
      'Level 1: the email and the mobile number are confirmed. \"Trusted traveler\": delivered to at least 5 different customers with good ratings.';

  @override
  String get faqDeleteQ => 'How do I delete my account?';

  @override
  String get faqDeleteA =>
      'Profile, then Account and security, then Delete account. Your profile, trips and messages are removed.';

  @override
  String get helpSeeItems => 'See the items that are not allowed';

  @override
  String get detailsTimesOnlyRounded => 'Times are rounded to the hour.';

  @override
  String get profileContactNotAllowed =>
      'No phone numbers, emails, links or social media names in your name or bio.';

  @override
  String get helpConfirmFirst =>
      'Confirm your email or phone number first. Then we can answer you.';
}
