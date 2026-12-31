import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'admin_localizations_ar.dart';
import 'admin_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AdminLocalizations
/// returned by `AdminLocalizations.of(context)`.
///
/// Applications need to include `AdminLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/admin_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AdminLocalizations.localizationsDelegates,
///   supportedLocales: AdminLocalizations.supportedLocales,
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
/// be consistent with the languages listed in the AdminLocalizations.supportedLocales
/// property.
abstract class AdminLocalizations {
  AdminLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AdminLocalizations of(BuildContext context) {
    return Localizations.of<AdminLocalizations>(context, AdminLocalizations)!;
  }

  static const LocalizationsDelegate<AdminLocalizations> delegate =
      _AdminLocalizationsDelegate();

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

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Bilmarra dashboard'**
  String get appTitle;

  /// No description provided for @signInTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to the dashboard'**
  String get signInTitle;

  /// No description provided for @signInBody.
  ///
  /// In en, this message translates to:
  /// **'Only for the Bilmarra team.'**
  String get signInBody;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @fieldRequired.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get fieldRequired;

  /// No description provided for @signInWrong.
  ///
  /// In en, this message translates to:
  /// **'The email or password is wrong.'**
  String get signInWrong;

  /// No description provided for @signInTooMany.
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Please wait and try again.'**
  String get signInTooMany;

  /// No description provided for @noAccess.
  ///
  /// In en, this message translates to:
  /// **'This account cannot use the dashboard.'**
  String get noAccess;

  /// No description provided for @sessionEnded.
  ///
  /// In en, this message translates to:
  /// **'Please sign in again.'**
  String get sessionEnded;

  /// No description provided for @testBanner.
  ///
  /// In en, this message translates to:
  /// **'Test servers: no real people and no real data.'**
  String get testBanner;

  /// No description provided for @menu.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get menu;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get language;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark mode'**
  String get themeDark;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light mode'**
  String get themeLight;

  /// No description provided for @navOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get navOverview;

  /// No description provided for @navReports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get navReports;

  /// No description provided for @navProblems.
  ///
  /// In en, this message translates to:
  /// **'Problems'**
  String get navProblems;

  /// No description provided for @navSignals.
  ///
  /// In en, this message translates to:
  /// **'To check'**
  String get navSignals;

  /// No description provided for @signalText.
  ///
  /// In en, this message translates to:
  /// **'{kind, select, reported{{count} different people reported this person in 30 days} blocked{{count} different people blocked this person in 30 days} problems{{count} people opened a problem against this person in 30 days} cancelled{Cancelled {count} of {total} ended orders in 30 days} same_person{{count} of {total} completed orders in 30 days were with the same person} refused_texts{{count} texts with contact details or blocked words were refused in 7 days} wrong_codes{{count} wrong delivery codes in 7 days} other{Something to look at: {count}}}'**
  String signalText(String kind, int count, int total);

  /// No description provided for @signalsHelp.
  ///
  /// In en, this message translates to:
  /// **'Facts, not proof. Nothing happens to a person here until you decide. Reports, blocks and problems count only from people with a confirmed phone. The list is made once a day.'**
  String get signalsHelp;

  /// No description provided for @signalsSince.
  ///
  /// In en, this message translates to:
  /// **'Counted since you last looked: {date}'**
  String signalsSince(String date);

  /// No description provided for @signalLookedOn.
  ///
  /// In en, this message translates to:
  /// **'Looked at on {date}'**
  String signalLookedOn(String date);

  /// No description provided for @signalLooked.
  ///
  /// In en, this message translates to:
  /// **'Looked at'**
  String get signalLooked;

  /// No description provided for @signalLookedHelp.
  ///
  /// In en, this message translates to:
  /// **'The person leaves the \"To check\" page. They come back only when enough new things happen.'**
  String get signalLookedHelp;

  /// No description provided for @reportLate.
  ///
  /// In en, this message translates to:
  /// **'Open for more than 90 days'**
  String get reportLate;

  /// No description provided for @navUsers.
  ///
  /// In en, this message translates to:
  /// **'Users'**
  String get navUsers;

  /// No description provided for @navTrips.
  ///
  /// In en, this message translates to:
  /// **'Trips'**
  String get navTrips;

  /// No description provided for @navRequests.
  ///
  /// In en, this message translates to:
  /// **'Requests and orders'**
  String get navRequests;

  /// No description provided for @navSupport.
  ///
  /// In en, this message translates to:
  /// **'Support'**
  String get navSupport;

  /// No description provided for @navIdentity.
  ///
  /// In en, this message translates to:
  /// **'Identity checks'**
  String get navIdentity;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @navLog.
  ///
  /// In en, this message translates to:
  /// **'Activity log'**
  String get navLog;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @loadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get loadMore;

  /// No description provided for @empty.
  ///
  /// In en, this message translates to:
  /// **'Nothing here'**
  String get empty;

  /// No description provided for @allStatuses.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get allStatuses;

  /// No description provided for @dates.
  ///
  /// In en, this message translates to:
  /// **'Dates'**
  String get dates;

