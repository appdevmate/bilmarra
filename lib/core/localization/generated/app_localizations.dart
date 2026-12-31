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
  /// **'Your area'**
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

  /// Trip card. Distance from the Home area the user chose (not from the traveler's start area) to the trip's place.
  ///
  /// In en, this message translates to:
  /// **'About {km} km from your area'**
  String tripDistanceKm(String km);

  /// Trip details. Same distance as tripDistanceKm, with the name of the user's Home area.
  ///
  /// In en, this message translates to:
  /// **'About {km} km from your area ({area})'**
  String tripDistanceFromArea(String km, String area);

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
  /// **'New traveler'**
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
  /// **'Choose from our list of places. More places come later.'**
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
  /// **'Trip published.'**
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

  /// No description provided for @testServerBanner.
  ///
  /// In en, this message translates to:
  /// **'Test mode: local test servers. Accounts here are not real and nothing is sent.'**
  String get testServerBanner;

  /// No description provided for @startupNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'This build is not connected to a server yet. Please use a test build.'**
  String get startupNotConfigured;

  /// No description provided for @startupFailed.
  ///
  /// In en, this message translates to:
  /// **'Bilmarra could not start. Check your connection, then close and open the app again.'**
  String get startupFailed;

  /// No description provided for @fieldRequired.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get fieldRequired;

  /// No description provided for @fieldTooLong.
  ///
  /// In en, this message translates to:
  /// **'Too long (max {max} characters)'**
  String fieldTooLong(int max);

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @later.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get later;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @signOutConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get signOutConfirmTitle;

  /// No description provided for @signOutConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'You can sign in again any time. Your account and data stay.'**
  String get signOutConfirmBody;

  /// No description provided for @resendIn.
  ///
  /// In en, this message translates to:
  /// **'Resend in {seconds}s'**
  String resendIn(int seconds);

  /// No description provided for @stepDone.
  ///
  /// In en, this message translates to:
  /// **'done'**
  String get stepDone;

  /// No description provided for @stepNotDone.
  ///
  /// In en, this message translates to:
  /// **'not done yet'**
  String get stepNotDone;

  /// Screen reader text for one verification step.
  ///
  /// In en, this message translates to:
  /// **'{step}: {status}'**
  String verificationStepStatus(String step, String status);

  /// No description provided for @authWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to Bilmarra'**
  String get authWelcomeTitle;

  /// No description provided for @authWelcomeBody.
  ///
  /// In en, this message translates to:
  /// **'Sign in to post trips, request items and chat. You can browse without an account.'**
  String get authWelcomeBody;

  /// No description provided for @authContinuePhone.
  ///
  /// In en, this message translates to:
  /// **'Continue with phone'**
  String get authContinuePhone;

  /// No description provided for @authContinueEmail.
  ///
  /// In en, this message translates to:
  /// **'Continue with email'**
  String get authContinueEmail;

  /// No description provided for @authContinueGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get authContinueGoogle;

  /// No description provided for @authContinueApple.
  ///
  /// In en, this message translates to:
  /// **'Continue with Apple'**
  String get authContinueApple;

  /// No description provided for @authProviderGoogle.
  ///
  /// In en, this message translates to:
  /// **'Google'**
  String get authProviderGoogle;

  /// No description provided for @authProviderApple.
  ///
  /// In en, this message translates to:
  /// **'Apple'**
  String get authProviderApple;

  /// No description provided for @authContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get authContinue;

  /// No description provided for @authBrowseAsGuest.
  ///
  /// In en, this message translates to:
  /// **'Browse without an account'**
  String get authBrowseAsGuest;

  /// No description provided for @authPoliciesNote.
  ///
  /// In en, this message translates to:
  /// **'By continuing you agree to:'**
  String get authPoliciesNote;

  /// No description provided for @authSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get authSignIn;

  /// No description provided for @authCreateAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get authCreateAccount;

  /// No description provided for @authSignInOrCreate.
  ///
  /// In en, this message translates to:
  /// **'Sign in or create an account'**
  String get authSignInOrCreate;

  /// No description provided for @authEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get authEmailLabel;

  /// No description provided for @authPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get authPasswordLabel;

  /// No description provided for @authPasswordRule.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters, with a letter and a number.'**
  String get authPasswordRule;

  /// No description provided for @authShowPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get authShowPassword;

  /// No description provided for @authHidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get authHidePassword;

  /// No description provided for @authForgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get authForgotPassword;

  /// No description provided for @authResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get authResetTitle;

  /// No description provided for @authResetBody.
  ///
  /// In en, this message translates to:
  /// **'Enter your email. We will send you a link to set a new password.'**
  String get authResetBody;

  /// No description provided for @authResetSend.
  ///
  /// In en, this message translates to:
  /// **'Send link'**
  String get authResetSend;

  /// No description provided for @authResetSentTitle.
  ///
  /// In en, this message translates to:
  /// **'Check your email'**
  String get authResetSentTitle;

  /// No description provided for @authResetSentBody.
  ///
  /// In en, this message translates to:
  /// **'If an account uses this email, a reset link is on its way.'**
  String get authResetSentBody;

  /// No description provided for @authTestAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Test {provider} account'**
  String authTestAccountTitle(String provider);

  /// No description provided for @authTestAccountBody.
  ///
  /// In en, this message translates to:
  /// **'Test mode: real sign-in is switched on later. Type any email to make a test account.'**
  String get authTestAccountBody;

  /// No description provided for @authErrorInvalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Wrong email or password.'**
  String get authErrorInvalidCredentials;

  /// No description provided for @authErrorEmailInUse.
  ///
  /// In en, this message translates to:
  /// **'Could not create the account. If you already have one, sign in instead.'**
  String get authErrorEmailInUse;

  /// No description provided for @authErrorWeakPassword.
  ///
  /// In en, this message translates to:
  /// **'Choose a stronger password.'**
  String get authErrorWeakPassword;

  /// No description provided for @authErrorInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email.'**
  String get authErrorInvalidEmail;

  /// No description provided for @authErrorInvalidPhone.
  ///
  /// In en, this message translates to:
  /// **'Enter a Qatar mobile number (8 digits).'**
  String get authErrorInvalidPhone;

  /// No description provided for @authErrorInvalidCode.
  ///
  /// In en, this message translates to:
  /// **'The code is not correct.'**
  String get authErrorInvalidCode;

  /// No description provided for @authErrorCodeExpired.
  ///
  /// In en, this message translates to:
  /// **'The code expired. Ask for a new one.'**
  String get authErrorCodeExpired;

  /// No description provided for @authErrorTooManyRequests.
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Wait a little and try again.'**
  String get authErrorTooManyRequests;

  /// No description provided for @authErrorNetwork.
  ///
  /// In en, this message translates to:
  /// **'No connection. Check the internet and try again.'**
  String get authErrorNetwork;

  /// No description provided for @authErrorRecentSignIn.
  ///
  /// In en, this message translates to:
  /// **'For your safety, sign in again first.'**
  String get authErrorRecentSignIn;

  /// No description provided for @authErrorCredentialInUse.
  ///
  /// In en, this message translates to:
  /// **'This is already linked to another account.'**
  String get authErrorCredentialInUse;

  /// No description provided for @authErrorCancelled.
  ///
  /// In en, this message translates to:
  /// **'Sign-in was cancelled.'**
  String get authErrorCancelled;

  /// No description provided for @authErrorNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'This option is not available yet.'**
  String get authErrorNotAvailable;

  /// No description provided for @authErrorPolicyOutdated.
  ///
  /// In en, this message translates to:
  /// **'The terms were updated. Please read and accept them again.'**
  String get authErrorPolicyOutdated;

  /// No description provided for @accountBlocked.
  ///
  /// In en, this message translates to:
  /// **'You can\'t use this account on Bilmarra right now. If you think this is a mistake, write to us.'**
  String get accountBlocked;

  /// No description provided for @profileTextNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'This text is not allowed on Bilmarra. Please change it.'**
  String get profileTextNotAllowed;

  /// No description provided for @completeProfileWrite.
  ///
  /// In en, this message translates to:
  /// **'Problem with your account? Write to us'**
  String get completeProfileWrite;

  /// No description provided for @detailsTimesPhoneNote.
  ///
  /// In en, this message translates to:
  /// **'Times are rounded to the hour. Confirm your phone number to see the exact times and the traveler\'s notes.'**
  String get detailsTimesPhoneNote;

  /// No description provided for @authErrorProfileExists.
  ///
  /// In en, this message translates to:
  /// **'Your profile already exists.'**
  String get authErrorProfileExists;

  /// No description provided for @phoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Mobile number'**
  String get phoneLabel;

  /// No description provided for @phoneHint.
  ///
  /// In en, this message translates to:
  /// **'5555 1234'**
  String get phoneHint;

  /// No description provided for @phonePrefix.
  ///
  /// In en, this message translates to:
  /// **'+974 '**
  String get phonePrefix;

  /// No description provided for @phoneEnterBody.
  ///
  /// In en, this message translates to:
  /// **'We will send a 6-digit code to your Qatar mobile number.'**
  String get phoneEnterBody;

  /// No description provided for @phoneSendCode.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get phoneSendCode;

  /// No description provided for @phoneCodeSentTo.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code sent to {phone}.'**
  String phoneCodeSentTo(String phone);

  /// No description provided for @phoneTestCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Test mode: no SMS is sent. Find the code in the Firebase Emulator UI (Authentication) or its log.'**
  String get phoneTestCodeHint;

  /// No description provided for @phoneCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get phoneCodeLabel;

  /// No description provided for @phoneConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get phoneConfirm;

  /// No description provided for @phoneChangeNumber.
  ///
  /// In en, this message translates to:
  /// **'Change number'**
  String get phoneChangeNumber;

  /// No description provided for @phoneResendCode.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get phoneResendCode;

  /// No description provided for @phoneAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add mobile number'**
  String get phoneAddTitle;

  /// No description provided for @phoneAdded.
  ///
  /// In en, this message translates to:
  /// **'Mobile number added and verified.'**
  String get phoneAdded;

  /// No description provided for @verifyEmailTitle.
  ///
  /// In en, this message translates to:
  /// **'Verify your email'**
  String get verifyEmailTitle;

  /// No description provided for @verifyEmailBody.
  ///
  /// In en, this message translates to:
  /// **'We sent a link to {email}. Open it, then come back here.'**
  String verifyEmailBody(String email);

  /// No description provided for @verifyEmailTestHint.
  ///
  /// In en, this message translates to:
  /// **'Test mode: the link is in the Firebase Emulator log.'**
  String get verifyEmailTestHint;

  /// No description provided for @verifyEmailDone.
  ///
  /// In en, this message translates to:
  /// **'I opened the link'**
  String get verifyEmailDone;

  /// No description provided for @verifyEmailResend.
  ///
  /// In en, this message translates to:
  /// **'Send the link again'**
  String get verifyEmailResend;

  /// No description provided for @verifyEmailSent.
  ///
  /// In en, this message translates to:
  /// **'Verification email sent.'**
  String get verifyEmailSent;

  /// No description provided for @verifyEmailNotYet.
  ///
  /// In en, this message translates to:
  /// **'Not verified yet. Open the link in the email first.'**
  String get verifyEmailNotYet;

  /// No description provided for @completeProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Your profile'**
  String get completeProfileTitle;

  /// No description provided for @completeProfileBody.
  ///
  /// In en, this message translates to:
  /// **'A few details so people know who they deal with. Your email and phone stay private.'**
  String get completeProfileBody;

  /// No description provided for @completeProfileSubmit.
  ///
  /// In en, this message translates to:
  /// **'Save and continue'**
  String get completeProfileSubmit;

  /// No description provided for @profileNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get profileNameLabel;

  /// No description provided for @profileNameHelper.
  ///
  /// In en, this message translates to:
  /// **'Shown to other users.'**
  String get profileNameHelper;

  /// No description provided for @profileNameTooShort.
  ///
  /// In en, this message translates to:
  /// **'Too short'**
  String get profileNameTooShort;

  /// No description provided for @profileNoContactInfo.
  ///
  /// In en, this message translates to:
  /// **'Do not add phone numbers or emails here. They stay private.'**
  String get profileNoContactInfo;

  /// No description provided for @profileCityLabel.
  ///
  /// In en, this message translates to:
  /// **'City / area'**
  String get profileCityLabel;

  /// No description provided for @profileCountry.
  ///
  /// In en, this message translates to:
  /// **'Country: Qatar'**
  String get profileCountry;

  /// No description provided for @profileBioLabel.
  ///
  /// In en, this message translates to:
  /// **'Short bio (optional)'**
  String get profileBioLabel;

  /// No description provided for @profileBioHelper.
  ///
  /// In en, this message translates to:
  /// **'For example: I drive to Lusail every Friday.'**
  String get profileBioHelper;

  /// No description provided for @profileAgeConfirm.
  ///
  /// In en, this message translates to:
  /// **'I am 18 years old or older.'**
  String get profileAgeConfirm;

  /// No description provided for @profileAgeRequired.
  ///
  /// In en, this message translates to:
  /// **'You must be 18 or older to use Bilmarra.'**
  String get profileAgeRequired;

  /// No description provided for @profilePoliciesConfirm.
  ///
  /// In en, this message translates to:
  /// **'I accept the Terms of Service, Privacy Policy and Community Guidelines.'**
  String get profilePoliciesConfirm;

  /// No description provided for @profilePoliciesRequired.
  ///
  /// In en, this message translates to:
  /// **'Please accept to continue.'**
  String get profilePoliciesRequired;

  /// No description provided for @policyTitle.
  ///
  /// In en, this message translates to:
  /// **'{type, select, terms{Terms of Service} privacy{Privacy Policy} guidelines{Community Guidelines} other{Policy}}'**
  String policyTitle(String type);

  /// No description provided for @policyDraftBanner.
  ///
  /// In en, this message translates to:
  /// **'DRAFT for testing. A lawyer must review this text before launch.'**
  String get policyDraftBanner;

  /// No description provided for @policyBody.
  ///
  /// In en, this message translates to:
  /// **'{type, select, terms{Bilmarra connects people who are already going somewhere with people who need something brought. Bilmarra does not handle payments. The item price, the fee and how to pay are agreed privately between users, and Bilmarra is not a party to that agreement. You must be 18 or older. Do not request or carry prohibited items. Meet in public places, keep receipts, and agree before buying. We may suspend accounts that break these terms.} privacy{We collect your name, email, phone number, city, profile photo and the content you add. Your email and phone number are private: other users never see them, unless you choose to share your number in an order chat. We do not show your live location. Photos are cleaned of location data before upload. You can delete your account at any time in Account and security; this deletes your profile, private details, saved addresses and photo. Chats and item details are deleted 6 months after an order ends, trips and orders after 24 months, and reports with their proof (this can include a name, a text or a photo) 12 months after our decision, also after you delete your account. If a report or problem is open, we keep what it needs until it is decided. Questions to our team are deleted after 12 months. If an account was suspended when it is deleted, we keep a coded form of its phone number, email and sign-in for 12 months, so that the person cannot simply come back. The history of suspensions stays 12 months after the account is deleted. Internal logs with account numbers stay up to 24 months. Stars you gave stay without your name.} guidelines{Be honest and respectful. Describe items truthfully. No illegal, dangerous, counterfeit or restricted items. No contact details in public profiles or trip notes. Meet in public places. Report anything suspicious. Repeated or serious breaches lead to suspension.} other{}}'**
  String policyBody(String type);

  /// No description provided for @profileGuestBody.
  ///
  /// In en, this message translates to:
  /// **'Sign in to post trips, request items and see your orders.'**
  String get profileGuestBody;

  /// No description provided for @profileFinishTitle.
  ///
  /// In en, this message translates to:
  /// **'Finish your profile'**
  String get profileFinishTitle;

  /// No description provided for @profileFinishBody.
  ///
  /// In en, this message translates to:
  /// **'Add your name and area to post trips, send requests and chat.'**
  String get profileFinishBody;

  /// No description provided for @profileFinishButton.
  ///
  /// In en, this message translates to:
  /// **'Finish profile'**
  String get profileFinishButton;

  /// No description provided for @profileEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get profileEdit;

  /// No description provided for @viewModeTitle.
  ///
  /// In en, this message translates to:
  /// **'I am using Bilmarra as'**
  String get viewModeTitle;

  /// No description provided for @viewModeCustomer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get viewModeCustomer;

  /// No description provided for @viewModeTraveler.
  ///
  /// In en, this message translates to:
  /// **'Traveler'**
  String get viewModeTraveler;

  /// No description provided for @viewModeHelp.
  ///
  /// In en, this message translates to:
  /// **'One account does both. Switch any time.'**
  String get viewModeHelp;

  /// No description provided for @photoChange.
  ///
  /// In en, this message translates to:
  /// **'Change photo'**
  String get photoChange;

  /// No description provided for @photoFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get photoFromGallery;

  /// No description provided for @photoFromCamera.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get photoFromCamera;

  /// No description provided for @photoRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get photoRemove;

  /// No description provided for @photoInvalid.
  ///
  /// In en, this message translates to:
  /// **'This photo cannot be used. Try another one.'**
  String get photoInvalid;

  /// No description provided for @photoPickFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open your photos or camera. Check the app\'s permissions in Settings.'**
  String get photoPickFailed;

  /// No description provided for @photoPrivacyNote.
  ///
  /// In en, this message translates to:
  /// **'Location data is removed from photos before upload.'**
  String get photoPrivacyNote;

  /// No description provided for @addressesTitle.
  ///
  /// In en, this message translates to:
  /// **'Saved addresses'**
  String get addressesTitle;

  /// No description provided for @addressesAdd.
  ///
  /// In en, this message translates to:
  /// **'Add address'**
  String get addressesAdd;

  /// No description provided for @addressesEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit address'**
  String get addressesEdit;

  /// No description provided for @addressesFull.
  ///
  /// In en, this message translates to:
  /// **'You have {max} saved addresses, the limit. Delete one to add another.'**
  String addressesFull(int max);

  /// No description provided for @addressesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No saved addresses'**
  String get addressesEmptyTitle;

  /// No description provided for @addressesEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Save places you often get items delivered to.'**
  String get addressesEmptyBody;

  /// No description provided for @addressesPrivacyNote.
  ///
  /// In en, this message translates to:
  /// **'Only you can see your saved addresses.'**
  String get addressesPrivacyNote;

  /// No description provided for @addressesDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete address?'**
  String get addressesDeleteTitle;

  /// No description provided for @addressesDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'\"{label}\" will be removed.'**
  String addressesDeleteBody(String label);

  /// No description provided for @addressLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get addressLabel;

  /// No description provided for @addressLabelHint.
  ///
  /// In en, this message translates to:
  /// **'For example: Home, Work'**
  String get addressLabelHint;

  /// No description provided for @addressArea.
  ///
  /// In en, this message translates to:
  /// **'Area'**
  String get addressArea;

  /// No description provided for @addressDetails.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get addressDetails;

  /// No description provided for @addressDetailsHint.
  ///
  /// In en, this message translates to:
  /// **'For example: near the main gate'**
  String get addressDetailsHint;

  /// No description provided for @areaName.
  ///
  /// In en, this message translates to:
  /// **'{area, select, doha{Doha} al_rayyan{Al Rayyan} al_wakrah{Al Wakrah} al_khor{Al Khor} al_shamal{Al Shamal} umm_salal{Umm Salal} al_daayen{Al Daayen} al_shahaniya{Al Shahaniya} other{Qatar}}'**
  String areaName(String area);

  /// No description provided for @accountTitle.
  ///
  /// In en, this message translates to:
  /// **'Account and security'**
  String get accountTitle;

  /// No description provided for @accountPrivateNote.
  ///
  /// In en, this message translates to:
  /// **'Your email and phone number are private. Other users never see them.'**
  String get accountPrivateNote;

  /// No description provided for @accountNotAdded.
  ///
  /// In en, this message translates to:
  /// **'Not added'**
  String get accountNotAdded;

  /// No description provided for @accountVerified.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get accountVerified;

  /// No description provided for @accountNotVerified.
  ///
  /// In en, this message translates to:
  /// **'Not verified'**
  String get accountNotVerified;

  /// No description provided for @accountVerify.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get accountVerify;

  /// No description provided for @emailAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add email'**
  String get emailAddTitle;

  /// No description provided for @passwordChangeTitle.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get passwordChangeTitle;

  /// No description provided for @passwordCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get passwordCurrent;

  /// No description provided for @passwordNew.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get passwordNew;

  /// No description provided for @passwordChanged.
  ///
  /// In en, this message translates to:
  /// **'Password changed.'**
  String get passwordChanged;

  /// No description provided for @verificationLevel1Help.
  ///
  /// In en, this message translates to:
  /// **'Level 1 needs a verified email and a verified mobile number.'**
  String get verificationLevel1Help;

  /// No description provided for @verificationStepEmail.
  ///
  /// In en, this message translates to:
  /// **'Email verified'**
  String get verificationStepEmail;

  /// No description provided for @verificationStepPhone.
  ///
  /// In en, this message translates to:
  /// **'Mobile number verified'**
  String get verificationStepPhone;

  /// No description provided for @verificationCheckAgain.
  ///
  /// In en, this message translates to:
  /// **'Update my level'**
  String get verificationCheckAgain;

  /// No description provided for @deleteAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteAccountTitle;

  /// No description provided for @deleteAccountBody.
  ///
  /// In en, this message translates to:
  /// **'Deletes your profile, private details, saved addresses and photo. This cannot be undone.'**
  String get deleteAccountBody;

  /// No description provided for @deleteAccountButton.
  ///
  /// In en, this message translates to:
  /// **'Delete my account'**
  String get deleteAccountButton;

  /// No description provided for @deleteAccountConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get deleteAccountConfirmTitle;

  /// No description provided for @deleteAccountConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Your profile, private details, saved addresses and photo are deleted for good. Some records, such as old orders, reports and their proof, stay for a limited time. If your account is suspended, your phone number, email and sign-in stay blocked for 12 months. The Privacy Policy explains it.'**
  String get deleteAccountConfirmBody;

  /// No description provided for @deleteAccountUnderstand.
  ///
  /// In en, this message translates to:
  /// **'I understand this cannot be undone.'**
  String get deleteAccountUnderstand;

  /// No description provided for @deleteAccountWorking.
  ///
  /// In en, this message translates to:
  /// **'Deleting your account…'**
  String get deleteAccountWorking;

  /// No description provided for @deleteAccountDone.
  ///
  /// In en, this message translates to:
  /// **'Your account was deleted.'**
  String get deleteAccountDone;

  /// No description provided for @deleteAccountSignInAgainTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in again'**
  String get deleteAccountSignInAgainTitle;

  /// No description provided for @deleteAccountSignInAgainBody.
  ///
  /// In en, this message translates to:
  /// **'For your safety, sign in again, then delete your account.'**
  String get deleteAccountSignInAgainBody;

  /// No description provided for @yourDataTitle.
  ///
  /// In en, this message translates to:
  /// **'Your data'**
  String get yourDataTitle;

  /// No description provided for @yourDataIntro.
  ///
  /// In en, this message translates to:
  /// **'What we keep, for how long, and what you can do.'**
  String get yourDataIntro;

  /// No description provided for @yourDataKeepTitle.
  ///
  /// In en, this message translates to:
  /// **'How long we keep it'**
  String get yourDataKeepTitle;

  /// No description provided for @yourDataChats.
  ///
  /// In en, this message translates to:
  /// **'Chats and item details'**
  String get yourDataChats;

  /// No description provided for @yourDataChatsBody.
  ///
  /// In en, this message translates to:
  /// **'Deleted 6 months after the order or request ends. The item name, the fee and the status stay longer.'**
  String get yourDataChatsBody;

  /// No description provided for @yourDataOrders.
  ///
  /// In en, this message translates to:
  /// **'Trips and orders'**
  String get yourDataOrders;

  /// No description provided for @yourDataOrdersBody.
  ///
  /// In en, this message translates to:
  /// **'Deleted 24 months after they end.'**
  String get yourDataOrdersBody;

  /// No description provided for @yourDataReports.
  ///
  /// In en, this message translates to:
  /// **'Reports and problems'**
  String get yourDataReports;

  /// No description provided for @yourDataReportsBody.
  ///
  /// In en, this message translates to:
  /// **'Deleted 12 months after our decision, with their proof.'**
  String get yourDataReportsBody;

  /// No description provided for @yourDataHelp.
  ///
  /// In en, this message translates to:
  /// **'Your questions to our team'**
  String get yourDataHelp;

  /// No description provided for @yourDataHelpBody.
  ///
  /// In en, this message translates to:
  /// **'Deleted 12 months after the question is closed.'**
  String get yourDataHelpBody;

  /// No description provided for @yourDataAccount.
  ///
  /// In en, this message translates to:
  /// **'Profile, reviews, addresses, favorites'**
  String get yourDataAccount;

  /// No description provided for @yourDataAccountBody.
  ///
  /// In en, this message translates to:
  /// **'Kept until you delete your account. Stars you gave stay without your name.'**
  String get yourDataAccountBody;

  /// No description provided for @yourDataOpenNote.
  ///
  /// In en, this message translates to:
  /// **'If a report or problem is open, we keep what it needs until it is decided. Reports and problems stay 12 months after the decision, even if you delete your account. The history of suspensions stays 12 months after you delete your account, and internal logs up to 24 months.'**
  String get yourDataOpenNote;

  /// No description provided for @yourDataSafetyTitle.
  ///
  /// In en, this message translates to:
  /// **'Safety checks'**
  String get yourDataSafetyTitle;

  /// No description provided for @yourDataSafetyBody.
  ///
  /// In en, this message translates to:
  /// **'To keep people safe, we count some things, for example reports, blocks, cancelled orders and refused texts. If something looks unusual, a person from our team looks at it. We delete these counts 30 days after the last use. The app never suspends anyone by itself.'**
  String get yourDataSafetyBody;

  /// No description provided for @yourDataChoicesTitle.
  ///
  /// In en, this message translates to:
  /// **'What you can do'**
  String get yourDataChoicesTitle;

  /// No description provided for @yourDataPrivateNote.
  ///
  /// In en, this message translates to:
  /// **'Your email and phone number are private. Other people see your number only if you share it in an order chat.'**
  String get yourDataPrivateNote;

  /// No description provided for @chatRemovedTitle.
  ///
  /// In en, this message translates to:
  /// **'Messages deleted'**
  String get chatRemovedTitle;

  /// No description provided for @chatRemovedBody.
  ///
  /// In en, this message translates to:
  /// **'We delete chats 6 months after an order or request ends.'**
  String get chatRemovedBody;

  /// No description provided for @askToBring.
  ///
  /// In en, this message translates to:
  /// **'Ask Them to Bring It'**
  String get askToBring;

  /// No description provided for @availabilityAccepting.
  ///
  /// In en, this message translates to:
  /// **'Accepting requests'**
  String get availabilityAccepting;

  /// No description provided for @availabilityClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get availabilityClosed;

  /// No description provided for @availabilityFull.
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get availabilityFull;

  /// No description provided for @clearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get clearAll;

  /// No description provided for @clearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get clearFilters;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @detailsCapacity.
  ///
  /// In en, this message translates to:
  /// **'What they can carry'**
  String get detailsCapacity;

  /// No description provided for @detailsDelivery.
  ///
  /// In en, this message translates to:
  /// **'Delivery'**
  String get detailsDelivery;

  /// No description provided for @detailsFee.
  ///
  /// In en, this message translates to:
  /// **'Service fee'**
  String get detailsFee;

  /// No description provided for @detailsFeeNote.
  ///
  /// In en, this message translates to:
  /// **'Information only. You agree the fee and how to pay with the traveler. The app does not handle money.'**
  String get detailsFeeNote;

  /// No description provided for @detailsLocationPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Only the approximate area is shown. The traveler\'s exact location is never shared.'**
  String get detailsLocationPrivacy;

  /// No description provided for @detailsNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get detailsNotes;

  /// No description provided for @detailsTimesRoundedNote.
  ///
  /// In en, this message translates to:
  /// **'Times are rounded to the hour. Sign in to see the exact times.'**
  String get detailsTimesRoundedNote;

  /// No description provided for @detailsTraveler.
  ///
  /// In en, this message translates to:
  /// **'Traveler'**
  String get detailsTraveler;

  /// No description provided for @detailsTripClosed.
  ///
  /// In en, this message translates to:
  /// **'This trip is closed'**
  String get detailsTripClosed;

  /// No description provided for @detailsTripFull.
  ///
  /// In en, this message translates to:
  /// **'This trip is full'**
  String get detailsTripFull;

  /// No description provided for @detailsWhen.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get detailsWhen;

  /// No description provided for @detailsWhere.
  ///
  /// In en, this message translates to:
  /// **'Where'**
  String get detailsWhere;

  /// No description provided for @detailsYourTrip.
  ///
  /// In en, this message translates to:
  /// **'This is your trip'**
  String get detailsYourTrip;

  /// No description provided for @favoritesDestinations.
  ///
  /// In en, this message translates to:
  /// **'Places'**
  String get favoritesDestinations;

  /// No description provided for @favoritesLimit.
  ///
  /// In en, this message translates to:
  /// **'You can save up to 100 favorites. Remove one first.'**
  String get favoritesLimit;

  /// No description provided for @favoritesNoDestinations.
  ///
  /// In en, this message translates to:
  /// **'No saved places yet.'**
  String get favoritesNoDestinations;

  /// No description provided for @favoritesNoDestinationsHint.
  ///
  /// In en, this message translates to:
  /// **'Save a place from a trip page to find its trips quickly.'**
  String get favoritesNoDestinationsHint;

  /// No description provided for @favoritesNoTravelers.
  ///
  /// In en, this message translates to:
  /// **'You are not following anyone yet.'**
  String get favoritesNoTravelers;

  /// No description provided for @favoritesNoTravelersHint.
  ///
  /// In en, this message translates to:
  /// **'Follow travelers you trust from their trip or profile.'**
  String get favoritesNoTravelersHint;

  /// No description provided for @favoritesSeeTrips.
  ///
  /// In en, this message translates to:
  /// **'See trips to this place'**
  String get favoritesSeeTrips;

  /// No description provided for @favoritesTitle.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favoritesTitle;

  /// No description provided for @favoritesTravelers.
  ///
  /// In en, this message translates to:
  /// **'Travelers'**
  String get favoritesTravelers;

  /// No description provided for @filterAcceptingOnly.
  ///
  /// In en, this message translates to:
  /// **'Only trips accepting requests'**
  String get filterAcceptingOnly;

  /// No description provided for @filterAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Afternoon'**
  String get filterAfternoon;

  /// No description provided for @filterAny.
  ///
  /// In en, this message translates to:
  /// **'Any'**
  String get filterAny;

  /// No description provided for @filterAnyArea.
  ///
  /// In en, this message translates to:
  /// **'Any area'**
  String get filterAnyArea;

  /// No description provided for @filterApply.
  ///
  /// In en, this message translates to:
  /// **'Show results'**
  String get filterApply;

  /// No description provided for @filterCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get filterCategory;

  /// No description provided for @filterDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get filterDay;

  /// No description provided for @filterEvening.
  ///
  /// In en, this message translates to:
  /// **'Evening'**
  String get filterEvening;

  /// No description provided for @filterFee.
  ///
  /// In en, this message translates to:
  /// **'Service fee (QAR)'**
  String get filterFee;

  /// No description provided for @filterFeeHint.
  ///
  /// In en, this message translates to:
  /// **'The lowest fee each traveler expects. Information only.'**
  String get filterFeeHint;

  /// No description provided for @filterFeeMax.
  ///
  /// In en, this message translates to:
  /// **'Up to'**
  String get filterFeeMax;

  /// No description provided for @filterFeeMin.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get filterFeeMin;

  /// No description provided for @filterFeeOrder.
  ///
  /// In en, this message translates to:
  /// **'Must be more than \"From\".'**
  String get filterFeeOrder;

  /// No description provided for @filterMorning.
  ///
  /// In en, this message translates to:
  /// **'Morning'**
  String get filterMorning;

  /// No description provided for @filterNight.
  ///
  /// In en, this message translates to:
  /// **'Night'**
  String get filterNight;

  /// No description provided for @filterRating.
  ///
  /// In en, this message translates to:
  /// **'Traveler rating'**
  String get filterRating;

  /// No description provided for @filterRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove filter'**
  String get filterRemove;

  /// No description provided for @filterReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get filterReset;

  /// No description provided for @filterStartArea.
  ///
  /// In en, this message translates to:
  /// **'Starting area'**
  String get filterStartArea;

  /// No description provided for @filterTimeOfDay.
  ///
  /// In en, this message translates to:
  /// **'Time of day'**
  String get filterTimeOfDay;

  /// No description provided for @filterTitle.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get filterTitle;

  /// No description provided for @filterToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get filterToday;

  /// No description provided for @filterTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get filterTomorrow;

  /// No description provided for @filterVerifiedOnly.
  ///
  /// In en, this message translates to:
  /// **'Verified travelers only'**
  String get filterVerifiedOnly;

  /// No description provided for @followTraveler.
  ///
  /// In en, this message translates to:
  /// **'Follow'**
  String get followTraveler;

  /// No description provided for @homeAreaHint.
  ///
  /// In en, this message translates to:
  /// **'Used for \"near you\" and distances. We do not use your GPS location.'**
  String get homeAreaHint;

  /// No description provided for @homeAreaTitle.
  ///
  /// In en, this message translates to:
  /// **'Your area'**
  String get homeAreaTitle;

  /// No description provided for @loadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get loadMore;

  /// No description provided for @loadMoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load more trips.'**
  String get loadMoreFailed;

  /// No description provided for @mapNoPlaces.
  ///
  /// In en, this message translates to:
  /// **'No trips to show on the map.'**
  String get mapNoPlaces;

  /// No description provided for @mapSimpleNote.
  ///
  /// In en, this message translates to:
  /// **'Simple map. Pins show public places with trips, not people.'**
  String get mapSimpleNote;

  /// No description provided for @mapTapPin.
  ///
  /// In en, this message translates to:
  /// **'Tap a pin to see its trips.'**
  String get mapTapPin;

  /// No description provided for @moreOptions.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get moreOptions;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @reportAlready.
  ///
  /// In en, this message translates to:
  /// **'You already reported this trip. Thank you.'**
  String get reportAlready;

  /// No description provided for @reportAlreadyThis.
  ///
  /// In en, this message translates to:
  /// **'You already reported this. Thank you.'**
  String get reportAlreadyThis;

  /// No description provided for @reportChooseReason.
  ///
  /// In en, this message translates to:
  /// **'Choose a reason.'**
  String get reportChooseReason;

  /// No description provided for @reportNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'More details (optional)'**
  String get reportNoteLabel;

  /// No description provided for @reportReasonContact.
  ///
  /// In en, this message translates to:
  /// **'Shares phone or contact details'**
  String get reportReasonContact;

  /// No description provided for @reportReasonOffensive.
  ///
  /// In en, this message translates to:
  /// **'Offensive or abusive'**
  String get reportReasonOffensive;

  /// No description provided for @reportReasonOther.
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get reportReasonOther;

  /// No description provided for @reportReasonProhibited.
  ///
  /// In en, this message translates to:
  /// **'Prohibited or illegal items'**
  String get reportReasonProhibited;

  /// No description provided for @reportReasonScam.
  ///
  /// In en, this message translates to:
  /// **'Looks like a scam'**
  String get reportReasonScam;

  /// No description provided for @reportSend.
  ///
  /// In en, this message translates to:
  /// **'Send report'**
  String get reportSend;

  /// No description provided for @reportSent.
  ///
  /// In en, this message translates to:
  /// **'Report sent. Our team will review it.'**
  String get reportSent;

  /// No description provided for @reportTrip.
  ///
  /// In en, this message translates to:
  /// **'Report trip'**
  String get reportTrip;

  /// No description provided for @reportTripBody.
  ///
  /// In en, this message translates to:
  /// **'Tell us what is wrong. The traveler will not see who reported.'**
  String get reportTripBody;

  /// No description provided for @reportTripTitle.
  ///
  /// In en, this message translates to:
  /// **'Report this trip'**
  String get reportTripTitle;

  /// No description provided for @saveDestination.
  ///
  /// In en, this message translates to:
  /// **'Save place'**
  String get saveDestination;

  /// No description provided for @searchClearRecent.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get searchClearRecent;

  /// No description provided for @searchClearText.
  ///
  /// In en, this message translates to:
  /// **'Clear text'**
  String get searchClearText;

  /// No description provided for @searchNoPlaces.
  ///
  /// In en, this message translates to:
  /// **'No matching places'**
  String get searchNoPlaces;

  /// No description provided for @searchNoPlacesHint.
  ///
  /// In en, this message translates to:
  /// **'Try another spelling, or search the place in English or Arabic.'**
  String get searchNoPlacesHint;

  /// No description provided for @searchNoResults.
  ///
  /// In en, this message translates to:
  /// **'No trips match'**
  String get searchNoResults;

  /// No description provided for @searchNoResultsHint.
  ///
  /// In en, this message translates to:
  /// **'Try fewer filters or another place.'**
  String get searchNoResultsHint;

  /// No description provided for @searchNoneYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing in the first trips'**
  String get searchNoneYet;

  /// No description provided for @searchNoneYetHint.
  ///
  /// In en, this message translates to:
  /// **'There are more trips. Tap Load more, or try fewer filters.'**
  String get searchNoneYetHint;

  /// No description provided for @searchNoneYetSortHint.
  ///
  /// In en, this message translates to:
  /// **'We looked at the first trips only. Try fewer filters, or sort by Ending soonest.'**
  String get searchNoneYetSortHint;

  /// No description provided for @searchPlaces.
  ///
  /// In en, this message translates to:
  /// **'Places'**
  String get searchPlaces;

  /// No description provided for @searchRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent searches'**
  String get searchRecent;

  /// No description provided for @searchRecentPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Kept on this phone only.'**
  String get searchRecentPrivacy;

  /// No description provided for @searchRemoveRecent.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get searchRemoveRecent;

  /// No description provided for @searchTitle.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchTitle;

  /// No description provided for @sectionForYou.
  ///
  /// In en, this message translates to:
  /// **'For You'**
  String get sectionForYou;

  /// No description provided for @sectionForYouHint.
  ///
  /// In en, this message translates to:
  /// **'Based on your saved places, followed travelers and searches.'**
  String get sectionForYouHint;

  /// No description provided for @sortEndingSoonest.
  ///
  /// In en, this message translates to:
  /// **'Ending soonest'**
  String get sortEndingSoonest;

  /// No description provided for @sortEndingSoonestNote.
  ///
  /// In en, this message translates to:
  /// **'Sorted by expected return time.'**
  String get sortEndingSoonestNote;

  /// No description provided for @sortHighestRating.
  ///
  /// In en, this message translates to:
  /// **'Highest rating'**
  String get sortHighestRating;

  /// No description provided for @sortLowestFee.
  ///
  /// In en, this message translates to:
  /// **'Lowest fee'**
  String get sortLowestFee;

  /// No description provided for @sortNearest.
  ///
  /// In en, this message translates to:
  /// **'Nearest'**
  String get sortNearest;

  /// No description provided for @sortNewest.
  ///
  /// In en, this message translates to:
  /// **'Newest'**
  String get sortNewest;

  /// No description provided for @sortTitle.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get sortTitle;

  /// No description provided for @travelerNoTrips.
  ///
  /// In en, this message translates to:
  /// **'No upcoming trips.'**
  String get travelerNoTrips;

  /// No description provided for @travelerNotFound.
  ///
  /// In en, this message translates to:
  /// **'This profile is not available.'**
  String get travelerNotFound;

  /// No description provided for @travelerProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get travelerProfileTitle;

  /// No description provided for @travelerUpcomingTrips.
  ///
  /// In en, this message translates to:
  /// **'Upcoming trips'**
  String get travelerUpcomingTrips;

  /// No description provided for @tripDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Trip details'**
  String get tripDetailsTitle;

  /// No description provided for @tripNotFound.
  ///
  /// In en, this message translates to:
  /// **'This trip is not available.'**
  String get tripNotFound;

  /// No description provided for @tripNotFoundHint.
  ///
  /// In en, this message translates to:
  /// **'It may have ended or been removed.'**
  String get tripNotFoundHint;

  /// No description provided for @unfollowTraveler.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get unfollowTraveler;

  /// No description provided for @unsaveDestination.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get unsaveDestination;

  /// No description provided for @viewList.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get viewList;

  /// No description provided for @viewMap.
  ///
  /// In en, this message translates to:
  /// **'Map'**
  String get viewMap;

  /// No description provided for @filterFeeChip.
  ///
  /// In en, this message translates to:
  /// **'Fee {min} to {max}'**
  String filterFeeChip(String min, String max);

  /// No description provided for @filterFeeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter 0 to {max}.'**
  String filterFeeInvalid(int max);

  /// No description provided for @filterRatingAtLeast.
  ///
  /// In en, this message translates to:
  /// **'{rating}+ stars'**
  String filterRatingAtLeast(int rating);

  /// No description provided for @filterTitleCount.
  ///
  /// In en, this message translates to:
  /// **'Filters ({count})'**
  String filterTitleCount(int count);

  /// No description provided for @homeAreaChangeLabel.
  ///
  /// In en, this message translates to:
  /// **'Your area: {area}. Change'**
  String homeAreaChangeLabel(String area);

  /// No description provided for @mapPinLabel.
  ///
  /// In en, this message translates to:
  /// **'{place}, {count, plural, =1{1 trip} other{{count} trips}}'**
  String mapPinLabel(String place, int count);

  /// No description provided for @mapTripsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 trip} other{{count} trips}}'**
  String mapTripsCount(int count);

  /// No description provided for @ratingWithCount.
  ///
  /// In en, this message translates to:
  /// **'Rating {rating} ({count, plural, =1{from 1 person} other{from {count} people}})'**
  String ratingWithCount(String rating, int count);

  /// No description provided for @searchNoPlaceTrips.
  ///
  /// In en, this message translates to:
  /// **'No place matches \"{query}\"'**
  String searchNoPlaceTrips(String query);

  /// No description provided for @sortBy.
  ///
  /// In en, this message translates to:
  /// **'Sort: {sort}'**
  String sortBy(String sort);

  /// No description provided for @sortWindowNote.
  ///
  /// In en, this message translates to:
  /// **'Sorted from the first {count} trips. Use filters to narrow the list.'**
  String sortWindowNote(int count);

  /// No description provided for @timeAbout.
  ///
  /// In en, this message translates to:
  /// **'about {time}'**
  String timeAbout(String time);

  /// No description provided for @tripFromArea.
  ///
  /// In en, this message translates to:
  /// **'From {area}'**
  String tripFromArea(String area);

  /// No description provided for @searchPlacesCappedNote.
  ///
  /// In en, this message translates to:
  /// **'Showing trips for the first {count} matching places. Type more to narrow it down.'**
  String searchPlacesCappedNote(int count);

  /// No description provided for @joinDot.
  ///
  /// In en, this message translates to:
  /// **'{first} · {second}'**
  String joinDot(String first, String second);

  /// No description provided for @unfollowAction.
  ///
  /// In en, this message translates to:
  /// **'Unfollow'**
  String get unfollowAction;

  /// No description provided for @unsaveAction.
  ///
  /// In en, this message translates to:
  /// **'Remove from saved'**
  String get unsaveAction;

  /// No description provided for @placesLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load places.'**
  String get placesLoadFailed;

  /// No description provided for @refreshFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not refresh. Showing the last list.'**
  String get refreshFailed;

  /// No description provided for @placeNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'This place is not available.'**
  String get placeNotAvailable;

  /// No description provided for @errorDepartureTooFar.
  ///
  /// In en, this message translates to:
  /// **'Choose a time within the next {days} days.'**
  String errorDepartureTooFar(int days);

  /// No description provided for @errorTripTooLong.
  ///
  /// In en, this message translates to:
  /// **'The return must be within {days} days of leaving.'**
  String errorTripTooLong(int days);

  /// No description provided for @wizardEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit trip'**
  String get wizardEditTitle;

  /// No description provided for @wizardSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get wizardSaveChanges;

  /// No description provided for @tripUpdated.
  ///
  /// In en, this message translates to:
  /// **'Trip updated.'**
  String get tripUpdated;

  /// No description provided for @draftResumeTitle.
  ///
  /// In en, this message translates to:
  /// **'Continue your trip?'**
  String get draftResumeTitle;

  /// No description provided for @draftResumeBody.
  ///
  /// In en, this message translates to:
  /// **'You have an unfinished trip saved on this phone.'**
  String get draftResumeBody;

  /// No description provided for @draftResumeContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get draftResumeContinue;

  /// No description provided for @draftResumeStartOver.
  ///
  /// In en, this message translates to:
  /// **'Start again'**
  String get draftResumeStartOver;

  /// No description provided for @phoneNeededTitle.
  ///
  /// In en, this message translates to:
  /// **'Add your phone number first'**
  String get phoneNeededTitle;

  /// No description provided for @phoneNeededBody.
  ///
  /// In en, this message translates to:
  /// **'To post a trip, your account needs a phone number. Nobody sees it unless you choose to share it in an order chat.'**
  String get phoneNeededBody;

  /// No description provided for @phoneNeededAction.
  ///
  /// In en, this message translates to:
  /// **'Add phone number'**
  String get phoneNeededAction;

  /// No description provided for @myTripsTitle.
  ///
  /// In en, this message translates to:
  /// **'My trips'**
  String get myTripsTitle;

  /// No description provided for @myTripsOpen.
  ///
  /// In en, this message translates to:
  /// **'Open trips'**
  String get myTripsOpen;

  /// No description provided for @myTripsPast.
  ///
  /// In en, this message translates to:
  /// **'Past trips'**
  String get myTripsPast;

  /// No description provided for @myTripsEmpty.
  ///
  /// In en, this message translates to:
  /// **'You have not posted a trip yet.'**
  String get myTripsEmpty;

  /// No description provided for @myTripsOpenCount.
  ///
  /// In en, this message translates to:
  /// **'Open trips: {count} of {max}'**
  String myTripsOpenCount(int count, int max);

  /// No description provided for @myTripsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load your trips.'**
  String get myTripsLoadFailed;

  /// No description provided for @tripStatusDraft.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get tripStatusDraft;

  /// No description provided for @tripStatusPublished.
  ///
  /// In en, this message translates to:
  /// **'Published'**
  String get tripStatusPublished;

  /// No description provided for @tripStatusActive.
  ///
  /// In en, this message translates to:
  /// **'On the way'**
  String get tripStatusActive;

  /// No description provided for @tripStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get tripStatusCompleted;

  /// No description provided for @tripStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get tripStatusCancelled;

  /// No description provided for @tripStatusExpired.
  ///
  /// In en, this message translates to:
  /// **'Ended'**
  String get tripStatusExpired;

  /// No description provided for @tripEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit trip'**
  String get tripEdit;

  /// No description provided for @tripCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel trip'**
  String get tripCancel;

  /// No description provided for @tripCancelConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel this trip?'**
  String get tripCancelConfirmTitle;

  /// No description provided for @tripCancelConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'It will be removed from search. You cannot undo this.'**
  String get tripCancelConfirmBody;

  /// No description provided for @tripCancelKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep trip'**
  String get tripCancelKeep;

  /// No description provided for @tripCancelled.
  ///
  /// In en, this message translates to:
  /// **'Trip cancelled.'**
  String get tripCancelled;

  /// Dismiss button of a confirm dialog that does nothing.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notNow;

  /// No description provided for @tripMarkDone.
  ///
  /// In en, this message translates to:
  /// **'Mark as done'**
  String get tripMarkDone;

  /// No description provided for @tripMarkDoneConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Mark this trip as done?'**
  String get tripMarkDoneConfirmTitle;

  /// No description provided for @tripMarkDoneConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'It will be removed from search.'**
  String get tripMarkDoneConfirmBody;

  /// No description provided for @tripMarkedDone.
  ///
  /// In en, this message translates to:
  /// **'Trip marked as done.'**
  String get tripMarkedDone;

  /// No description provided for @tripActionPhoneRequired.
  ///
  /// In en, this message translates to:
  /// **'Add a phone number to your account first.'**
  String get tripActionPhoneRequired;

  /// No description provided for @tripActionOpenLimit.
  ///
  /// In en, this message translates to:
  /// **'You already have {max} open trips. Cancel or finish one first.'**
  String tripActionOpenLimit(int max);

  /// No description provided for @tripActionRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Please wait a while and try again.'**
  String get tripActionRateLimited;

  /// No description provided for @tripActionNotEditable.
  ///
  /// In en, this message translates to:
  /// **'This trip can no longer be changed.'**
  String get tripActionNotEditable;

  /// No description provided for @tripActionHasCommitments.
  ///
  /// In en, this message translates to:
  /// **'This trip has accepted requests, so it cannot be changed.'**
  String get tripActionHasCommitments;

  /// No description provided for @tripActionHasPurchasedOrders.
  ///
  /// In en, this message translates to:
  /// **'You already bought an item for this trip. Finish your orders first.'**
  String get tripActionHasPurchasedOrders;

  /// No description provided for @tripActionNotAllowedNow.
  ///
  /// In en, this message translates to:
  /// **'This cannot be done for this trip right now.'**
  String get tripActionNotAllowedNow;

  /// No description provided for @tripActionContactInfo.
  ///
  /// In en, this message translates to:
  /// **'Notes cannot include phone numbers, emails, links or social media names.'**
  String get tripActionContactInfo;

  /// No description provided for @tripActionPlaceNotFound.
  ///
  /// In en, this message translates to:
  /// **'This place is no longer in the list. Choose another place.'**
  String get tripActionPlaceNotFound;

  /// No description provided for @tripActionInvalid.
  ///
  /// In en, this message translates to:
  /// **'Some details are not valid. Please check them.'**
  String get tripActionInvalid;

  /// No description provided for @tripActionInternational.
  ///
  /// In en, this message translates to:
  /// **'Trips outside Qatar are not available yet.'**
  String get tripActionInternational;

  /// No description provided for @tripActionNotFound.
  ///
  /// In en, this message translates to:
  /// **'Trip not found.'**
  String get tripActionNotFound;

  /// No description provided for @tripActionSuspended.
  ///
  /// In en, this message translates to:
  /// **'Your account is suspended.'**
  String get tripActionSuspended;

  /// No description provided for @tripActionSignIn.
  ///
  /// In en, this message translates to:
  /// **'Please sign in again.'**
  String get tripActionSignIn;

  /// No description provided for @tripActionNetwork.
  ///
  /// In en, this message translates to:
  /// **'No connection. Check your internet and try again.'**
  String get tripActionNetwork;

  /// No description provided for @tripActionUnknown.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get tripActionUnknown;

  /// No description provided for @accountGoneSignedOut.
  ///
  /// In en, this message translates to:
  /// **'You were signed out because your account is no longer available.'**
  String get accountGoneSignedOut;

  /// No description provided for @mapGroupTrips.
  ///
  /// In en, this message translates to:
  /// **'Trips here: {count}'**
  String mapGroupTrips(int count);

  /// No description provided for @mapGroupHint.
  ///
  /// In en, this message translates to:
  /// **'Zoom in or choose a trip.'**
  String get mapGroupHint;

  /// No description provided for @draftSaveForLater.
  ///
  /// In en, this message translates to:
  /// **'Save for later'**
  String get draftSaveForLater;

  /// No description provided for @reviewChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get reviewChange;

  /// No description provided for @editDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave without saving?'**
  String get editDiscardTitle;

  /// No description provided for @editDiscardBody.
  ///
  /// In en, this message translates to:
  /// **'Your changes will be lost.'**
  String get editDiscardBody;

  /// No description provided for @editNotPossible.
  ///
  /// In en, this message translates to:
  /// **'This trip can no longer be edited.'**
  String get editNotPossible;

  /// No description provided for @backToTrip.
  ///
  /// In en, this message translates to:
  /// **'Back to the trip'**
  String get backToTrip;

  /// No description provided for @requestsTitle.
  ///
  /// In en, this message translates to:
  /// **'My requests'**
  String get requestsTitle;

  /// No description provided for @requestsSent.
  ///
  /// In en, this message translates to:
  /// **'I asked'**
  String get requestsSent;

  /// No description provided for @requestsReceived.
  ///
  /// In en, this message translates to:
  /// **'For my trips'**
  String get requestsReceived;

  /// No description provided for @requestsSentEmpty.
  ///
  /// In en, this message translates to:
  /// **'You have not asked anyone yet.'**
  String get requestsSentEmpty;

  /// No description provided for @requestsSentEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Find a trip and ask the traveler to bring your item.'**
  String get requestsSentEmptyHint;

  /// No description provided for @requestsReceivedEmpty.
  ///
  /// In en, this message translates to:
  /// **'No requests for your trips yet.'**
  String get requestsReceivedEmpty;

  /// No description provided for @requestsReceivedEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'When someone asks you to bring something, it shows here.'**
  String get requestsReceivedEmptyHint;

  /// No description provided for @requestsFindTrip.
  ///
  /// In en, this message translates to:
  /// **'Find a trip'**
  String get requestsFindTrip;

  /// No description provided for @requestsLoadMoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load more requests.'**
  String get requestsLoadMoreFailed;

  /// No description provided for @requestStatus.
  ///
  /// In en, this message translates to:
  /// **'{status, select, submitted{Sent} reviewing{Seen by the traveler} negotiating{Discussing the fee} quoteAccepted{Fee agreed} rejected{Declined} cancelled{Cancelled} expired{Expired} other{Request}}'**
  String requestStatus(String status);

  /// No description provided for @requestCloseReason.
  ///
  /// In en, this message translates to:
  /// **'{reason, select, declined{The traveler declined this request.} tripFull{The trip became full.} byCustomer{The customer cancelled this request.} byTraveler{The traveler cancelled this request.} tripCancelled{The trip was cancelled.} tripClosed{The trip ended.} offerExpired{The last offer expired with no answer.} suspended{An account was suspended.} accountDeleted{An account was deleted.} closed{This request was closed.} orderExpired{The time ran out.} adminDecision{Our team decided to cancel it.} other{This request is closed.}}'**
  String requestCloseReason(String reason);

  /// No description provided for @declineReasonLabel.
  ///
  /// In en, this message translates to:
  /// **'{reason, select, notAvailable{I can\'t do it any more} itemNotFound{The item is not sold there} tooFar{The hand-over is too far for me} feeTooLow{The fee is too low} other{Another reason}}'**
  String declineReasonLabel(String reason);

  /// No description provided for @offerStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'{status, select, open{Waiting for an answer} countered{Answered with another offer} accepted{Accepted} expired{Expired} closed{Closed} other{}}'**
  String offerStatusLabel(String status);

  /// No description provided for @requestFormTitle.
  ///
  /// In en, this message translates to:
  /// **'Ask them to bring it'**
  String get requestFormTitle;

  /// No description provided for @requestItemName.
  ///
  /// In en, this message translates to:
  /// **'Item name'**
  String get requestItemName;

  /// No description provided for @requestItemNameHint.
  ///
  /// In en, this message translates to:
  /// **'For example: Starbucks coffee'**
  String get requestItemNameHint;

  /// No description provided for @requestDescription.
  ///
  /// In en, this message translates to:
  /// **'Description (optional)'**
  String get requestDescription;

  /// No description provided for @requestQuantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get requestQuantity;

  /// No description provided for @requestPrice.
  ///
  /// In en, this message translates to:
  /// **'Estimated item price (QAR)'**
  String get requestPrice;

  /// No description provided for @requestBudget.
  ///
  /// In en, this message translates to:
  /// **'Maximum budget (QAR)'**
  String get requestBudget;

  /// No description provided for @requestBudgetHint.
  ///
  /// In en, this message translates to:
  /// **'The most the traveler may spend on the item.'**
  String get requestBudgetHint;

  /// No description provided for @requestFee.
  ///
  /// In en, this message translates to:
  /// **'Your suggested fee (QAR)'**
  String get requestFee;

  /// No description provided for @requestFeeHint.
  ///
  /// In en, this message translates to:
  /// **'The traveler asks from {fee}. You can agree on another fee.'**
  String requestFeeHint(String fee);

  /// No description provided for @requestBrand.
  ///
  /// In en, this message translates to:
  /// **'Preferred brand (optional)'**
  String get requestBrand;

  /// No description provided for @requestAltAllowed.
  ///
  /// In en, this message translates to:
  /// **'A similar item is OK'**
  String get requestAltAllowed;

  /// No description provided for @requestAltAllowedHint.
  ///
  /// In en, this message translates to:
  /// **'If the exact item is not there.'**
  String get requestAltAllowedHint;

  /// No description provided for @requestAltNo.
  ///
  /// In en, this message translates to:
  /// **'Only this exact item'**
  String get requestAltNo;

  /// No description provided for @requestLink.
  ///
  /// In en, this message translates to:
  /// **'Product link (optional)'**
  String get requestLink;

  /// No description provided for @requestLinkHint.
  ///
  /// In en, this message translates to:
  /// **'A shop link that starts with https://'**
  String get requestLinkHint;

  /// No description provided for @requestDelivery.
  ///
  /// In en, this message translates to:
  /// **'How to hand it over'**
  String get requestDelivery;

  /// No description provided for @requestInstructions.
  ///
  /// In en, this message translates to:
  /// **'Special instructions (optional)'**
  String get requestInstructions;

  /// No description provided for @requestPhoto.
  ///
  /// In en, this message translates to:
  /// **'Item photo (optional)'**
  String get requestPhoto;

  /// No description provided for @requestPhotoAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a photo'**
  String get requestPhotoAdd;

  /// No description provided for @requestPhotoRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove the photo'**
  String get requestPhotoRemove;

  /// No description provided for @requestPhotoPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Only you and this traveler can see it. Location data is removed.'**
  String get requestPhotoPrivacy;

  /// No description provided for @requestAllowedConfirm.
  ///
  /// In en, this message translates to:
  /// **'This item is allowed: it is not on the prohibited list.'**
  String get requestAllowedConfirm;

  /// No description provided for @requestSeeGuidelines.
  ///
  /// In en, this message translates to:
  /// **'Read the Community Guidelines'**
  String get requestSeeGuidelines;

  /// No description provided for @requestSafetyTitle.
  ///
  /// In en, this message translates to:
  /// **'Before the traveler buys'**
  String get requestSafetyTitle;

  /// No description provided for @requestSafetyNote.
  ///
  /// In en, this message translates to:
  /// **'Agree how and when you pay before the traveler buys. Bilmarra does not handle payments. Keep receipts and meet in public places.'**
  String get requestSafetyNote;

  /// No description provided for @requestTotalInfo.
  ///
  /// In en, this message translates to:
  /// **'About {total} in total: item {price} + fee {fee}. Information only.'**
  String requestTotalInfo(String total, String price, String fee);

  /// No description provided for @requestSend.
  ///
  /// In en, this message translates to:
  /// **'Send request'**
  String get requestSend;

  /// No description provided for @requestSentMessage.
  ///
  /// In en, this message translates to:
  /// **'Request sent.'**
  String get requestSentMessage;

  /// No description provided for @requestFormClosed.
  ///
  /// In en, this message translates to:
  /// **'You can\'t ask on this trip now.'**
  String get requestFormClosed;

  /// No description provided for @requestPhoneNeededBody.
  ///
  /// In en, this message translates to:
  /// **'To send a request, your account needs a phone number. Nobody sees it unless you choose to share it in an order chat.'**
  String get requestPhoneNeededBody;

  /// No description provided for @requestFixErrors.
  ///
  /// In en, this message translates to:
  /// **'Please check the marked fields.'**
  String get requestFixErrors;

  /// No description provided for @requestRepeatPrefilled.
  ///
  /// In en, this message translates to:
  /// **'Filled in from your earlier request. Check the details.'**
  String get requestRepeatPrefilled;

  /// No description provided for @requestErrorRequired.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get requestErrorRequired;

  /// No description provided for @requestErrorTooShort.
  ///
  /// In en, this message translates to:
  /// **'Too short'**
  String get requestErrorTooShort;

  /// No description provided for @requestErrorTooLong.
  ///
  /// In en, this message translates to:
  /// **'Too long (at most {max} characters)'**
  String requestErrorTooLong(int max);

  /// No description provided for @requestErrorRange.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number from {min} to {max}'**
  String requestErrorRange(int min, int max);

  /// No description provided for @requestErrorBudget.
  ///
  /// In en, this message translates to:
  /// **'The budget must be at least the item price.'**
  String get requestErrorBudget;

  /// No description provided for @requestErrorContact.
  ///
  /// In en, this message translates to:
  /// **'No phone numbers, emails, links or social media names.'**
  String get requestErrorContact;

  /// No description provided for @requestErrorLink.
  ///
  /// In en, this message translates to:
  /// **'Use a shop link that starts with https://'**
  String get requestErrorLink;

  /// No description provided for @requestErrorAllowed.
  ///
  /// In en, this message translates to:
  /// **'Please confirm the item is allowed.'**
  String get requestErrorAllowed;

  /// No description provided for @requestErrorDelivery.
  ///
  /// In en, this message translates to:
  /// **'Choose how to hand it over.'**
  String get requestErrorDelivery;

  /// No description provided for @requestDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Request'**
  String get requestDetailsTitle;

  /// No description provided for @requestNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'This request is not available.'**
  String get requestNotAvailable;

  /// No description provided for @requestNotAvailableHint.
  ///
  /// In en, this message translates to:
  /// **'It may belong to someone else, or it was removed.'**
  String get requestNotAvailableHint;

  /// No description provided for @requestSectionItem.
  ///
  /// In en, this message translates to:
  /// **'Item'**
  String get requestSectionItem;

  /// No description provided for @requestSectionTrip.
  ///
  /// In en, this message translates to:
  /// **'Trip'**
  String get requestSectionTrip;

  /// No description provided for @requestSectionPeople.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get requestSectionPeople;

  /// No description provided for @requestSectionOffers.
  ///
  /// In en, this message translates to:
  /// **'Fee offers'**
  String get requestSectionOffers;

  /// No description provided for @requestQuantityLine.
  ///
  /// In en, this message translates to:
  /// **'Quantity: {count}'**
  String requestQuantityLine(int count);

  /// No description provided for @requestBrandLine.
  ///
  /// In en, this message translates to:
  /// **'Brand: {brand}'**
  String requestBrandLine(String brand);

  /// No description provided for @requestLinkLine.
  ///
  /// In en, this message translates to:
  /// **'Link: {host}'**
  String requestLinkLine(String host);

  /// No description provided for @requestLinkCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get requestLinkCopy;

  /// No description provided for @requestLinkCopied.
  ///
  /// In en, this message translates to:
  /// **'Link copied. Check it before you open it.'**
  String get requestLinkCopied;

  /// No description provided for @requestPriceLine.
  ///
  /// In en, this message translates to:
  /// **'Estimated item price: {amount}'**
  String requestPriceLine(String amount);

  /// No description provided for @requestBudgetLine.
  ///
  /// In en, this message translates to:
  /// **'Maximum budget: {amount}'**
  String requestBudgetLine(String amount);

  /// No description provided for @requestInstructionsLine.
  ///
  /// In en, this message translates to:
  /// **'Instructions: {text}'**
  String requestInstructionsLine(String text);

  /// No description provided for @requestDeletedUser.
  ///
  /// In en, this message translates to:
  /// **'Deleted user'**
  String get requestDeletedUser;

  /// No description provided for @requestTextRemoved.
  ///
  /// In en, this message translates to:
  /// **'Details removed'**
  String get requestTextRemoved;

  /// No description provided for @requestCustomerLine.
  ///
  /// In en, this message translates to:
  /// **'Asked by: {name}'**
  String requestCustomerLine(String name);

  /// No description provided for @requestTravelerLine.
  ///
  /// In en, this message translates to:
  /// **'Traveler: {name}'**
  String requestTravelerLine(String name);

  /// No description provided for @requestCurrentOffer.
  ///
  /// In en, this message translates to:
  /// **'Offer on the table: {amount}'**
  String requestCurrentOffer(String amount);

  /// No description provided for @requestOfferExpires.
  ///
  /// In en, this message translates to:
  /// **'Answer by {time}'**
  String requestOfferExpires(String time);

  /// No description provided for @requestAgreedTitle.
  ///
  /// In en, this message translates to:
  /// **'Fee agreed: {amount}'**
  String requestAgreedTitle(String amount);

  /// No description provided for @requestFeeInfoNote.
  ///
  /// In en, this message translates to:
  /// **'Fees are information only. Bilmarra does not handle payments.'**
  String get requestFeeInfoNote;

  /// No description provided for @requestWaitingOther.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the other person to answer your offer.'**
  String get requestWaitingOther;

  /// No description provided for @requestOfferYou.
  ///
  /// In en, this message translates to:
  /// **'You offered {amount}'**
  String requestOfferYou(String amount);

  /// No description provided for @requestOfferCustomer.
  ///
  /// In en, this message translates to:
  /// **'The customer offered {amount}'**
  String requestOfferCustomer(String amount);

  /// No description provided for @requestOfferTraveler.
  ///
  /// In en, this message translates to:
  /// **'The traveler offered {amount}'**
  String requestOfferTraveler(String amount);

  /// No description provided for @requestOfferNote.
  ///
  /// In en, this message translates to:
  /// **'Note: {note}'**
  String requestOfferNote(String note);

  /// No description provided for @requestAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept {amount}'**
  String requestAccept(String amount);

  /// No description provided for @requestCounter.
  ///
  /// In en, this message translates to:
  /// **'Offer another fee'**
  String get requestCounter;

  /// No description provided for @requestDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get requestDecline;

  /// No description provided for @requestCancelAction.
  ///
  /// In en, this message translates to:
  /// **'Cancel request'**
  String get requestCancelAction;

  /// No description provided for @requestAcceptTitle.
  ///
  /// In en, this message translates to:
  /// **'Agree on {amount}?'**
  String requestAcceptTitle(String amount);

  /// No description provided for @requestAcceptBody.
  ///
  /// In en, this message translates to:
  /// **'The fee is recorded for you both. With the item it is about {total} in total. Agree how and when to pay before buying. Bilmarra does not handle payments.'**
  String requestAcceptBody(String total);

  /// No description provided for @requestAcceptYes.
  ///
  /// In en, this message translates to:
  /// **'Agree'**
  String get requestAcceptYes;

  /// No description provided for @requestAcceptedMessage.
  ///
  /// In en, this message translates to:
  /// **'Fee agreed.'**
  String get requestAcceptedMessage;

  /// No description provided for @requestCounterFee.
  ///
  /// In en, this message translates to:
  /// **'Fee (QAR)'**
  String get requestCounterFee;

  /// No description provided for @requestCounterNote.
  ///
  /// In en, this message translates to:
  /// **'Short note (optional)'**
  String get requestCounterNote;

  /// No description provided for @requestCounterSend.
  ///
  /// In en, this message translates to:
  /// **'Send offer'**
  String get requestCounterSend;

  /// No description provided for @requestCounterSentMessage.
  ///
  /// In en, this message translates to:
  /// **'Offer sent.'**
  String get requestCounterSentMessage;

  /// No description provided for @requestOffersLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 offer left} other{{count} offers left}}'**
  String requestOffersLeft(int count);

  /// No description provided for @requestDeclineTitle.
  ///
  /// In en, this message translates to:
  /// **'Decline this request?'**
  String get requestDeclineTitle;

  /// No description provided for @requestDeclineReason.
  ///
  /// In en, this message translates to:
  /// **'Reason (optional)'**
  String get requestDeclineReason;

  /// No description provided for @requestDeclinedMessage.
  ///
  /// In en, this message translates to:
  /// **'Request declined.'**
  String get requestDeclinedMessage;

  /// No description provided for @requestCancelTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel this request?'**
  String get requestCancelTitle;

  /// No description provided for @requestCancelBody.
  ///
  /// In en, this message translates to:
  /// **'The traveler will see that you cancelled.'**
  String get requestCancelBody;

  /// No description provided for @requestCancelledMessage.
  ///
  /// In en, this message translates to:
  /// **'Request cancelled.'**
  String get requestCancelledMessage;

  /// No description provided for @requestKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep it'**
  String get requestKeep;

  /// No description provided for @requestAgain.
  ///
  /// In en, this message translates to:
  /// **'Request again'**
  String get requestAgain;

  /// No description provided for @requestAgainHint.
  ///
  /// In en, this message translates to:
  /// **'Choose an open trip to the same place. Your details are filled in.'**
  String get requestAgainHint;

  /// No description provided for @requestViewTrip.
  ///
  /// In en, this message translates to:
  /// **'View the trip'**
  String get requestViewTrip;

  /// No description provided for @requestTripRequests.
  ///
  /// In en, this message translates to:
  /// **'Requests ({count})'**
  String requestTripRequests(int count);

  /// No description provided for @requestTripRequestsTitle.
  ///
  /// In en, this message translates to:
  /// **'Requests for this trip'**
  String get requestTripRequestsTitle;

  /// No description provided for @requestTripRequestsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No requests for this trip yet.'**
  String get requestTripRequestsEmpty;

  /// No description provided for @requestCardFee.
  ///
  /// In en, this message translates to:
  /// **'Fee {amount}'**
  String requestCardFee(String amount);

  /// No description provided for @requestFailure.
  ///
  /// In en, this message translates to:
  /// **'{code, select, phoneRequired{Add a phone number first.} ownTrip{This is your own trip.} tripClosed{This trip no longer takes requests.} tripFull{This trip is full.} declinedBefore{The traveler declined your request on this trip.} openRequestOnTrip{You already have an open request on this trip.} openRequestsLimit{You have 10 open requests. Wait for answers or cancel one.} tripWaitingLimit{This trip has too many waiting requests. Try again later.} offersLimit{No more offers on this request. Accept, decline or cancel it.} offerExpired{This offer expired.} offerChanged{The offer changed. Please check it again.} ownOffer{You made this offer. Wait for the answer.} notOpen{This request is no longer open.} otherUnavailable{The other person is not available.} contactInfo{No phone numbers, emails, links or social media names.} itemNotAllowed{This is not allowed on Bilmarra. Change the text, or see the list of items that are not allowed.} badLink{This link is not allowed. Use a shop link that starts with https://} photoInvalid{The photo could not be used. Choose another one.} invalidInput{Some details are not valid. Please check them.} rateLimited{Too many tries. Please wait a while and try again.} notFound{This request is not available.} suspended{Your account is suspended.} blocked{You can\'t use this account on Bilmarra right now. If you think this is a mistake, write to us.} signInRequired{Please sign in again.} network{No connection. Check your internet and try again.} other{Something went wrong. Please try again.}}'**
  String requestFailure(String code);

  /// No description provided for @sampleDataTag.
  ///
  /// In en, this message translates to:
  /// **'Sample data'**
  String get sampleDataTag;

  /// No description provided for @requestYourTurn.
  ///
  /// In en, this message translates to:
  /// **'Your turn: answer this offer.'**
  String get requestYourTurn;

  /// No description provided for @requestOfferExpiredWaiting.
  ///
  /// In en, this message translates to:
  /// **'This offer expired with no answer. The request will close soon.'**
  String get requestOfferExpiredWaiting;

  /// No description provided for @requestNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get requestNotNow;

  /// No description provided for @requestTripRequestsAll.
  ///
  /// In en, this message translates to:
  /// **'Requests'**
  String get requestTripRequestsAll;

  /// No description provided for @requestTripRequestsMany.
  ///
  /// In en, this message translates to:
  /// **'Requests (20+)'**
  String get requestTripRequestsMany;

  /// No description provided for @requestOffersEmpty.
  ///
  /// In en, this message translates to:
  /// **'No offers yet.'**
  String get requestOffersEmpty;

  /// No description provided for @requestMoreDetails.
  ///
  /// In en, this message translates to:
  /// **'More details (optional)'**
  String get requestMoreDetails;

  /// No description provided for @requestMoreDetailsHint.
  ///
  /// In en, this message translates to:
  /// **'Description, brand, link, instructions and photo.'**
  String get requestMoreDetailsHint;

  /// No description provided for @chatTitle.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get chatTitle;

  /// No description provided for @chatNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'This chat is not available'**
  String get chatNotAvailable;

  /// No description provided for @chatMenu.
  ///
  /// In en, this message translates to:
  /// **'Chat options'**
  String get chatMenu;

  /// No description provided for @chatOpen.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get chatOpen;

  /// No description provided for @chatOpenUnread.
  ///
  /// In en, this message translates to:
  /// **'Chat ({count} new)'**
  String chatOpenUnread(int count);

  /// No description provided for @chatUnreadTab.
  ///
  /// In en, this message translates to:
  /// **'{tab}, {count, plural, =1{1 unread message} other{{count} unread messages}}'**
  String chatUnreadTab(String tab, int count);

  /// No description provided for @chatUnreadCount.
  ///
  /// In en, this message translates to:
  /// **'{count} new'**
  String chatUnreadCount(int count);

  /// No description provided for @chatNotSent.
  ///
  /// In en, this message translates to:
  /// **'Not sent'**
  String get chatNotSent;

  /// No description provided for @chatCaptionTooLong.
  ///
  /// In en, this message translates to:
  /// **'A caption can have up to {max} characters.'**
  String chatCaptionTooLong(int max);

  /// No description provided for @chatLiveError.
  ///
  /// In en, this message translates to:
  /// **'Messages stopped updating. Check your connection.'**
  String get chatLiveError;

  /// No description provided for @chatSafety.
  ///
  /// In en, this message translates to:
  /// **'Agree how and when you pay before anything is bought. Bilmarra does not handle payments. Never share card or bank details.'**
  String get chatSafety;

  /// No description provided for @chatShareTip.
  ///
  /// In en, this message translates to:
  /// **'To talk by phone, use Share my number in the menu.'**
  String get chatShareTip;

  /// No description provided for @chatEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No messages yet'**
  String get chatEmptyTitle;

  /// No description provided for @chatEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Say hello and agree the details.'**
  String get chatEmptyBody;

  /// No description provided for @chatReadOnly.
  ///
  /// In en, this message translates to:
  /// **'This request is closed. The chat is now read-only.'**
  String get chatReadOnly;

  /// No description provided for @chatInputHint.
  ///
  /// In en, this message translates to:
  /// **'Write a message'**
  String get chatInputHint;

  /// No description provided for @chatSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get chatSend;

  /// No description provided for @chatAddPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add a photo'**
  String get chatAddPhoto;

  /// No description provided for @chatSendPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get chatSendPhoto;

  /// No description provided for @chatSendReceipt.
  ///
  /// In en, this message translates to:
  /// **'Receipt photo'**
  String get chatSendReceipt;

  /// No description provided for @chatReceiptHint.
  ///
  /// In en, this message translates to:
  /// **'Hide card numbers and personal details before you send a receipt.'**
  String get chatReceiptHint;

  /// No description provided for @chatReceiptTag.
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get chatReceiptTag;

  /// No description provided for @chatPhotoLabel.
  ///
  /// In en, this message translates to:
  /// **'Photo in the chat'**
  String get chatPhotoLabel;

  /// No description provided for @chatToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get chatToday;

  /// No description provided for @chatYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get chatYesterday;

  /// No description provided for @chatLoadOlder.
  ///
  /// In en, this message translates to:
  /// **'Load older messages'**
  String get chatLoadOlder;

  /// No description provided for @chatLoadOlderFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load. Try again'**
  String get chatLoadOlderFailed;

  /// No description provided for @chatMessageDeleted.
  ///
  /// In en, this message translates to:
  /// **'This message was deleted.'**
  String get chatMessageDeleted;

  /// No description provided for @chatMessageUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Update the app to see this message.'**
  String get chatMessageUnsupported;

  /// No description provided for @chatSending.
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get chatSending;

  /// No description provided for @chatSeen.
  ///
  /// In en, this message translates to:
  /// **'Seen'**
  String get chatSeen;

  /// No description provided for @chatRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get chatRetry;

  /// No description provided for @chatDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get chatDiscard;

  /// No description provided for @chatMessageSemantics.
  ///
  /// In en, this message translates to:
  /// **'Message from {name}, {time}'**
  String chatMessageSemantics(String name, String time);

  /// No description provided for @chatShareNumber.
  ///
  /// In en, this message translates to:
  /// **'Share my number'**
  String get chatShareNumber;

  /// No description provided for @chatStopSharing.
  ///
  /// In en, this message translates to:
  /// **'Stop sharing my number'**
  String get chatStopSharing;

  /// No description provided for @chatShareTitle.
  ///
  /// In en, this message translates to:
  /// **'Share your number?'**
  String get chatShareTitle;

  /// No description provided for @chatShareBody.
  ///
  /// In en, this message translates to:
  /// **'Your number {phone} will show in this chat. Only {name} will see it. You can stop sharing at any time, but what they already saw cannot be taken back.'**
  String chatShareBody(String phone, String name);

  /// No description provided for @chatShareConfirm.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get chatShareConfirm;

  /// No description provided for @chatShared.
  ///
  /// In en, this message translates to:
  /// **'Your number is shared in this chat.'**
  String get chatShared;

  /// No description provided for @chatStopped.
  ///
  /// In en, this message translates to:
  /// **'Your number is no longer shared.'**
  String get chatStopped;

  /// No description provided for @chatYouSharedNumber.
  ///
  /// In en, this message translates to:
  /// **'You shared your number'**
  String get chatYouSharedNumber;

  /// No description provided for @chatTheySharedNumber.
  ///
  /// In en, this message translates to:
  /// **'Shared their number'**
  String get chatTheySharedNumber;

  /// No description provided for @chatNumberNotShared.
  ///
  /// In en, this message translates to:
  /// **'No longer shared.'**
  String get chatNumberNotShared;

  /// No description provided for @chatCall.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get chatCall;

  /// No description provided for @chatCallFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the phone app.'**
  String get chatCallFailed;

  /// No description provided for @chatCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get chatCopy;

  /// No description provided for @chatNumberCopied.
  ///
  /// In en, this message translates to:
  /// **'Number copied.'**
  String get chatNumberCopied;

  /// No description provided for @chatReport.
  ///
  /// In en, this message translates to:
  /// **'Report this chat'**
  String get chatReport;

  /// No description provided for @chatReportTitle.
  ///
  /// In en, this message translates to:
  /// **'Report this chat'**
  String get chatReportTitle;

  /// No description provided for @chatReportBody.
  ///
  /// In en, this message translates to:
  /// **'Our team will see the latest messages of this chat. The other person is not told who reported.'**
  String get chatReportBody;

  /// No description provided for @chatBlock.
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get chatBlock;

  /// No description provided for @chatBlockTitle.
  ///
  /// In en, this message translates to:
  /// **'Block {name}?'**
  String chatBlockTitle(String name);

  /// No description provided for @chatBlockBody.
  ///
  /// In en, this message translates to:
  /// **'You will not be able to message each other, and you cannot send each other new requests. Your open requests with this person will close. Orders that are not bought yet are cancelled. Orders with a bought item go on hold. They are not told that you blocked them.'**
  String get chatBlockBody;

  /// No description provided for @chatBlockConfirm.
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get chatBlockConfirm;

  /// No description provided for @chatBlocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked. This chat is closed.'**
  String get chatBlocked;

  /// No description provided for @chatFailure.
  ///
  /// In en, this message translates to:
  /// **'{code, select, chatClosed{This chat is closed.} contactInfo{No phone numbers, emails or links in chat. To share your number, use Share my number.} photoInvalid{The photo could not be used. Choose another one.} notAgreed{You can share your number while an order is open.} phoneRequired{Add a phone number to your account first.} codeInText{Do not write your delivery code in the chat. Show it only when you have the item.} receiptNotAllowed{Receipt photos can be sent by the traveler while the order is open.} photoBusy{Please wait until the other photo is sent.} alreadyReported{You already reported this chat.} invalidInput{This message cannot be sent. Please check it.} rateLimited{Too many messages. Please wait a moment.} notFound{This chat is not available.} suspended{Your account is suspended.} signInRequired{Please sign in again.} network{No connection. Check your internet and try again.} other{Something went wrong. Please try again.}}'**
  String chatFailure(String code);

  /// No description provided for @blockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Blocked people'**
  String get blockedTitle;

  /// No description provided for @blockedEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No one is blocked'**
  String get blockedEmptyTitle;

  /// No description provided for @blockedEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'People you block from a chat show here.'**
  String get blockedEmptyBody;

  /// No description provided for @blockedHint.
  ///
  /// In en, this message translates to:
  /// **'Unblocking does not reopen closed chats or requests.'**
  String get blockedHint;

  /// No description provided for @blockedUnblock.
  ///
  /// In en, this message translates to:
  /// **'Unblock'**
  String get blockedUnblock;

  /// No description provided for @blockedUnblockTitle.
  ///
  /// In en, this message translates to:
  /// **'Unblock {name}?'**
  String blockedUnblockTitle(String name);

  /// No description provided for @blockedUnblockBody.
  ///
  /// In en, this message translates to:
  /// **'You can send each other new requests again. Closed chats stay closed.'**
  String get blockedUnblockBody;

  /// No description provided for @blockedUnblocked.
  ///
  /// In en, this message translates to:
  /// **'Unblocked.'**
  String get blockedUnblocked;

  /// No description provided for @orderStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'{status, select, quoteAccepted{Fee agreed} travelerAccepted{Traveler confirmed} shopping{Shopping} itemPurchased{Item bought} readyForHandover{Ready to hand over} delivered{Delivered} customerConfirmed{Received} completed{Completed} disputed{On hold} cancelled{Cancelled} expired{Expired} other{Order}}'**
  String orderStatusLabel(String status);

  /// No description provided for @orderNext.
  ///
  /// In en, this message translates to:
  /// **'{key, select, customerQuoteAccepted{Waiting for the traveler to confirm.} travelerQuoteAccepted{Confirm that you will bring this item.} customerTravelerAccepted{The traveler will bring your item. Agree how and when you pay before it is bought.} travelerTravelerAccepted{Agree how and when you pay before you buy. You can start from 1 hour before the trip.} customerShopping{The traveler is shopping now.} travelerShopping{Tap “I bought it” when you have the item.} customerItemPurchased{Your item is bought. Agree on a meeting point.} travelerItemPurchased{Agree on a meeting point. Tap “I\'m here” when you arrive.} customerReadyForHandover{The traveler is at the meeting point. Check the item, then show your code.} travelerReadyForHandover{Give the item, ask for the code, then type it.} customerDelivered{The item was handed over with your code. Tap “I got it” to confirm.} travelerDelivered{The item is handed over. Waiting for the customer to confirm.} customerCustomerConfirmed{You have the item. The order completes by itself.} travelerCustomerConfirmed{The customer has the item. The order completes by itself.} customerDisputed{This order is on hold. Tap “See the problem”.} travelerDisputed{This order is on hold. Tap “See the problem”.} customerCompleted{This order is complete. Thank you!} travelerCompleted{This order is complete. Thank you!} other{}}'**
  String orderNext(String key);

  /// No description provided for @orderDeadline.
  ///
  /// In en, this message translates to:
  /// **'{key, select, travelerQuoteAccepted{Confirm before {time}} customerQuoteAccepted{The traveler confirms before {time}} beforePurchase{The item must be bought before {time}, or the order expires} afterPurchase{The handover must be done before {time}, or the order goes on hold} handedOver{You can report a problem until {time}} other{Until {time}}}'**
  String orderDeadline(String key, String time);

  /// No description provided for @orderLate.
  ///
  /// In en, this message translates to:
  /// **'{key, select, afterPurchase{Time is over. This order goes on hold soon.} handedOver{The time to report a problem is over. The order completes soon.} other{Time is over. This order expires soon.}}'**
  String orderLate(String key);

  /// No description provided for @orderYourTurn.
  ///
  /// In en, this message translates to:
  /// **'Your turn'**
  String get orderYourTurn;

  /// No description provided for @orderNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'This order is not available.'**
  String get orderNotAvailable;

  /// No description provided for @orderTitle.
  ///
  /// In en, this message translates to:
  /// **'Order'**
  String get orderTitle;

  /// No description provided for @orderStepState.
  ///
  /// In en, this message translates to:
  /// **'{state, select, done{Done} current{Now} upcoming{Later} other{}}'**
  String orderStepState(String state);

  /// No description provided for @orderMeetingPickTime.
  ///
  /// In en, this message translates to:
  /// **'Choose a time'**
  String get orderMeetingPickTime;

  /// No description provided for @orderBack.
  ///
  /// In en, this message translates to:
  /// **'Back to the order'**
  String get orderBack;

  /// No description provided for @orderProgressTitle.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get orderProgressTitle;

  /// No description provided for @orderAcceptAction.
  ///
  /// In en, this message translates to:
  /// **'I\'ll bring it'**
  String get orderAcceptAction;

  /// No description provided for @orderShopAction.
  ///
  /// In en, this message translates to:
  /// **'I\'m shopping'**
  String get orderShopAction;

  /// No description provided for @orderBuyAction.
  ///
  /// In en, this message translates to:
  /// **'I bought it'**
  String get orderBuyAction;

  /// No description provided for @orderBuyTitle.
  ///
  /// In en, this message translates to:
  /// **'Did you buy the item?'**
  String get orderBuyTitle;

  /// No description provided for @orderBuyBody.
  ///
  /// In en, this message translates to:
  /// **'After this, nobody can cancel the order. If something goes wrong, use “Report a problem”.'**
  String get orderBuyBody;

  /// No description provided for @orderArriveAction.
  ///
  /// In en, this message translates to:
  /// **'I\'m here'**
  String get orderArriveAction;

  /// No description provided for @orderShowCodeAction.
  ///
  /// In en, this message translates to:
  /// **'Show my code'**
  String get orderShowCodeAction;

  /// No description provided for @orderTypeCodeAction.
  ///
  /// In en, this message translates to:
  /// **'Type the code'**
  String get orderTypeCodeAction;

  /// No description provided for @orderReceiptAction.
  ///
  /// In en, this message translates to:
  /// **'Send the receipt photo'**
  String get orderReceiptAction;

  /// No description provided for @orderGotItAction.
  ///
  /// In en, this message translates to:
  /// **'I got it'**
  String get orderGotItAction;

  /// No description provided for @orderGotItTitle.
  ///
  /// In en, this message translates to:
  /// **'Do you have the item?'**
  String get orderGotItTitle;

  /// No description provided for @orderGotItBody.
  ///
  /// In en, this message translates to:
  /// **'Tap “I got it” only after you have the item and checked it. You can\'t undo this.'**
  String get orderGotItBody;

  /// No description provided for @orderMore.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get orderMore;

  /// No description provided for @orderCancelAction.
  ///
  /// In en, this message translates to:
  /// **'Cancel the order'**
  String get orderCancelAction;

  /// No description provided for @orderCancelTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel this order?'**
  String get orderCancelTitle;

  /// No description provided for @orderCancelBody.
  ///
  /// In en, this message translates to:
  /// **'The other person sees that you cancelled. The place on the trip opens again.'**
  String get orderCancelBody;

  /// No description provided for @orderCancelReasonTitle.
  ///
  /// In en, this message translates to:
  /// **'Why?'**
  String get orderCancelReasonTitle;

  /// No description provided for @orderCancelled.
  ///
  /// In en, this message translates to:
  /// **'Order cancelled.'**
  String get orderCancelled;

  /// No description provided for @orderProblemReport.
  ///
  /// In en, this message translates to:
  /// **'Report a problem'**
  String get orderProblemReport;

  /// No description provided for @orderProblemSee.
  ///
  /// In en, this message translates to:
  /// **'See the problem'**
  String get orderProblemSee;

  /// No description provided for @orderProblemTitle.
  ///
  /// In en, this message translates to:
  /// **'Problem with the order'**
  String get orderProblemTitle;

  /// No description provided for @orderProblemWhat.
  ///
  /// In en, this message translates to:
  /// **'What is the problem?'**
  String get orderProblemWhat;

  /// No description provided for @orderProblemBody.
  ///
  /// In en, this message translates to:
  /// **'The order goes on hold. The other person sees the reason, not your note. Bilmarra does not handle payments and cannot check them.'**
  String get orderProblemBody;

  /// No description provided for @orderProblemNote.
  ///
  /// In en, this message translates to:
  /// **'Note for our team (optional)'**
  String get orderProblemNote;

  /// No description provided for @orderProblemReasonNeeded.
  ///
  /// In en, this message translates to:
  /// **'Choose a reason.'**
  String get orderProblemReasonNeeded;

  /// No description provided for @orderProblemSent.
  ///
  /// In en, this message translates to:
  /// **'Problem reported. The order is on hold.'**
  String get orderProblemSent;

  /// No description provided for @orderProblemByYou.
  ///
  /// In en, this message translates to:
  /// **'You reported a problem.'**
  String get orderProblemByYou;

  /// No description provided for @orderProblemByCustomer.
  ///
  /// In en, this message translates to:
  /// **'The customer reported a problem.'**
  String get orderProblemByCustomer;

  /// No description provided for @orderProblemByTraveler.
  ///
  /// In en, this message translates to:
  /// **'The traveler reported a problem.'**
  String get orderProblemByTraveler;

  /// No description provided for @orderProblemBySystem.
  ///
  /// In en, this message translates to:
  /// **'The order was put on hold.'**
  String get orderProblemBySystem;

  /// No description provided for @orderProblemWait.
  ///
  /// In en, this message translates to:
  /// **'Our team decides if you two cannot solve it.'**
  String get orderProblemWait;

  /// No description provided for @orderProblemWithdraw.
  ///
  /// In en, this message translates to:
  /// **'The problem is solved'**
  String get orderProblemWithdraw;

  /// No description provided for @orderProblemWithdrawTitle.
  ///
  /// In en, this message translates to:
  /// **'Take the problem back?'**
  String get orderProblemWithdrawTitle;

  /// No description provided for @orderProblemWithdrawBody.
  ///
  /// In en, this message translates to:
  /// **'The order continues from where it was.'**
  String get orderProblemWithdrawBody;

  /// No description provided for @orderProblemWithdrawn.
  ///
  /// In en, this message translates to:
  /// **'The order continues.'**
  String get orderProblemWithdrawn;

  /// No description provided for @orderProblemAddSide.
  ///
  /// In en, this message translates to:
  /// **'Add your side'**
  String get orderProblemAddSide;

  /// No description provided for @orderProblemAddSideBody.
  ///
  /// In en, this message translates to:
  /// **'You can send this once. After that, the problem can\'t be taken back and our team decides. Only our team reads your note.'**
  String get orderProblemAddSideBody;

  /// No description provided for @orderProblemSideAdded.
  ///
  /// In en, this message translates to:
  /// **'You added your side.'**
  String get orderProblemSideAdded;

  /// No description provided for @orderProblemOtherAdded.
  ///
  /// In en, this message translates to:
  /// **'The other person added their side.'**
  String get orderProblemOtherAdded;

  /// No description provided for @orderSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get orderSend;

  /// No description provided for @orderCodeTitle.
  ///
  /// In en, this message translates to:
  /// **'Delivery code'**
  String get orderCodeTitle;

  /// No description provided for @orderCodeWarning.
  ///
  /// In en, this message translates to:
  /// **'Check the item first. Give this code only after you have the item.'**
  String get orderCodeWarning;

  /// No description provided for @orderCodeExpired.
  ///
  /// In en, this message translates to:
  /// **'This code has run out.'**
  String get orderCodeExpired;

  /// No description provided for @orderCodeNew.
  ///
  /// In en, this message translates to:
  /// **'New code'**
  String get orderCodeNew;

  /// No description provided for @orderCodeNewHint.
  ///
  /// In en, this message translates to:
  /// **'A new code stops the old one.'**
  String get orderCodeNewHint;

  /// No description provided for @orderCodeCannot.
  ///
  /// In en, this message translates to:
  /// **'Can\'t use the code? If you have the item, tap “I got it”.'**
  String get orderCodeCannot;

  /// No description provided for @orderCodeTypeHint.
  ///
  /// In en, this message translates to:
  /// **'Give the item to the customer, then ask for the 6-digit code.'**
  String get orderCodeTypeHint;

  /// No description provided for @orderCodeField.
  ///
  /// In en, this message translates to:
  /// **'6-digit code'**
  String get orderCodeField;

  /// No description provided for @orderCodeCheck.
  ///
  /// In en, this message translates to:
  /// **'Check the code'**
  String get orderCodeCheck;

  /// No description provided for @orderCodeShort.
  ///
  /// In en, this message translates to:
  /// **'Type all 6 digits.'**
  String get orderCodeShort;

  /// No description provided for @orderCodeNoneLeft.
  ///
  /// In en, this message translates to:
  /// **'Wrong code. Ask the customer to tap “New code”.'**
  String get orderCodeNoneLeft;

  /// No description provided for @orderCodeNotLive.
  ///
  /// In en, this message translates to:
  /// **'This code does not work now. Ask the customer to tap “New code”.'**
  String get orderCodeNotLive;

  /// No description provided for @orderCodeStopped.
  ///
  /// In en, this message translates to:
  /// **'The code can no longer be used. Ask the customer to tap “I got it”. If they don\'t, report a problem.'**
  String get orderCodeStopped;

  /// No description provided for @orderDelivered.
  ///
  /// In en, this message translates to:
  /// **'Delivered.'**
  String get orderDelivered;

  /// No description provided for @orderMeetingTitle.
  ///
  /// In en, this message translates to:
  /// **'Meeting point'**
  String get orderMeetingTitle;

  /// No description provided for @orderMeetingNone.
  ///
  /// In en, this message translates to:
  /// **'No meeting point yet.'**
  String get orderMeetingNone;

  /// No description provided for @orderMeetingSuggest.
  ///
  /// In en, this message translates to:
  /// **'Suggest a meeting point'**
  String get orderMeetingSuggest;

  /// No description provided for @orderMeetingChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get orderMeetingChange;

  /// No description provided for @orderMeetingAgree.
  ///
  /// In en, this message translates to:
  /// **'Agree'**
  String get orderMeetingAgree;

  /// No description provided for @orderMeetingAgreed.
  ///
  /// In en, this message translates to:
  /// **'You both agreed.'**
  String get orderMeetingAgreed;

  /// No description provided for @orderMeetingWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the other person to agree.'**
  String get orderMeetingWaiting;

  /// No description provided for @orderMeetingAsk.
  ///
  /// In en, this message translates to:
  /// **'The other person suggested this place.'**
  String get orderMeetingAsk;

  /// No description provided for @orderMeetingSafety.
  ///
  /// In en, this message translates to:
  /// **'Meet in a public place with people around.'**
  String get orderMeetingSafety;

  /// No description provided for @orderMeetingPlace.
  ///
  /// In en, this message translates to:
  /// **'A public place'**
  String get orderMeetingPlace;

  /// No description provided for @orderMeetingAddress.
  ///
  /// In en, this message translates to:
  /// **'My address'**
  String get orderMeetingAddress;

  /// No description provided for @orderMeetingAddressField.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get orderMeetingAddressField;

  /// No description provided for @orderMeetingAddressHint.
  ///
  /// In en, this message translates to:
  /// **'Only the traveler of this order sees it. It is deleted after delivery.'**
  String get orderMeetingAddressHint;

  /// No description provided for @orderMeetingAddressLater.
  ///
  /// In en, this message translates to:
  /// **'You can type your address after the item is bought.'**
  String get orderMeetingAddressLater;

  /// No description provided for @orderMeetingSearch.
  ///
  /// In en, this message translates to:
  /// **'Search for a place'**
  String get orderMeetingSearch;

  /// No description provided for @orderMeetingNoPlace.
  ///
  /// In en, this message translates to:
  /// **'No place found.'**
  String get orderMeetingNoPlace;

  /// No description provided for @orderMeetingChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose a place.'**
  String get orderMeetingChoose;

  /// No description provided for @orderMeetingWhen.
  ///
  /// In en, this message translates to:
  /// **'When (optional)'**
  String get orderMeetingWhen;

  /// No description provided for @orderMeetingClearTime.
  ///
  /// In en, this message translates to:
  /// **'Remove the time'**
  String get orderMeetingClearTime;

  /// No description provided for @orderMeetingPast.
  ///
  /// In en, this message translates to:
  /// **'Choose a later time.'**
  String get orderMeetingPast;

  /// No description provided for @orderMeetingNote.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get orderMeetingNote;

  /// No description provided for @orderMeetingNoteHint.
  ///
  /// In en, this message translates to:
  /// **'For example: main gate, next to the cafe'**
  String get orderMeetingNoteHint;

  /// No description provided for @orderMeetingSent.
  ///
  /// In en, this message translates to:
  /// **'Meeting point sent.'**
  String get orderMeetingSent;

  /// No description provided for @orderClosedStep.
  ///
  /// In en, this message translates to:
  /// **'This step is closed. Order status: {status}'**
  String orderClosedStep(String status);

  /// No description provided for @orderCodeLeft.
  ///
  /// In en, this message translates to:
  /// **'Works for {time}'**
  String orderCodeLeft(String time);

  /// No description provided for @orderCodeSemantics.
  ///
  /// In en, this message translates to:
  /// **'Your code: {digits}'**
  String orderCodeSemantics(String digits);

  /// No description provided for @orderCodeWrong.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Wrong code. 1 try left.} other{Wrong code. {count} tries left.}}'**
  String orderCodeWrong(int count);

  /// No description provided for @orderMeetingNoteLine.
  ///
  /// In en, this message translates to:
  /// **'Note: {note}'**
  String orderMeetingNoteLine(String note);

  /// No description provided for @orderAddressLength.
  ///
  /// In en, this message translates to:
  /// **'Write {min} to {max} characters.'**
  String orderAddressLength(int min, int max);

  /// No description provided for @orderCompletedCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No completed orders yet} =1{1 completed order} other{{count} completed orders}}'**
  String orderCompletedCount(int count);

  /// No description provided for @orderCancelReason.
  ///
  /// In en, this message translates to:
  /// **'{reason, select, changedPlans{My plans changed} itemNotFound{The item was not found} priceChanged{The price changed} noReply{The other person does not reply} other{Another reason}}'**
  String orderCancelReason(String reason);

  /// No description provided for @orderDisputeReason.
  ///
  /// In en, this message translates to:
  /// **'{reason, select, notReceived{I did not get the item} wrongItem{Wrong item} damaged{The item is damaged} noShow{The other person did not come} payment{A payment problem between us} other{Something else}}'**
  String orderDisputeReason(String reason);

  /// No description provided for @orderDisputeReasonShown.
  ///
  /// In en, this message translates to:
  /// **'{reason, select, notReceived{Reason: item not received} wrongItem{Reason: wrong item} damaged{Reason: item damaged} noShow{Reason: one person did not come} payment{Reason: a payment problem between you two} other{Reason: something else}}'**
  String orderDisputeReasonShown(String reason);

  /// No description provided for @orderFailure.
  ///
  /// In en, this message translates to:
  /// **'{code, select, changed{This order just changed. Please look again.} notAllowed{This step is not possible now.} late{The time for this step is over.} tripClosed{The trip was cancelled.} tripNotStarted{You can do this from 1 hour before the trip starts.} meetingClosed{The meeting point can\'t be changed now.} addressNotAllowed{The customer can type an address after the item is bought.} notReady{The traveler is not at the meeting point yet.} codeLocked{No more codes for this order. If you have the item, tap “I got it”.} codeInText{Do not write your delivery code here. Show it only when you have the item.} otherAnswered{The other person added their side, so our team decides now.} alreadyAnswered{You already added your side.} disputesLimit{You already reported 2 problems on this order.} cannotWithdraw{You can\'t take this back now. Our team decides.} contactInfo{No phone numbers, emails or links here.} invalidInput{Some details are not valid. Please check them.} rateLimited{Too many tries. Please wait a while and try again.} notFound{This order is not available.} suspended{Your account is suspended.} signInRequired{Please sign in again.} network{No connection. Check your internet and try again.} other{Something went wrong. Please try again.}}'**
  String orderFailure(String code);

  /// No description provided for @reviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get reviewTitle;

  /// No description provided for @reviewsTitle.
  ///
  /// In en, this message translates to:
  /// **'Reviews'**
  String get reviewsTitle;

  /// No description provided for @reviewsMine.
  ///
  /// In en, this message translates to:
  /// **'My public profile and reviews'**
  String get reviewsMine;

  /// No description provided for @reviewAskTitle.
  ///
  /// In en, this message translates to:
  /// **'How did it go?'**
  String get reviewAskTitle;

  /// No description provided for @reviewAskPerson.
  ///
  /// In en, this message translates to:
  /// **'How was it with {name}?'**
  String reviewAskPerson(String name);

  /// No description provided for @reviewUntil.
  ///
  /// In en, this message translates to:
  /// **'You can review until {date}.'**
  String reviewUntil(String date);

  /// No description provided for @reviewLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave a review'**
  String get reviewLeave;

  /// No description provided for @reviewSee.
  ///
  /// In en, this message translates to:
  /// **'See reviews'**
  String get reviewSee;

  /// No description provided for @reviewSeeMine.
  ///
  /// In en, this message translates to:
  /// **'See my review'**
  String get reviewSeeMine;

  /// No description provided for @reviewSaved.
  ///
  /// In en, this message translates to:
  /// **'Your review is saved. It appears when both of you have written, or on {date}.'**
  String reviewSaved(String date);

  /// No description provided for @reviewSavedShort.
  ///
  /// In en, this message translates to:
  /// **'Your review is saved.'**
  String get reviewSavedShort;

  /// No description provided for @reviewPublished.
  ///
  /// In en, this message translates to:
  /// **'Both reviews are published.'**
  String get reviewPublished;

  /// No description provided for @reviewHiddenHint.
  ///
  /// In en, this message translates to:
  /// **'Nobody sees your review until you have both written one, or until {date}. You can\'t change it after you send it.'**
  String reviewHiddenHint(String date);

  /// No description provided for @reviewScoreName.
  ///
  /// In en, this message translates to:
  /// **'{score, select, communication{Communication} reliability{Reliability} timeliness{On time} overall{Overall} other{Score}}'**
  String reviewScoreName(String score);

  /// No description provided for @reviewStars.
  ///
  /// In en, this message translates to:
  /// **'{count} of 5'**
  String reviewStars(int count);

  /// No description provided for @reviewStarsFor.
  ///
  /// In en, this message translates to:
  /// **'{name}: {count} of 5'**
  String reviewStarsFor(String name, int count);

  /// No description provided for @reviewStarsNeeded.
  ///
  /// In en, this message translates to:
  /// **'Choose stars for all four lines.'**
  String get reviewStarsNeeded;

  /// No description provided for @reviewText.
  ///
  /// In en, this message translates to:
  /// **'A few words (optional)'**
  String get reviewText;

  /// No description provided for @reviewTextHint.
  ///
  /// In en, this message translates to:
  /// **'Everyone with an account can read this. No phone numbers or links.'**
  String get reviewTextHint;

  /// No description provided for @reviewSend.
  ///
  /// In en, this message translates to:
  /// **'Send review'**
  String get reviewSend;

  /// No description provided for @reviewYours.
  ///
  /// In en, this message translates to:
  /// **'Your review'**
  String get reviewYours;

  /// No description provided for @reviewTheirs.
  ///
  /// In en, this message translates to:
  /// **'Their review of you'**
  String get reviewTheirs;

  /// No description provided for @reviewTheirsNone.
  ///
  /// In en, this message translates to:
  /// **'There is no review from the other person to show.'**
  String get reviewTheirsNone;

  /// No description provided for @reviewTimeOver.
  ///
  /// In en, this message translates to:
  /// **'The time to review is over.'**
  String get reviewTimeOver;

  /// No description provided for @reviewNotYet.
  ///
  /// In en, this message translates to:
  /// **'You can review after the order is completed.'**
  String get reviewNotYet;

  /// No description provided for @reviewHiddenByTeam.
  ///
  /// In en, this message translates to:
  /// **'Our team hid this review.'**
  String get reviewHiddenByTeam;

  /// No description provided for @reviewFailure.
  ///
  /// In en, this message translates to:
  /// **'{code, select, notCompleted{You can review after the order is completed.} closed{The time to review is over.} alreadyReviewed{You already reviewed this order.} otherUnavailable{This person no longer has an account.} contactInfo{No phone numbers, emails, links or social media names.} suspended{Your account cannot do this now.} rateLimited{Too many tries. Wait a little and try again.} network{No connection. Check the internet and try again.} other{Something went wrong. Please try again.}}'**
  String reviewFailure(String code);

  /// No description provided for @reviewsAsTraveler.
  ///
  /// In en, this message translates to:
  /// **'As a traveler'**
  String get reviewsAsTraveler;

  /// No description provided for @reviewsAsCustomer.
  ///
  /// In en, this message translates to:
  /// **'As a customer'**
  String get reviewsAsCustomer;

  /// No description provided for @reviewsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No reviews yet.'**
  String get reviewsEmpty;

  /// No description provided for @reviewsMoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load more reviews.'**
  String get reviewsMoreFailed;

  /// No description provided for @reviewReport.
  ///
  /// In en, this message translates to:
  /// **'Report this review'**
  String get reviewReport;

  /// No description provided for @reviewReportBody.
  ///
  /// In en, this message translates to:
  /// **'Tell us what is wrong with it. The writer does not see who reported it.'**
  String get reviewReportBody;

  /// No description provided for @reportGone.
  ///
  /// In en, this message translates to:
  /// **'This is not available any more.'**
  String get reportGone;

  /// No description provided for @customerRatingLine.
  ///
  /// In en, this message translates to:
  /// **'As a customer: {rating}'**
  String customerRatingLine(String rating);

  /// No description provided for @customerRatingNone.
  ///
  /// In en, this message translates to:
  /// **'New customer'**
  String get customerRatingNone;

  /// No description provided for @trustedTraveler.
  ///
  /// In en, this message translates to:
  /// **'Trusted traveler'**
  String get trustedTraveler;

  /// No description provided for @trustedTravelerBody.
  ///
  /// In en, this message translates to:
  /// **'This traveler delivered to at least 5 different customers, has good ratings, and has a verified email and phone. It is not an identity check.'**
  String get trustedTravelerBody;

  /// No description provided for @savedWhenOnline.
  ///
  /// In en, this message translates to:
  /// **'No connection. It will be saved when you are online again.'**
  String get savedWhenOnline;

  /// No description provided for @notificationsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No notifications yet'**
  String get notificationsEmpty;

  /// No description provided for @notificationsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'News about your trips, requests and reviews shows here.'**
  String get notificationsEmptyBody;

  /// No description provided for @notificationsKept.
  ///
  /// In en, this message translates to:
  /// **'Notifications stay here for 30 days.'**
  String get notificationsKept;

  /// No description provided for @notificationsMarkAll.
  ///
  /// In en, this message translates to:
  /// **'Mark all as read'**
  String get notificationsMarkAll;

  /// No description provided for @notificationsUnread.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Notifications} =1{Notifications, 1 unread} other{Notifications, {count} unread}}'**
  String notificationsUnread(int count);

  /// No description provided for @notificationUnread.
  ///
  /// In en, this message translates to:
  /// **'Unread'**
  String get notificationUnread;

  /// No description provided for @notificationOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get notificationOpen;

  /// No description provided for @notificationBefore.
  ///
  /// In en, this message translates to:
  /// **'Before {time}'**
  String notificationBefore(String time);

  /// No description provided for @notificationSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notification settings'**
  String get notificationSettingsTitle;

  /// No description provided for @notificationSettingsBody.
  ///
  /// In en, this message translates to:
  /// **'Choose what we may send to your phone. News about your requests and reviews always shows in the app.'**
  String get notificationSettingsBody;

  /// No description provided for @notificationGroup.
  ///
  /// In en, this message translates to:
  /// **'{group, select, orders{Requests and orders} messages{Messages} reviews{Reviews and invites} tripAlerts{New trips to saved places} other{Other}}'**
  String notificationGroup(String group);

  /// No description provided for @notificationGroupHint.
  ///
  /// In en, this message translates to:
  /// **'{group, select, orders{Offers, steps, meeting points and time limits} messages{New chat messages. In the app you see them in the chat.} reviews{New reviews and friends who joined} tripAlerts{For places in your favorites. At most 1 a day for each place. When off, they do not show in the app either.} other{}}'**
  String notificationGroupHint(String group);

  /// No description provided for @notificationsNotConnected.
  ///
  /// In en, this message translates to:
  /// **'Phone notifications are not connected yet (test version). You see new notifications inside the app.'**
  String get notificationsNotConnected;

  /// No description provided for @notificationsPhoneOff.
  ///
  /// In en, this message translates to:
  /// **'Phone notifications are off. You can turn them on in the settings of your phone.'**
  String get notificationsPhoneOff;

  /// No description provided for @notificationsAskTitle.
  ///
  /// In en, this message translates to:
  /// **'Get news on your phone?'**
  String get notificationsAskTitle;

  /// No description provided for @notificationsAskBody.
  ///
  /// In en, this message translates to:
  /// **'We tell you about answers, new messages and time limits. We never show names or items on the locked screen. The app works without it too.'**
  String get notificationsAskBody;

  /// No description provided for @notificationsTurnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get notificationsTurnOn;

  /// No description provided for @inviteTitle.
  ///
  /// In en, this message translates to:
  /// **'Invite a friend'**
  String get inviteTitle;

  /// No description provided for @inviteBody.
  ///
  /// In en, this message translates to:
  /// **'Give this code to a friend. They type it when they make their profile.'**
  String get inviteBody;

  /// No description provided for @inviteNoReward.
  ///
  /// In en, this message translates to:
  /// **'There is no reward. You help more people find trips.'**
  String get inviteNoReward;

  /// No description provided for @inviteCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Your code'**
  String get inviteCodeLabel;

  /// No description provided for @inviteCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy code'**
  String get inviteCopy;

  /// No description provided for @inviteCopied.
  ///
  /// In en, this message translates to:
  /// **'Code copied.'**
  String get inviteCopied;

  /// No description provided for @inviteJoined.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No friends joined yet.} =1{1 friend joined.} other{{count} friends joined.}}'**
  String inviteJoined(int count);

  /// No description provided for @inviteOff.
  ///
  /// In en, this message translates to:
  /// **'Invites are off now.'**
  String get inviteOff;

  /// No description provided for @inviteCodeField.
  ///
  /// In en, this message translates to:
  /// **'Invite code (optional)'**
  String get inviteCodeField;

  /// No description provided for @inviteCodeHelper.
  ///
  /// In en, this message translates to:
  /// **'8 letters and numbers from a friend'**
  String get inviteCodeHelper;

  /// No description provided for @inviteCodeInvalid.
  ///
  /// In en, this message translates to:
  /// **'This does not look like a code. Check it or leave it empty.'**
  String get inviteCodeInvalid;

  /// No description provided for @inviteCodeUnknown.
  ///
  /// In en, this message translates to:
  /// **'Your profile is ready. We did not find the invite code.'**
  String get inviteCodeUnknown;

  /// No description provided for @notificationTitle.
  ///
  /// In en, this message translates to:
  /// **'{type, select, newRequest{New request} newOffer{New fee offer} offerAccepted{Request accepted} confirmOrder{Please confirm} requestRejected{Request not accepted} requestClosed{Request closed} requestExpired{Request ended} orderConfirmed{Order confirmed} itemPurchased{Item bought} travelerArriving{The traveler is here} delivered{Delivered} customerConfirmed{The customer got the item} orderExpired{Order ended} orderOnHold{Order on hold} problemOpened{A problem was reported} problemUpdate{Problem update} meetingSuggested{Meeting point} meetingAgreed{Meeting point agreed} tripStarting{Trip starting soon} offerReminder{Offer ends soon} orderReminder{Time is running out} leaveReview{How did it go?} newReview{New review} friendJoined{A friend joined} tripAlert{New trip} tripRemoved{Your trip was removed} supportReply{Bilmarra support} identityResult{Identity check} other{Notification}}'**
  String notificationTitle(String type);

  /// No description provided for @notificationBody.
  ///
  /// In en, this message translates to:
  /// **'{type, select, newRequest{Someone wants you to bring an item.} newOffer{You have a new offer to answer.} offerAccepted{The traveler will bring your item.} confirmOrder{Your offer was accepted. Confirm that you will bring the item.} requestRejected{You can ask another traveler.} requestClosed{This request was closed.} requestExpired{The time to answer is over.} orderConfirmed{The traveler will bring your item.} itemPurchased{The traveler bought your item.} travelerArriving{Check your item, then show your code.} delivered{Is everything fine? Confirm or report a problem.} customerConfirmed{The customer confirmed the delivery.} orderExpired{The time limit passed.} orderOnHold{Open the order to see what you can do.} problemOpened{Open the order to add your side.} problemUpdate{There is news about a problem on this order.} meetingSuggested{A meeting point was suggested. Do you agree?} meetingAgreed{You both agreed on the meeting point.} tripStarting{The trip starts in less than 1 hour.} offerReminder{This offer is waiting for your answer.} orderReminder{This order needs a step from you.} leaveReview{You can review for 7 days after the order is completed.} newReview{You have a new review.} friendJoined{Someone joined with your invite code.} tripAlert{There is a new trip to a place you saved.} tripRemoved{Our team removed it because it does not follow the rules.} supportReply{We answered your question.} identityResult{There is news about your identity check.} other{}}'**
  String notificationBody(String type);

  /// No description provided for @helpTitle.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get helpTitle;

  /// No description provided for @helpQuestions.
  ///
  /// In en, this message translates to:
  /// **'Common questions'**
  String get helpQuestions;

  /// No description provided for @helpWrite.
  ///
  /// In en, this message translates to:
  /// **'Write to us'**
  String get helpWrite;

  /// No description provided for @helpWriteBody.
  ///
  /// In en, this message translates to:
  /// **'Did not find your answer? Send us a question. The answer comes here in the app.'**
  String get helpWriteBody;

  /// No description provided for @helpWriteSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in to write to us'**
  String get helpWriteSignIn;

  /// No description provided for @helpMine.
  ///
  /// In en, this message translates to:
  /// **'My questions'**
  String get helpMine;

  /// No description provided for @helpMineEmpty.
  ///
  /// In en, this message translates to:
  /// **'No questions yet'**
  String get helpMineEmpty;

  /// No description provided for @helpNew.
  ///
  /// In en, this message translates to:
  /// **'New question'**
  String get helpNew;

  /// No description provided for @helpTopic.
  ///
  /// In en, this message translates to:
  /// **'What is it about?'**
  String get helpTopic;

  /// No description provided for @helpTopicName.
  ///
  /// In en, this message translates to:
  /// **'{topic, select, account{My account} order{An order} trip{A trip} safety{Safety} suspension{My suspension} other{Something else}}'**
  String helpTopicName(String topic);

  /// No description provided for @helpText.
  ///
  /// In en, this message translates to:
  /// **'Your question'**
  String get helpText;

  /// No description provided for @helpTextHint.
  ///
  /// In en, this message translates to:
  /// **'Write 10 to 1000 characters. Do not write passwords.'**
  String get helpTextHint;

  /// No description provided for @helpTextInvalid.
  ///
  /// In en, this message translates to:
  /// **'Write 10 to 1000 characters.'**
  String get helpTextInvalid;

  /// No description provided for @helpTopicRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose what it is about.'**
  String get helpTopicRequired;

  /// No description provided for @helpAboutOrder.
  ///
  /// In en, this message translates to:
  /// **'About this order: {item}'**
  String helpAboutOrder(String item);

  /// No description provided for @helpAboutOrderNoName.
  ///
  /// In en, this message translates to:
  /// **'About one of your orders'**
  String get helpAboutOrderNoName;

  /// No description provided for @helpSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get helpSend;

  /// No description provided for @helpSent.
  ///
  /// In en, this message translates to:
  /// **'Sent. We will answer here.'**
  String get helpSent;

  /// No description provided for @helpReply.
  ///
  /// In en, this message translates to:
  /// **'Write a reply'**
  String get helpReply;

  /// No description provided for @helpStatusWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for our answer'**
  String get helpStatusWaiting;

  /// No description provided for @helpStatusAnswered.
  ///
  /// In en, this message translates to:
  /// **'Answered'**
  String get helpStatusAnswered;

  /// No description provided for @helpStatusClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get helpStatusClosed;

  /// No description provided for @helpClosedNote.
  ///
  /// In en, this message translates to:
  /// **'This question is closed. You can send a new one.'**
  String get helpClosedNote;

  /// No description provided for @helpFull.
  ///
  /// In en, this message translates to:
  /// **'This question has the most messages allowed. Please send a new one.'**
  String get helpFull;

  /// No description provided for @helpFromUs.
  ///
  /// In en, this message translates to:
  /// **'Bilmarra support'**
  String get helpFromUs;

  /// No description provided for @helpFromYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get helpFromYou;

  /// No description provided for @helpOpenLimit.
  ///
  /// In en, this message translates to:
  /// **'You already have 3 open questions. Please wait for our answer first.'**
  String get helpOpenLimit;

  /// No description provided for @helpRateLimit.
  ///
  /// In en, this message translates to:
  /// **'You sent many messages today. Please try again tomorrow.'**
  String get helpRateLimit;

  /// No description provided for @helpGone.
  ///
  /// In en, this message translates to:
  /// **'This question is not available.'**
  String get helpGone;

  /// No description provided for @helpWithOrder.
  ///
  /// In en, this message translates to:
  /// **'Get help with this order'**
  String get helpWithOrder;

  /// No description provided for @suspendedTitle.
  ///
  /// In en, this message translates to:
  /// **'Your account is suspended'**
  String get suspendedTitle;

  /// No description provided for @suspendedReason.
  ///
  /// In en, this message translates to:
  /// **'{reason, select, prohibited_items{Reason: items that are not allowed.} scam{Reason: it looked like a scam.} offensive{Reason: offensive behavior.} fake_account{Reason: the account does not look real.} other{Reason: our rules were not followed.}}'**
  String suspendedReason(String reason);

  /// No description provided for @suspendedBody.
  ///
  /// In en, this message translates to:
  /// **'You cannot post trips, send requests or chat. You can still read, add your side to a problem, and write to us.'**
  String get suspendedBody;

  /// No description provided for @suspendedWrite.
  ///
  /// In en, this message translates to:
  /// **'Write to us'**
  String get suspendedWrite;

  /// No description provided for @reportPerson.
  ///
  /// In en, this message translates to:
  /// **'Report this person'**
  String get reportPerson;

  /// No description provided for @reportPersonBody.
  ///
  /// In en, this message translates to:
  /// **'Tell us what is wrong. The person will not see who reported.'**
  String get reportPersonBody;

  /// No description provided for @itemNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'This is not allowed on Bilmarra. Change the text, or see the list of items that are not allowed.'**
  String get itemNotAllowed;

  /// No description provided for @identityTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm your identity (Level 2)'**
  String get identityTitle;

  /// No description provided for @identityTestNote.
  ///
  /// In en, this message translates to:
  /// **'Test version: no document is asked for and nothing is really checked.'**
  String get identityTestNote;

  /// No description provided for @identityAsk.
  ///
  /// In en, this message translates to:
  /// **'Ask for a check'**
  String get identityAsk;

  /// No description provided for @identityPending.
  ///
  /// In en, this message translates to:
  /// **'Your check is waiting for our team.'**
  String get identityPending;

  /// No description provided for @identityRejected.
  ///
  /// In en, this message translates to:
  /// **'{reason, select, unclear{Your check was not accepted: it was not clear.} no_match{Your check was not accepted: the details did not match.} other{Your check was not accepted.}}'**
  String identityRejected(String reason);

  /// No description provided for @identityRevoked.
  ///
  /// In en, this message translates to:
  /// **'Level 2 was removed. You can ask again.'**
  String get identityRevoked;

  /// No description provided for @identitySent.
  ///
  /// In en, this message translates to:
  /// **'Sent. We will tell you the result.'**
  String get identitySent;

  /// No description provided for @faqWhatQ.
  ///
  /// In en, this message translates to:
  /// **'What is Bilmarra?'**
  String get faqWhatQ;

  /// No description provided for @faqWhatA.
  ///
  /// In en, this message translates to:
  /// **'People who are already going somewhere can bring an item for you. You agree on a small fee with them.'**
  String get faqWhatA;

  /// No description provided for @faqAskQ.
  ///
  /// In en, this message translates to:
  /// **'How do I ask for an item?'**
  String get faqAskQ;

  /// No description provided for @faqAskA.
  ///
  /// In en, this message translates to:
  /// **'Find a trip, open it and tap the request button. Write the item, your budget and the fee you offer. The traveler can accept, decline or suggest another fee.'**
  String get faqAskA;

  /// No description provided for @faqTripQ.
  ///
  /// In en, this message translates to:
  /// **'How do I bring items for others?'**
  String get faqTripQ;

  /// No description provided for @faqTripA.
  ///
  /// In en, this message translates to:
  /// **'Post your trip: where, when and how many requests you can take. You need a mobile number on your account. People then send you requests.'**
  String get faqTripA;

  /// No description provided for @faqPayQ.
  ///
  /// In en, this message translates to:
  /// **'How do we pay?'**
  String get faqPayQ;

  /// No description provided for @faqPayA.
  ///
  /// In en, this message translates to:
  /// **'Not in the app. You agree on the price and how to pay between yourselves. The amounts in the app are information only.'**
  String get faqPayA;

  /// No description provided for @faqCodeQ.
  ///
  /// In en, this message translates to:
  /// **'What is the delivery code?'**
  String get faqCodeQ;

  /// No description provided for @faqCodeA.
  ///
  /// In en, this message translates to:
  /// **'When you meet, the customer checks the item and shows a 6-digit code. The traveler types it in the app. Never send the code before you have the item.'**
  String get faqCodeA;

  /// No description provided for @faqCancelQ.
  ///
  /// In en, this message translates to:
  /// **'Can I cancel an order?'**
  String get faqCancelQ;

  /// No description provided for @faqCancelA.
  ///
  /// In en, this message translates to:
  /// **'Yes, until the traveler buys the item. After that, report a problem on the order page.'**
  String get faqCancelA;

  /// No description provided for @faqProblemQ.
  ///
  /// In en, this message translates to:
  /// **'Something is wrong with my order'**
  String get faqProblemQ;

  /// No description provided for @faqProblemA.
  ///
  /// In en, this message translates to:
  /// **'Open the order and report a problem. After delivery you have 24 hours. The order waits while our team looks at both sides.'**
  String get faqProblemA;

  /// No description provided for @faqItemsQ.
  ///
  /// In en, this message translates to:
  /// **'Which items are not allowed?'**
  String get faqItemsQ;

  /// No description provided for @faqItemsA.
  ///
  /// In en, this message translates to:
  /// **'For example drugs, weapons, alcohol, tobacco, vapes, prescription medicine and fake goods. The full list is on the page of items that are not allowed.'**
  String get faqItemsA;

  /// No description provided for @faqPhoneQ.
  ///
  /// In en, this message translates to:
  /// **'Can others see my phone number?'**
  String get faqPhoneQ;

  /// No description provided for @faqPhoneA.
  ///
  /// In en, this message translates to:
  /// **'No. The other person sees it only if you tap to share it in the chat of an order. You can stop sharing.'**
  String get faqPhoneA;

  /// No description provided for @faqReportQ.
  ///
  /// In en, this message translates to:
  /// **'How do I block or report someone?'**
  String get faqReportQ;

  /// No description provided for @faqReportA.
  ///
  /// In en, this message translates to:
  /// **'Open the chat to block or report. You can also report a trip, a review or a profile. The other person does not see who reported.'**
  String get faqReportA;

  /// No description provided for @faqLevelsQ.
  ///
  /// In en, this message translates to:
  /// **'What do the levels and the badge mean?'**
  String get faqLevelsQ;

  /// No description provided for @faqLevelsA.
  ///
  /// In en, this message translates to:
  /// **'Level 1: the email and the mobile number are confirmed. \"Trusted traveler\": delivered to at least 5 different customers with good ratings.'**
  String get faqLevelsA;

  /// No description provided for @faqDeleteQ.
  ///
  /// In en, this message translates to:
  /// **'How do I delete my account?'**
  String get faqDeleteQ;

  /// No description provided for @faqDeleteA.
  ///
  /// In en, this message translates to:
  /// **'Profile, then Account and security, then Delete account. Your profile, trips and messages are removed.'**
  String get faqDeleteA;

  /// No description provided for @helpSeeItems.
  ///
  /// In en, this message translates to:
  /// **'See the items that are not allowed'**
  String get helpSeeItems;

  /// No description provided for @detailsTimesOnlyRounded.
  ///
  /// In en, this message translates to:
  /// **'Times are rounded to the hour.'**
  String get detailsTimesOnlyRounded;

  /// No description provided for @profileContactNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'No phone numbers, emails, links or social media names in your name or bio.'**
  String get profileContactNotAllowed;

  /// No description provided for @helpConfirmFirst.
  ///
  /// In en, this message translates to:
  /// **'Confirm your email or phone number first. Then we can answer you.'**
  String get helpConfirmFirst;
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
