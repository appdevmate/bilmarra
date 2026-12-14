import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Bilmarra'**
  String get appName;

  /// No description provided for @appSlogan.
  ///
  /// In en, this message translates to:
  /// **'Going somewhere? Earn money by bringing something for someone else.'**
  String get appSlogan;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get loading;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong.'**
  String get errorGeneric;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @comingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get comingSoon;

  /// No description provided for @languageTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your language'**
  String get languageTitle;

  /// No description provided for @languageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'You can change it later in your account.'**
  String get languageSubtitle;

  /// No description provided for @languageArabic.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get languageArabic;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @continueButton.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueButton;

  /// No description provided for @onboardingTitle1.
  ///
  /// In en, this message translates to:
  /// **'Going somewhere?'**
  String get onboardingTitle1;

  /// No description provided for @onboardingBody1.
  ///
  /// In en, this message translates to:
  /// **'Post where you are going and bring items for people nearby.'**
  String get onboardingBody1;

  /// No description provided for @onboardingTitle2.
  ///
  /// In en, this message translates to:
  /// **'Need something?'**
  String get onboardingTitle2;

  /// No description provided for @onboardingBody2.
  ///
  /// In en, this message translates to:
  /// **'Find someone already going there and ask them to bring it.'**
  String get onboardingBody2;

  /// No description provided for @onboardingTitle3.
  ///
  /// In en, this message translates to:
  /// **'Agree and stay safe'**
  String get onboardingTitle3;

  /// No description provided for @onboardingBody3.
  ///
  /// In en, this message translates to:
  /// **'You agree on the fee and payment together. The app does not handle money. Meet in public places.'**
  String get onboardingBody3;

  /// No description provided for @onboardingNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get onboardingNext;

  /// No description provided for @onboardingSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get onboardingSkip;

  /// No description provided for @onboardingStart.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get onboardingStart;

  /// No description provided for @onboardingPageLabel.
  ///
  /// In en, this message translates to:
  /// **'Page {current} of {total}'**
  String onboardingPageLabel(int current, int total);

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navTrips.
  ///
  /// In en, this message translates to:
  /// **'Trips'**
  String get navTrips;

  /// No description provided for @navPostTrip.
  ///
  /// In en, this message translates to:
  /// **'Post trip'**
  String get navPostTrip;

  /// No description provided for @navOrders.
  ///
  /// In en, this message translates to:
  /// **'Orders'**
  String get navOrders;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @homeWelcome.
  ///
  /// In en, this message translates to:
  /// **'Where are you going today?'**
  String get homeWelcome;

  /// No description provided for @homeSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search places, malls or shops'**
  String get homeSearchHint;

  /// No description provided for @homeCurrentCity.
  ///
  /// In en, this message translates to:
  /// **'Current city'**
  String get homeCurrentCity;

  /// No description provided for @cityDoha.
  ///
  /// In en, this message translates to:
  /// **'Doha'**
  String get cityDoha;

  /// No description provided for @homeNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get homeNotifications;

  /// No description provided for @homeCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get homeCategories;

  /// No description provided for @categoryMalls.
  ///
  /// In en, this message translates to:
  /// **'Malls'**
  String get categoryMalls;

  /// No description provided for @categoryCoffee.
  ///
  /// In en, this message translates to:
  /// **'Coffee Shops'**
  String get categoryCoffee;

  /// No description provided for @categoryRestaurants.
  ///
  /// In en, this message translates to:
  /// **'Restaurants'**
  String get categoryRestaurants;

  /// No description provided for @categorySupermarkets.
  ///
  /// In en, this message translates to:
  /// **'Supermarkets'**
  String get categorySupermarkets;

  /// No description provided for @categoryElectronics.
  ///
  /// In en, this message translates to:
  /// **'Electronics'**
  String get categoryElectronics;

  /// No description provided for @categoryPharmacies.
  ///
  /// In en, this message translates to:
  /// **'Pharmacies'**
  String get categoryPharmacies;

  /// No description provided for @categoryCinema.
  ///
  /// In en, this message translates to:
  /// **'Cinema'**
  String get categoryCinema;

  /// No description provided for @categoryTravel.
  ///
  /// In en, this message translates to:
  /// **'Travel'**
  String get categoryTravel;

  /// No description provided for @categoryOther.
  ///
  /// In en, this message translates to:
  /// **'Other Places'**
  String get categoryOther;

  /// No description provided for @sectionNearYou.
  ///
  /// In en, this message translates to:
  /// **'Trips Near You'**
  String get sectionNearYou;

  /// No description provided for @sectionToday.
  ///
  /// In en, this message translates to:
  /// **'Happening Today'**
  String get sectionToday;

  /// No description provided for @sectionPopular.
  ///
  /// In en, this message translates to:
  /// **'Popular Destinations'**
  String get sectionPopular;

  /// No description provided for @sectionInternational.
  ///
  /// In en, this message translates to:
  /// **'International Travelers'**
  String get sectionInternational;

  /// No description provided for @sectionRecent.
  ///
  /// In en, this message translates to:
  /// **'Recently Posted Trips'**
  String get sectionRecent;

  /// No description provided for @seeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get seeAll;

  /// No description provided for @internationalOffNotice.
  ///
  /// In en, this message translates to:
  /// **'International trips come later. They need a legal review first.'**
  String get internationalOffNotice;

  /// No description provided for @imGoing.
  ///
  /// In en, this message translates to:
  /// **'I\'m Going'**
  String get imGoing;

  /// No description provided for @sampleDataBanner.
  ///
  /// In en, this message translates to:
  /// **'Sample data for testing. These are not real trips.'**
  String get sampleDataBanner;

  /// No description provided for @emptyTrips.
  ///
  /// In en, this message translates to:
  /// **'No trips yet.'**
  String get emptyTrips;

  /// No description provided for @emptyTripsHint.
  ///
  /// In en, this message translates to:
  /// **'Be the first to post a trip.'**
  String get emptyTripsHint;

  /// No description provided for @tripDeparts.
  ///
  /// In en, this message translates to:
  /// **'Leaves {time}'**
  String tripDeparts(String time);

  /// No description provided for @tripReturns.
  ///
  /// In en, this message translates to:
  /// **'Back {time}'**
  String tripReturns(String time);

  /// No description provided for @tripDistanceKm.
  ///
  /// In en, this message translates to:
  /// **'{km} km away'**
  String tripDistanceKm(String km);

  /// No description provided for @tripSpotsLeft.
  ///
  /// In en, this message translates to:
  /// **'{available} of {total} spots left'**
  String tripSpotsLeft(int available, int total);

  /// No description provided for @tripAccepted.
  ///
  /// In en, this message translates to:
  /// **'{count} accepted'**
  String tripAccepted(int count);

  /// No description provided for @tripFeeFrom.
  ///
  /// In en, this message translates to:
  /// **'Fee from {amount}'**
  String tripFeeFrom(String amount);

  /// No description provided for @currencyAmount.
  ///
  /// In en, this message translates to:
  /// **'{amount} QAR'**
  String currencyAmount(String amount);

  /// No description provided for @ratingLabel.
  ///
  /// In en, this message translates to:
  /// **'Rating {rating}'**
  String ratingLabel(String rating);

  /// No description provided for @newTraveler.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get newTraveler;

  /// No description provided for @verifiedLevel.
  ///
  /// In en, this message translates to:
  /// **'Verified level {level}'**
  String verifiedLevel(int level);

  /// No description provided for @notVerified.
  ///
  /// In en, this message translates to:
  /// **'Not verified'**
  String get notVerified;

  /// No description provided for @tripsTitle.
  ///
  /// In en, this message translates to:
  /// **'Trips'**
  String get tripsTitle;

  /// No description provided for @tripsResultsFor.
  ///
  /// In en, this message translates to:
  /// **'Results for \"{query}\"'**
  String tripsResultsFor(String query);

  /// No description provided for @clearFilter.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearFilter;

  /// No description provided for @tripDetailsLater.
  ///
  /// In en, this message translates to:
  /// **'Trip details come in a later phase.'**
  String get tripDetailsLater;

  /// No description provided for @postTripTitle.
  ///
  /// In en, this message translates to:
  /// **'Post a trip'**
  String get postTripTitle;

  /// No description provided for @postTripIntro.
  ///
  /// In en, this message translates to:
  /// **'Going somewhere? Tell people and bring items for them.'**
  String get postTripIntro;

  /// No description provided for @wizardTitle.
  ///
  /// In en, this message translates to:
  /// **'New trip'**
  String get wizardTitle;

  /// No description provided for @wizardStepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}'**
  String wizardStepOf(int step, int total);

  /// No description provided for @wizardBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get wizardBack;

  /// No description provided for @wizardNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get wizardNext;

  /// No description provided for @wizardPublish.
  ///
  /// In en, this message translates to:
  /// **'Publish trip'**
  String get wizardPublish;

  /// No description provided for @wizardClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get wizardClose;

  /// No description provided for @stepDestinationTitle.
  ///
  /// In en, this message translates to:
  /// **'Where are you going?'**
  String get stepDestinationTitle;

  /// No description provided for @stepDestinationSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search a place'**
  String get stepDestinationSearchHint;

  /// No description provided for @stepDestinationPlacesNote.
  ///
  /// In en, this message translates to:
  /// **'Sample places. Google Places search comes later.'**
  String get stepDestinationPlacesNote;

  /// No description provided for @stepDestinationNoResults.
  ///
  /// In en, this message translates to:
  /// **'No places found.'**
  String get stepDestinationNoResults;

  /// No description provided for @stepCategoryTitle.
  ///
  /// In en, this message translates to:
  /// **'What kind of place is it?'**
  String get stepCategoryTitle;

  /// No description provided for @stepDepartureTitle.
  ///
  /// In en, this message translates to:
  /// **'When do you leave?'**
  String get stepDepartureTitle;

  /// No description provided for @stepReturnTitle.
  ///
  /// In en, this message translates to:
  /// **'When will you be back?'**
  String get stepReturnTitle;

  /// No description provided for @pickDate.
  ///
  /// In en, this message translates to:
  /// **'Pick date'**
  String get pickDate;

  /// No description provided for @pickTime.
  ///
  /// In en, this message translates to:
  /// **'Pick time'**
  String get pickTime;

  /// No description provided for @notSelected.
  ///
  /// In en, this message translates to:
  /// **'Not selected yet'**
  String get notSelected;

  /// No description provided for @stepStartAreaTitle.
  ///
  /// In en, this message translates to:
  /// **'Which area do you start from?'**
  String get stepStartAreaTitle;

  /// No description provided for @stepStartAreaNote.
  ///
  /// In en, this message translates to:
  /// **'Only the area is shown, never your exact location.'**
  String get stepStartAreaNote;

  /// No description provided for @stepDeliveryTitle.
  ///
  /// In en, this message translates to:
  /// **'How will you hand over items?'**
  String get stepDeliveryTitle;

  /// No description provided for @deliveryMeetPublic.
  ///
  /// In en, this message translates to:
  /// **'Meet at a public location'**
  String get deliveryMeetPublic;

  /// No description provided for @deliveryToCustomer.
  ///
  /// In en, this message translates to:
  /// **'Deliver to customer'**
  String get deliveryToCustomer;

  /// No description provided for @deliveryPickup.
  ///
  /// In en, this message translates to:
  /// **'Arrange pickup'**
  String get deliveryPickup;

  /// No description provided for @deliveryPublicTip.
  ///
  /// In en, this message translates to:
  /// **'Public places are safer.'**
  String get deliveryPublicTip;

  /// No description provided for @stepCapacityTitle.
  ///
  /// In en, this message translates to:
  /// **'How much can you carry?'**
  String get stepCapacityTitle;

  /// No description provided for @capacityMaxRequests.
  ///
  /// In en, this message translates to:
  /// **'Maximum requests'**
  String get capacityMaxRequests;

  /// No description provided for @capacitySmallOnly.
  ///
  /// In en, this message translates to:
  /// **'Small items only'**
  String get capacitySmallOnly;

  /// No description provided for @capacityNoFragile.
  ///
  /// In en, this message translates to:
  /// **'No fragile items'**
  String get capacityNoFragile;

  /// No description provided for @capacityMaxKg.
  ///
  /// In en, this message translates to:
  /// **'Maximum weight in kg (optional)'**
  String get capacityMaxKg;

  /// No description provided for @decrease.
  ///
  /// In en, this message translates to:
  /// **'Decrease'**
  String get decrease;

  /// No description provided for @increase.
  ///
  /// In en, this message translates to:
  /// **'Increase'**
  String get increase;

  /// No description provided for @stepFeeTitle.
  ///
  /// In en, this message translates to:
  /// **'Minimum service fee'**
  String get stepFeeTitle;

  /// No description provided for @stepFeeLabel.
  ///
  /// In en, this message translates to:
  /// **'Fee in QAR'**
  String get stepFeeLabel;

  /// No description provided for @stepFeeInfo.
  ///
  /// In en, this message translates to:
  /// **'For information only. The app does not handle money. You and the customer agree on the fee and payment yourselves.'**
  String get stepFeeInfo;

  /// No description provided for @stepNotesTitle.
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get stepNotesTitle;

  /// No description provided for @stepNotesHint.
  ///
  /// In en, this message translates to:
  /// **'For example: I can only shop on the ground floor.'**
  String get stepNotesHint;

  /// No description provided for @stepReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Check and publish'**
  String get stepReviewTitle;

  /// No description provided for @safetyReminder.
  ///
  /// In en, this message translates to:
  /// **'Safety: agree before buying, keep receipts, and meet in public.'**
  String get safetyReminder;

  /// No description provided for @reviewDestination.
  ///
  /// In en, this message translates to:
  /// **'Destination'**
  String get reviewDestination;

  /// No description provided for @reviewCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get reviewCategory;

  /// No description provided for @reviewDeparture.
  ///
  /// In en, this message translates to:
  /// **'Leaves'**
  String get reviewDeparture;

  /// No description provided for @reviewReturn.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get reviewReturn;

  /// No description provided for @reviewStartArea.
  ///
  /// In en, this message translates to:
  /// **'Starts from'**
  String get reviewStartArea;

  /// No description provided for @reviewDelivery.
  ///
  /// In en, this message translates to:
  /// **'Handover'**
  String get reviewDelivery;

  /// No description provided for @reviewCapacity.
  ///
  /// In en, this message translates to:
  /// **'Capacity'**
  String get reviewCapacity;

  /// No description provided for @reviewFee.
  ///
  /// In en, this message translates to:
  /// **'Minimum fee'**
  String get reviewFee;

  /// No description provided for @reviewNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get reviewNotes;

  /// No description provided for @reviewNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get reviewNone;

  /// No description provided for @capacitySummary.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Up to 1 request} other{Up to {count} requests}}'**
  String capacitySummary(int count);

  /// No description provided for @capacityKgSummary.
  ///
  /// In en, this message translates to:
  /// **'Max {kg} kg'**
  String capacityKgSummary(int kg);

  /// No description provided for @publishSuccess.
  ///
  /// In en, this message translates to:
  /// **'Trip published. Sample mode: saved on this device only until you close the app.'**
  String get publishSuccess;

  /// No description provided for @publishError.
  ///
  /// In en, this message translates to:
  /// **'Could not publish the trip.'**
  String get publishError;

  /// No description provided for @errorDestinationRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose a destination.'**
  String get errorDestinationRequired;

  /// No description provided for @errorCategoryRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose a category.'**
  String get errorCategoryRequired;

  /// No description provided for @errorDepartureRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose when you leave.'**
  String get errorDepartureRequired;

  /// No description provided for @errorDepartureInPast.
  ///
  /// In en, this message translates to:
  /// **'Departure must be in the future.'**
  String get errorDepartureInPast;

  /// No description provided for @errorReturnRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose when you will be back.'**
  String get errorReturnRequired;

  /// No description provided for @errorReturnBeforeDeparture.
  ///
  /// In en, this message translates to:
  /// **'Return must be after departure.'**
  String get errorReturnBeforeDeparture;

  /// No description provided for @errorStartAreaRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose a starting area.'**
  String get errorStartAreaRequired;

  /// No description provided for @errorDeliveryRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one handover option.'**
  String get errorDeliveryRequired;

  /// No description provided for @errorMaxRequestsRange.
  ///
  /// In en, this message translates to:
  /// **'Choose between {min} and {max} requests.'**
  String errorMaxRequestsRange(int min, int max);

  /// No description provided for @errorMaxKgInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a weight from {min} to {max} kg.'**
  String errorMaxKgInvalid(int min, int max);

  /// No description provided for @errorFeeRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a fee.'**
  String get errorFeeRequired;

  /// No description provided for @errorFeeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number from {min} to {max}.'**
  String errorFeeInvalid(int min, int max);

  /// No description provided for @errorNotesTooLong.
  ///
  /// In en, this message translates to:
  /// **'Notes must be {max} characters or less.'**
  String errorNotesTooLong(int max);

  /// No description provided for @ordersTitle.
  ///
  /// In en, this message translates to:
  /// **'My orders'**
  String get ordersTitle;

  /// No description provided for @ordersEmpty.
  ///
  /// In en, this message translates to:
  /// **'No orders yet.'**
  String get ordersEmpty;

  /// No description provided for @ordersComingLater.
  ///
  /// In en, this message translates to:
  /// **'Requests and orders come in Phases 5 to 7.'**
  String get ordersComingLater;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'My account'**
  String get profileTitle;

  /// No description provided for @profileGuest.
  ///
  /// In en, this message translates to:
  /// **'Guest'**
  String get profileGuest;

  /// No description provided for @profileSignInLater.
  ///
  /// In en, this message translates to:
  /// **'Sign-in comes in Phase 2.'**
  String get profileSignInLater;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @settingsTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsTheme;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @travelerYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get travelerYou;

  /// No description provided for @discardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard this trip?'**
  String get discardTitle;

  /// No description provided for @discardBody.
  ///
  /// In en, this message translates to:
  /// **'What you entered will be lost.'**
  String get discardBody;

  /// No description provided for @discardConfirm.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discardConfirm;

  /// No description provided for @keepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get keepEditing;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