  /// No description provided for @clearDates.
  ///
  /// In en, this message translates to:
  /// **'Clear dates'**
  String get clearDates;

  /// No description provided for @dateRange.
  ///
  /// In en, this message translates to:
  /// **'{from} to {to}'**
  String dateRange(String from, String to);

  /// No description provided for @onlyPerson.
  ///
  /// In en, this message translates to:
  /// **'Only about: {name}'**
  String onlyPerson(String name);

  /// No description provided for @removeFilter.
  ///
  /// In en, this message translates to:
  /// **'Remove filter'**
  String get removeFilter;

  /// No description provided for @days.
  ///
  /// In en, this message translates to:
  /// **'{count} days'**
  String days(int count);

  /// No description provided for @waitingTitle.
  ///
  /// In en, this message translates to:
  /// **'Waiting for you'**
  String get waitingTitle;

  /// No description provided for @waitingNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing is waiting'**
  String get waitingNone;

  /// No description provided for @waitingOldest.
  ///
  /// In en, this message translates to:
  /// **'Oldest: {time}'**
  String waitingOldest(String time);

  /// No description provided for @numbersTitle.
  ///
  /// In en, this message translates to:
  /// **'Numbers'**
  String get numbersTitle;

  /// No description provided for @numberUsers.
  ///
  /// In en, this message translates to:
  /// **'Registered users'**
  String get numberUsers;

  /// No description provided for @numberTravelers.
  ///
  /// In en, this message translates to:
  /// **'Active travelers'**
  String get numberTravelers;

  /// No description provided for @numberTravelersHelp.
  ///
  /// In en, this message translates to:
  /// **'Published a trip in the last 30 days'**
  String get numberTravelersHelp;

  /// No description provided for @numberOpenTrips.
  ///
  /// In en, this message translates to:
  /// **'Trips open now'**
  String get numberOpenTrips;

  /// No description provided for @numberNewTrips.
  ///
  /// In en, this message translates to:
  /// **'New trips'**
  String get numberNewTrips;

  /// No description provided for @numberOrders.
  ///
  /// In en, this message translates to:
  /// **'Completed orders'**
  String get numberOrders;

  /// No description provided for @numberInvited.
  ///
  /// In en, this message translates to:
  /// **'Joined by invite'**
  String get numberInvited;

  /// No description provided for @numberNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get numberNow;

  /// No description provided for @numberInRange.
  ///
  /// In en, this message translates to:
  /// **'In the last {count} days'**
  String numberInRange(int count);

  /// No description provided for @newUsersDaily.
  ///
  /// In en, this message translates to:
  /// **'New users per day'**
  String get newUsersDaily;

  /// No description provided for @newUsersWeekly.
  ///
  /// In en, this message translates to:
  /// **'New users per week'**
  String get newUsersWeekly;

  /// No description provided for @newUsersTotal.
  ///
  /// In en, this message translates to:
  /// **'{count} in total'**
  String newUsersTotal(int count);

  /// No description provided for @chartPoint.
  ///
  /// In en, this message translates to:
  /// **'{date}: {count}'**
  String chartPoint(String date, int count);

  /// No description provided for @showTable.
  ///
  /// In en, this message translates to:
  /// **'Show as a table'**
  String get showTable;

  /// No description provided for @showChart.
  ///
  /// In en, this message translates to:
  /// **'Show as a chart'**
  String get showChart;

  /// No description provided for @sampleLeftOut.
  ///
  /// In en, this message translates to:
  /// **'Sample data is not counted. Days are Qatar days.'**
  String get sampleLeftOut;

  /// No description provided for @unnamed.
  ///
  /// In en, this message translates to:
  /// **'No name'**
  String get unnamed;

  /// No description provided for @deletedPerson.
  ///
  /// In en, this message translates to:
  /// **'Deleted account'**
  String get deletedPerson;

  /// No description provided for @targetName.
  ///
  /// In en, this message translates to:
  /// **'{type, select, trip{Trip} conversation{Chat} review{Review} user{Person} request{Request} other{Other}}'**
  String targetName(String type);

  /// No description provided for @statusName.
  ///
  /// In en, this message translates to:
  /// **'{status, select, looked{Looked at} open{Waiting} resolved{Resolved} dismissed{Dismissed} waiting{Waiting for us} answered{Answered} closed{Closed} pending{Waiting} approved{Approved} rejected{Not accepted} revoked{Taken back} published{Published} active{Active} completed{Completed} cancelled{Cancelled} expired{Expired} submitted{Sent} reviewing{Seen} negotiating{Talking about the fee} quote_accepted{Fee agreed} traveler_accepted{Confirmed} shopping{Shopping} item_purchased{Item bought} ready_for_handover{Ready to hand over} delivered{Delivered} customer_confirmed{Customer confirmed} disputed{On hold} hidden{Hidden} suspended{Suspended} accepted{Accepted} replaced{Replaced} declined{Declined} countered{Answered with another fee} admin_completed{Decided: completed} admin_cancelled{Decided: cancelled} withdrawn{Taken back by the person} other{Unknown}}'**
  String statusName(String status);

