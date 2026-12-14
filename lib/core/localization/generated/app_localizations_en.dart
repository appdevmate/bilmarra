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
  String get homeCurrentCity => 'Current city';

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
  String get internationalOffNotice =>
      'International trips come later. They need a legal review first.';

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
    return '$km km away';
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
  String get newTraveler => 'New';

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
  String get tripDetailsLater => 'Trip details come in a later phase.';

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
      'Sample places. Google Places search comes later.';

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
  String get publishSuccess =>
      'Trip published. Sample mode: saved on this device only until you close the app.';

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
  String get ordersTitle => 'My orders';

  @override
  String get ordersEmpty => 'No orders yet.';

  @override
  String get ordersComingLater => 'Requests and orders come in Phases 5 to 7.';

  @override
  String get profileTitle => 'My account';

  @override
  String get profileGuest => 'Guest';

  @override
  String get profileSignInLater => 'Sign-in comes in Phase 2.';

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
}