  /// No description provided for @reasonName.
  ///
  /// In en, this message translates to:
  /// **'{reason, select, prohibited_item{Prohibited item} prohibited_items{Prohibited items} scam{Scam} contact_info{Contact details} offensive{Offensive} fake_account{Fake account} false_review{False review} mistake{It was a mistake} unclear{Not clear} no_match{Details do not match} not_received{Not received} wrong_item{Wrong item} damaged{Damaged} no_show{Did not come} payment{Payment} no_answer{No answer} account_deleted{Account deleted} blocked{Blocked} closed{Closed by the system} by_customer{Cancelled by the customer} by_traveler{Cancelled by the traveler} order_expired{Time limit passed} admin_decision{Decided by the team} late{Time limit passed} on_hold{Put on hold by the system} trip_full{The trip is full} trip_cancelled{The trip was cancelled} trip_closed{The trip ended} offer_expired{The offer ran out of time} declined{Declined by the other person} other{Other}}'**
  String reasonName(String reason);

  /// No description provided for @actionName.
  ///
  /// In en, this message translates to:
  /// **'{action, select, looked_at_signal{Looked at a person to check} suspend{Suspended} lift_suspension{Suspension lifted} suspended{Suspended} lifted{Suspension lifted} clear_photo{Photo removed} clear_bio{Bio removed} cancel_trip{Trip removed} cancel_request{Request cancelled} decide_report{Report decided} resolve_dispute{Problem decided} hide_review{Review hidden} show_review{Review shown again} identity_approve{Identity approved} identity_reject{Identity not accepted} identity_revoke{Level 2 taken back} answer_support{Support answered} close_support{Support closed} update_words{Blocked words changed} update_settings{Settings changed} view_photo{Looked at a photo} view_contact{Looked at contact details} view_report{Looked at a report} view_problem{Looked at a problem} view_request{Looked at a request} view_support{Looked at a question} view_identity{Looked at an identity check} search_by_phone{Searched by phone} search_by_email{Searched by email} make_admin{Admin right given} remove_admin{Admin right removed} remove_rejoin_block{Block taken off a phone or email} other{Other}}'**
  String actionName(String action);

  /// No description provided for @topicName.
  ///
  /// In en, this message translates to:
  /// **'{topic, select, account{Account} order{Order} trip{Trip} safety{Safety} suspension{Suspended account} other{Other}}'**
  String topicName(String topic);

  /// No description provided for @logTarget.
  ///
  /// In en, this message translates to:
  /// **'On: {target}'**
  String logTarget(String target);

  /// No description provided for @loadMoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load more. Please try again.'**
  String get loadMoreFailed;

  /// No description provided for @fieldLevel.
  ///
  /// In en, this message translates to:
  /// **'Account level'**
  String get fieldLevel;

  /// No description provided for @accountFrom.
  ///
  /// In en, this message translates to:
  /// **'Account from {date}'**
  String accountFrom(String date);

  /// No description provided for @pageMissing.
  ///
  /// In en, this message translates to:
  /// **'This page does not exist.'**
  String get pageMissing;

  /// No description provided for @startFailed.
  ///
  /// In en, this message translates to:
  /// **'The dashboard could not start. Check that the emulators run on this PC, then reload.'**
  String get startFailed;

  /// No description provided for @notInRelease.
  ///
  /// In en, this message translates to:
  /// **'This dashboard runs only on test servers for now.'**
  String get notInRelease;

  /// No description provided for @roleName.
  ///
  /// In en, this message translates to:
  /// **'{role, select, customer{Customer} traveler{Traveler} system{System} admin{Admin} other{Unknown}}'**
  String roleName(String role);

  /// No description provided for @customer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get customer;

  /// No description provided for @traveler.
  ///
  /// In en, this message translates to:
  /// **'Traveler'**
  String get traveler;

  /// No description provided for @reporter.
  ///
  /// In en, this message translates to:
  /// **'Reported by'**
  String get reporter;

  /// No description provided for @reported.
  ///
  /// In en, this message translates to:
  /// **'Reported person'**
  String get reported;

  /// No description provided for @bySystem.
  ///
  /// In en, this message translates to:
  /// **'Found by the word list'**
  String get bySystem;

  /// No description provided for @wordsFound.
  ///
  /// In en, this message translates to:
  /// **'Words found: {words}'**
  String wordsFound(String words);

  /// No description provided for @reportTitle.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get reportTitle;

  /// No description provided for @problemTitle.
  ///
  /// In en, this message translates to:
  /// **'Problem'**
  String get problemTitle;

  /// No description provided for @requestTitle.
  ///
  /// In en, this message translates to:
  /// **'Request'**
  String get requestTitle;

  /// No description provided for @tripTitle.
  ///
  /// In en, this message translates to:
  /// **'Trip'**
  String get tripTitle;

  /// No description provided for @userTitle.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get userTitle;

  /// No description provided for @supportTitle.
  ///
  /// In en, this message translates to:
  /// **'Question'**
  String get supportTitle;

  /// No description provided for @identityTitle.
  ///
  /// In en, this message translates to:
  /// **'Identity check'**
  String get identityTitle;

  /// No description provided for @theirNote.
  ///
  /// In en, this message translates to:
  /// **'Their note'**
  String get theirNote;

  /// No description provided for @differentReporters.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nobody reported them} one{1 person reported them} other{{count} different people reported them}}'**
  String differentReporters(int count);

  /// No description provided for @reporterAccounts.
  ///
  /// In en, this message translates to:
  /// **'Their accounts are from: {dates}'**
  String reporterAccounts(String dates);

  /// No description provided for @evidenceTitle.
  ///
  /// In en, this message translates to:
  /// **'Copy made at that time'**
  String get evidenceTitle;

  /// No description provided for @evidenceNone.
  ///
  /// In en, this message translates to:
  /// **'No text was copied'**
  String get evidenceNone;

  /// No description provided for @evidenceAtDeletion.
  ///
  /// In en, this message translates to:
  /// **'Chat when the account was deleted'**
  String get evidenceAtDeletion;

  /// No description provided for @evidenceChat.
  ///
  /// In en, this message translates to:
  /// **'Last chat messages'**
  String get evidenceChat;

  /// No description provided for @photoMessage.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get photoMessage;

  /// No description provided for @phoneMessage.
  ///
  /// In en, this message translates to:
  /// **'Shared a phone number (not copied)'**
  String get phoneMessage;

  /// No description provided for @showPhoto.
  ///
  /// In en, this message translates to:
  /// **'Show photo'**
  String get showPhoto;

  /// No description provided for @showPhotoNote.
  ///
  /// In en, this message translates to:
  /// **'Each look is written in the log'**
  String get showPhotoNote;

  /// No description provided for @photoGone.
  ///
  /// In en, this message translates to:
  /// **'The photo is not there any more'**
  String get photoGone;

  /// No description provided for @openTarget.
  ///
  /// In en, this message translates to:
  /// **'Open what was reported'**
  String get openTarget;

  /// No description provided for @reviewState.
  ///
  /// In en, this message translates to:
  /// **'The review is now: {state}'**
  String reviewState(String state);

  /// No description provided for @hideReview.
  ///
  /// In en, this message translates to:
  /// **'Hide the review'**
  String get hideReview;

  /// No description provided for @showReview.
  ///
  /// In en, this message translates to:
  /// **'Show the review again'**
  String get showReview;

  /// No description provided for @decideTitle.
  ///
  /// In en, this message translates to:
  /// **'Decide'**
  String get decideTitle;

  /// No description provided for @decideResolved.
  ///
  /// In en, this message translates to:
  /// **'Mark as resolved'**
  String get decideResolved;

  /// No description provided for @decideDismissed.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get decideDismissed;

  /// No description provided for @decideHelp.
  ///
  /// In en, this message translates to:
  /// **'This closes the report only. Suspend the person or remove the content first if you need to.'**
  String get decideHelp;

  /// No description provided for @problemCompleted.
  ///
  /// In en, this message translates to:
  /// **'Finish the order as completed'**
  String get problemCompleted;

  /// No description provided for @problemCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancel the order'**
  String get problemCancelled;

  /// No description provided for @problemClose.
  ///
  /// In en, this message translates to:
  /// **'Close the problem'**
  String get problemClose;

  /// No description provided for @problemHelp.
  ///
  /// In en, this message translates to:
  /// **'Both people are told that there is news. Your note stays in the log only. You cannot change this later.'**
  String get problemHelp;

  /// No description provided for @problemEnded.
  ///
  /// In en, this message translates to:
  /// **'This order already ended. You only close the problem.'**
  String get problemEnded;

  /// No description provided for @customerSide.
  ///
  /// In en, this message translates to:
  /// **'What the customer says'**
  String get customerSide;

  /// No description provided for @travelerSide.
  ///
  /// In en, this message translates to:
  /// **'What the traveler says'**
  String get travelerSide;

  /// No description provided for @noSide.
  ///
  /// In en, this message translates to:
  /// **'Nothing written yet'**
  String get noSide;

  /// No description provided for @agreedFee.
  ///
  /// In en, this message translates to:
  /// **'Agreed fee (information only)'**
  String get agreedFee;

  /// No description provided for @beforeProblem.
  ///
  /// In en, this message translates to:
  /// **'Before the problem'**
  String get beforeProblem;

  /// No description provided for @itemTitle.
  ///
  /// In en, this message translates to:
  /// **'Item'**
  String get itemTitle;

  /// No description provided for @itemQuantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get itemQuantity;

  /// No description provided for @itemBrand.
  ///
  /// In en, this message translates to:
  /// **'Brand'**
  String get itemBrand;

  /// No description provided for @itemPrice.
  ///
  /// In en, this message translates to:
  /// **'Expected price'**
  String get itemPrice;

  /// No description provided for @itemBudget.
  ///
  /// In en, this message translates to:
  /// **'Highest budget'**
  String get itemBudget;

  /// No description provided for @itemLink.
  ///
  /// In en, this message translates to:
  /// **'Link (not opened from here)'**
  String get itemLink;

  /// No description provided for @itemInstructions.
  ///
  /// In en, this message translates to:
  /// **'Instructions'**
  String get itemInstructions;

  /// No description provided for @itemDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get itemDescription;

  /// No description provided for @historyTitle.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get historyTitle;

  /// No description provided for @offersTitle.
  ///
  /// In en, this message translates to:
  /// **'Fee offers'**
  String get offersTitle;

  /// No description provided for @historyLine.
  ///
  /// In en, this message translates to:
  /// **'{status} ({role})'**
  String historyLine(String status, String role);

  /// No description provided for @meetingTitle.
  ///
  /// In en, this message translates to:
  /// **'Meeting point'**
  String get meetingTitle;

  /// No description provided for @statusLabel.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get statusLabel;

  /// No description provided for @createdLabel.
  ///
  /// In en, this message translates to:
  /// **'Created'**
  String get createdLabel;

  /// No description provided for @closedLabel.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get closedLabel;

  /// No description provided for @deadlineLabel.
  ///
  /// In en, this message translates to:
  /// **'Time limit'**
  String get deadlineLabel;

  /// No description provided for @openProblem.
  ///
  /// In en, this message translates to:
  /// **'Open the problem'**
  String get openProblem;

  /// No description provided for @openTrip.
  ///
  /// In en, this message translates to:
  /// **'Open the trip'**
  String get openTrip;

  /// No description provided for @openRequest.
  ///
  /// In en, this message translates to:
  /// **'Open the request'**
  String get openRequest;

  /// No description provided for @cancelRequest.
  ///
  /// In en, this message translates to:
  /// **'Cancel this request'**
  String get cancelRequest;

  /// No description provided for @cancelRequestHelp.
  ///
  /// In en, this message translates to:
  /// **'Possible until the item is bought. Both people see only \"closed\".'**
  String get cancelRequestHelp;

  /// No description provided for @tripDeparture.
  ///
  /// In en, this message translates to:
  /// **'Leaves'**
  String get tripDeparture;

  /// No description provided for @tripReturn.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get tripReturn;

  /// No description provided for @tripArea.
  ///
  /// In en, this message translates to:
  /// **'Starts in'**
  String get tripArea;

  /// No description provided for @tripPlaces.
  ///
  /// In en, this message translates to:
  /// **'Places taken'**
  String get tripPlaces;

  /// No description provided for @tripPlacesValue.
  ///
  /// In en, this message translates to:
  /// **'{taken} of {max}'**
  String tripPlacesValue(int taken, int max);

  /// No description provided for @tripMinFee.
  ///
  /// In en, this message translates to:
  /// **'Lowest fee'**
  String get tripMinFee;

  /// No description provided for @tripNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get tripNotes;

  /// No description provided for @tripRequests.
  ///
  /// In en, this message translates to:
  /// **'Requests on this trip'**
  String get tripRequests;

  /// No description provided for @removeTrip.
  ///
  /// In en, this message translates to:
  /// **'Remove this trip'**
  String get removeTrip;

  /// No description provided for @removeTripHelp.
  ///
  /// In en, this message translates to:
  /// **'The traveler is told that the trip was removed. Customers see only \"closed\". Not possible when an item was already bought.'**
  String get removeTripHelp;

  /// No description provided for @cancelledByUs.
  ///
  /// In en, this message translates to:
  /// **'Removed by the team or the system'**
  String get cancelledByUs;

  /// No description provided for @sample.
  ///
  /// In en, this message translates to:
  /// **'Sample data'**
  String get sample;

  /// No description provided for @searchLabel.
  ///
  /// In en, this message translates to:
  /// **'Email, mobile number, id, or the start of a name'**
  String get searchLabel;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearSearch;

  /// No description provided for @onlySuspended.
  ///
  /// In en, this message translates to:
  /// **'Suspended only'**
  String get onlySuspended;

  /// No description provided for @level.
  ///
  /// In en, this message translates to:
  /// **'Level {level}'**
  String level(int level);

  /// No description provided for @trusted.
  ///
  /// In en, this message translates to:
  /// **'Trusted traveler'**
  String get trusted;

  /// No description provided for @ratingTraveler.
  ///
  /// In en, this message translates to:
  /// **'Rating as traveler'**
  String get ratingTraveler;

  /// No description provided for @ratingCustomer.
  ///
  /// In en, this message translates to:
  /// **'Rating as customer'**
  String get ratingCustomer;

  /// No description provided for @ratingValue.
  ///
  /// In en, this message translates to:
  /// **'{avg} ({count})'**
  String ratingValue(String avg, int count);

  /// No description provided for @ratingNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get ratingNone;

  /// No description provided for @bio.
  ///
  /// In en, this message translates to:
  /// **'Bio'**
  String get bio;

  /// No description provided for @joined.
  ///
  /// In en, this message translates to:
  /// **'Joined'**
  String get joined;

  /// No description provided for @city.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get city;

  /// No description provided for @factsTitle.
  ///
  /// In en, this message translates to:
  /// **'Facts'**
  String get factsTitle;

  /// No description provided for @factsHelp.
  ///
  /// In en, this message translates to:
  /// **'Numbers only. Nothing happens by itself.'**
  String get factsHelp;

  /// No description provided for @factTrips.
  ///
  /// In en, this message translates to:
  /// **'Trips'**
  String get factTrips;

  /// No description provided for @factAsCustomer.
  ///
  /// In en, this message translates to:
  /// **'Requests sent'**
  String get factAsCustomer;

  /// No description provided for @factAsTraveler.
  ///
  /// In en, this message translates to:
  /// **'Requests received'**
  String get factAsTraveler;

  /// No description provided for @factCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed orders'**
  String get factCompleted;

  /// No description provided for @factCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled orders'**
  String get factCancelled;

  /// No description provided for @factProblemsBy.
  ///
  /// In en, this message translates to:
  /// **'Problems they opened'**
  String get factProblemsBy;

  /// No description provided for @factProblemsAgainst.
  ///
  /// In en, this message translates to:
  /// **'Problems others opened'**
  String get factProblemsAgainst;

  /// No description provided for @factReports.
  ///
  /// In en, this message translates to:
  /// **'Reports about them'**
  String get factReports;

  /// No description provided for @factReporters.
  ///
  /// In en, this message translates to:
  /// **'Different reporters'**
  String get factReporters;

  /// No description provided for @factBlocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked by others'**
  String get factBlocked;

  /// No description provided for @factSamePerson.
  ///
  /// In en, this message translates to:
  /// **'Most completed orders with one person'**
  String get factSamePerson;

  /// No description provided for @contactTitle.
  ///
  /// In en, this message translates to:
  /// **'Contact details'**
  String get contactTitle;

  /// No description provided for @contactShow.
  ///
  /// In en, this message translates to:
  /// **'Show email and phone'**
  String get contactShow;

  /// No description provided for @contactHelp.
  ///
  /// In en, this message translates to:
  /// **'Hidden until you need them. Each look is written in the log.'**
  String get contactHelp;

  /// No description provided for @phone.
  ///
  /// In en, this message translates to:
  /// **'Mobile number'**
  String get phone;

  /// No description provided for @notSet.
  ///
  /// In en, this message translates to:
  /// **'Not added'**
  String get notSet;

  /// No description provided for @accountActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get accountActive;

  /// No description provided for @suspendedSince.
  ///
  /// In en, this message translates to:
  /// **'Suspended: {reason}'**
  String suspendedSince(String reason);

  /// No description provided for @cleanupDone.
  ///
  /// In en, this message translates to:
  /// **'Open trips and requests are closed'**
  String get cleanupDone;

  /// No description provided for @cleanupRunning.
  ///
  /// In en, this message translates to:
  /// **'Closing open trips and requests. Refresh in a moment.'**
  String get cleanupRunning;

  /// No description provided for @suspend.
  ///
  /// In en, this message translates to:
  /// **'Suspend'**
  String get suspend;

  /// No description provided for @suspendHelp.
  ///
  /// In en, this message translates to:
  /// **'Open trips and requests are closed, and bought orders go on hold. The person sees the reason, not your note.'**
  String get suspendHelp;

  /// No description provided for @lift.
  ///
  /// In en, this message translates to:
  /// **'Lift the suspension'**
  String get lift;

  /// No description provided for @liftHelp.
  ///
  /// In en, this message translates to:
  /// **'The person can use the app again. Closed trips and requests do not come back.'**
  String get liftHelp;

  /// No description provided for @clearPhoto.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get clearPhoto;

  /// No description provided for @clearBio.
  ///
  /// In en, this message translates to:
  /// **'Remove bio'**
  String get clearBio;

  /// No description provided for @clearHelp.
  ///
  /// In en, this message translates to:
  /// **'It is removed from the profile. This cannot be undone.'**
  String get clearHelp;

  /// No description provided for @revokeLevel.
  ///
  /// In en, this message translates to:
  /// **'Take back Level 2'**
  String get revokeLevel;

  /// No description provided for @sanctionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Suspensions so far'**
  String get sanctionsTitle;

  /// No description provided for @sanctionsNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get sanctionsNone;

  /// No description provided for @seeReports.
  ///
  /// In en, this message translates to:
  /// **'Reports about them'**
  String get seeReports;

  /// No description provided for @seeTrips.
  ///
  /// In en, this message translates to:
  /// **'Their trips'**
  String get seeTrips;

  /// No description provided for @seeAsCustomer.
  ///
  /// In en, this message translates to:
  /// **'As customer'**
  String get seeAsCustomer;

  /// No description provided for @seeAsTraveler.
  ///
  /// In en, this message translates to:
  /// **'As traveler'**
  String get seeAsTraveler;

  /// No description provided for @seeLog.
  ///
  /// In en, this message translates to:
  /// **'Log'**
  String get seeLog;

  /// No description provided for @answer.
  ///
  /// In en, this message translates to:
  /// **'Your answer'**
  String get answer;

  /// No description provided for @answerHelp.
  ///
  /// In en, this message translates to:
  /// **'The person sees \"Bilmarra support\", never your name.'**
  String get answerHelp;

  /// No description provided for @send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// No description provided for @closeQuestion.
  ///
  /// In en, this message translates to:
  /// **'Close the question'**
  String get closeQuestion;

  /// No description provided for @closeQuestionHelp.
  ///
  /// In en, this message translates to:
  /// **'The person can still read it, but cannot write on it.'**
  String get closeQuestionHelp;

  /// No description provided for @team.
  ///
  /// In en, this message translates to:
  /// **'Bilmarra support'**
  String get team;

  /// No description provided for @identityTest.
  ///
  /// In en, this message translates to:
  /// **'Test version: nothing was really checked. No real provider is chosen yet.'**
  String get identityTest;

  /// No description provided for @approve.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get approve;

  /// No description provided for @approveHelp.
  ///
  /// In en, this message translates to:
  /// **'The person gets Level 2.'**
  String get approveHelp;

  /// No description provided for @reject.
  ///
  /// In en, this message translates to:
  /// **'Do not accept'**
  String get reject;

  /// No description provided for @rejectHelp.
  ///
  /// In en, this message translates to:
  /// **'The person sees the reason and can ask again.'**
  String get rejectHelp;

  /// No description provided for @revokeHelp.
  ///
  /// In en, this message translates to:
  /// **'The person goes back to the level of the account.'**
  String get revokeHelp;

  /// No description provided for @reason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get reason;

  /// No description provided for @note.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get note;

  /// No description provided for @noteRequired.
  ///
  /// In en, this message translates to:
  /// **'Note (needed, 5 to 500 characters)'**
  String get noteRequired;

  /// No description provided for @noteOptional.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get noteOptional;

  /// No description provided for @noteWarning.
  ///
  /// In en, this message translates to:
  /// **'Only for the team, kept in the log. Do not write names, phone numbers, emails or messages.'**
  String get noteWarning;

  /// No description provided for @noteInvalid.
  ///
  /// In en, this message translates to:
  /// **'Write 5 to 500 characters.'**
  String get noteInvalid;

  /// No description provided for @chooseReason.
  ///
  /// In en, this message translates to:
  /// **'Choose a reason.'**
  String get chooseReason;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get cancel;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done. It is in the log.'**
  String get done;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @inviteSwitch.
  ///
  /// In en, this message translates to:
  /// **'Invite codes'**
  String get inviteSwitch;

  /// No description provided for @inviteSwitchHelp.
  ///
  /// In en, this message translates to:
  /// **'When off, nobody can see or use a code.'**
  String get inviteSwitchHelp;

  /// No description provided for @wordsTitle.
  ///
  /// In en, this message translates to:
  /// **'Blocked words'**
  String get wordsTitle;

  /// No description provided for @wordsHelp.
  ///
  /// In en, this message translates to:
  /// **'One word or short phrase per line. Arabic and English. This is a first filter, not legal advice: some words can be missed, and some can hit a harmless item.'**
  String get wordsHelp;

  /// No description provided for @wordsRefuse.
  ///
  /// In en, this message translates to:
  /// **'Refuse: the request, trip, name or bio is stopped'**
  String get wordsRefuse;

  /// No description provided for @wordsCheck.
  ///
  /// In en, this message translates to:
  /// **'Check: it goes through and you get a report'**
  String get wordsCheck;

  /// No description provided for @wordsBadLine.
  ///
  /// In en, this message translates to:
  /// **'Line {line}: write 2 to 40 characters, with at least one letter.'**
  String wordsBadLine(int line);

  /// No description provided for @wordsTooMany.
  ///
  /// In en, this message translates to:
  /// **'At most 500 lines.'**
  String get wordsTooMany;

  /// No description provided for @tripStatusName.
  ///
  /// In en, this message translates to:
  /// **'{status, select, published{Published} active{Active} completed{Completed} cancelled{Cancelled} expired{Expired} other{Unknown}}'**
  String tripStatusName(String status);

  /// No description provided for @logWord.
  ///
  /// In en, this message translates to:
  /// **'{word, select, on{On} off{Off} set{Filled} empty{Empty} refuse{Refuse list} check{Check list} level{level} admin{Admin} none{None} other{Unknown}}'**
  String logWord(String word);

  /// No description provided for @policyName.
  ///
  /// In en, this message translates to:
  /// **'{policy, select, terms{Terms of use} privacy{Privacy policy} guidelines{Community guidelines} other{Policy}}'**
  String policyName(String policy);

  /// No description provided for @goBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get goBack;

  /// No description provided for @ownRow.
  ///
  /// In en, this message translates to:
  /// **'About your own account. You cannot open it.'**
  String get ownRow;

  /// No description provided for @rejoinTitle.
  ///
  /// In en, this message translates to:
  /// **'Suspended people who come back'**
  String get rejoinTitle;

  /// No description provided for @rejoinHelp.
  ///
  /// In en, this message translates to:
  /// **'When a suspended person deletes the account, the same phone number and email cannot open a new account for 12 months. A phone number can get a new owner. If that person writes to you, take the block off here.'**
  String get rejoinHelp;

  /// No description provided for @rejoinContact.
  ///
  /// In en, this message translates to:
  /// **'Phone number or email'**
  String get rejoinContact;

  /// No description provided for @rejoinInvalid.
  ///
  /// In en, this message translates to:
  /// **'Write a phone number, for example 5512 3456, or an email.'**
  String get rejoinInvalid;

  /// No description provided for @rejoinRemove.
  ///
  /// In en, this message translates to:
  /// **'Take the block off'**
  String get rejoinRemove;

  /// No description provided for @rejoinRemoveHelp.
  ///
  /// In en, this message translates to:
  /// **'After this, anyone with this phone number or email can open an account. The number or email is not saved in the log.'**
  String get rejoinRemoveHelp;

  /// No description provided for @rejoinRemoveAllHelp.
  ///
  /// In en, this message translates to:
  /// **'After this, the person can come back with the phone number, email, Google or Apple account they had. The number or email is not saved in the log.'**
  String get rejoinRemoveAllHelp;

  /// No description provided for @rejoinAll.
  ///
  /// In en, this message translates to:
  /// **'The suspension was a mistake: also free the other sign-ins of this person'**
  String get rejoinAll;

  /// No description provided for @rejoinAllHelp.
  ///
  /// In en, this message translates to:
  /// **'Leave this off when the phone number or email has a new owner.'**
  String get rejoinAllHelp;

  /// No description provided for @rejoinNone.
  ///
  /// In en, this message translates to:
  /// **'There is no block for this phone number or email.'**
  String get rejoinNone;

  /// No description provided for @rejoinAccountExists.
  ///
  /// In en, this message translates to:
  /// **'The suspended account still exists. Lift the suspension on that person\'s page instead.'**
  String get rejoinAccountExists;

  /// No description provided for @supportNoProfile.
  ///
  /// In en, this message translates to:
  /// **'This person has no profile. The account was deleted, or it was never finished. To take a block off a phone number or email, open Settings.'**
  String get supportNoProfile;

  /// No description provided for @offTitle.
  ///
  /// In en, this message translates to:
  /// **'Off until a lawyer has looked'**
  String get offTitle;

  /// No description provided for @offInternational.
  ///
  /// In en, this message translates to:
  /// **'International trips'**
  String get offInternational;

  /// No description provided for @offRestricted.
  ///
  /// In en, this message translates to:
  /// **'Restricted categories'**
  String get offRestricted;

  /// No description provided for @offValue.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get offValue;

  /// No description provided for @policiesTitle.
  ///
  /// In en, this message translates to:
  /// **'Policy versions'**
  String get policiesTitle;

  /// No description provided for @logBefore.
  ///
  /// In en, this message translates to:
  /// **'{before} → {after}'**
  String logBefore(String before, String after);

  /// No description provided for @errorOwn.
  ///
  /// In en, this message translates to:
  /// **'This is about your own account. You cannot decide it or look into it.'**
  String get errorOwn;

  /// No description provided for @errorDecided.
  ///
  /// In en, this message translates to:
  /// **'This was already decided. Refresh the page.'**
  String get errorDecided;

  /// No description provided for @errorChanged.
  ///
  /// In en, this message translates to:
  /// **'This changed in the meantime. Refresh the page.'**
  String get errorChanged;

  /// No description provided for @errorPurchased.
  ///
  /// In en, this message translates to:
  /// **'An item was already bought on this trip. Decide each problem, or suspend the person.'**
  String get errorPurchased;

  /// No description provided for @errorNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'This is not possible at this step.'**
  String get errorNotAllowed;

  /// No description provided for @errorAdminTarget.
  ///
  /// In en, this message translates to:
  /// **'An admin account cannot be suspended.'**
  String get errorAdminTarget;

  /// No description provided for @errorRate.
  ///
  /// In en, this message translates to:
  /// **'Too many actions today. Please try later.'**
  String get errorRate;

  /// No description provided for @errorGone.
  ///
  /// In en, this message translates to:
  /// **'This does not exist any more.'**
  String get errorGone;

  /// No description provided for @errorNetwork.
  ///
  /// In en, this message translates to:
  /// **'No connection to the servers.'**
  String get errorNetwork;

  /// No description provided for @errorUnknown.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorUnknown;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @mapNote.
  ///
  /// In en, this message translates to:
  /// **'The meeting address is private. Use it only for this problem.'**
  String get mapNote;
}

class _AdminLocalizationsDelegate
    extends LocalizationsDelegate<AdminLocalizations> {
  const _AdminLocalizationsDelegate();

  @override
  Future<AdminLocalizations> load(Locale locale) {
    return SynchronousFuture<AdminLocalizations>(
      lookupAdminLocalizations(locale),
    );
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AdminLocalizationsDelegate old) => false;
}

AdminLocalizations lookupAdminLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AdminLocalizationsAr();
    case 'en':
      return AdminLocalizationsEn();
  }

  throw FlutterError(
    'AdminLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
