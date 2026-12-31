// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'admin_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AdminLocalizationsEn extends AdminLocalizations {
  AdminLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Bilmarra dashboard';

  @override
  String get signInTitle => 'Sign in to the dashboard';

  @override
  String get signInBody => 'Only for the Bilmarra team.';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get signIn => 'Sign in';

  @override
  String get signOut => 'Sign out';

  @override
  String get fieldRequired => 'Required';

  @override
  String get signInWrong => 'The email or password is wrong.';

  @override
  String get signInTooMany => 'Too many tries. Please wait and try again.';

  @override
  String get noAccess => 'This account cannot use the dashboard.';

  @override
  String get sessionEnded => 'Please sign in again.';

  @override
  String get testBanner => 'Test servers: no real people and no real data.';

  @override
  String get menu => 'Menu';

  @override
  String get language => 'العربية';

  @override
  String get themeDark => 'Dark mode';

  @override
  String get themeLight => 'Light mode';

  @override
  String get navOverview => 'Overview';

  @override
  String get navReports => 'Reports';

  @override
  String get navProblems => 'Problems';

  @override
  String get navSignals => 'To check';

  @override
  String signalText(String kind, int count, int total) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'reported': '$count different people reported this person in 30 days',
      'blocked': '$count different people blocked this person in 30 days',
      'problems':
          '$count people opened a problem against this person in 30 days',
      'cancelled': 'Cancelled $count of $total ended orders in 30 days',
      'same_person':
          '$count of $total completed orders in 30 days were with the same person',
      'refused_texts':
          '$count texts with contact details or blocked words were refused in 7 days',
      'wrong_codes': '$count wrong delivery codes in 7 days',
      'other': 'Something to look at: $count',
    });
    return '$_temp0';
  }

  @override
  String get signalsHelp =>
      'Facts, not proof. Nothing happens to a person here until you decide. Reports, blocks and problems count only from people with a confirmed phone. The list is made once a day.';

  @override
  String signalsSince(String date) {
    return 'Counted since you last looked: $date';
  }

  @override
  String signalLookedOn(String date) {
    return 'Looked at on $date';
  }

  @override
  String get signalLooked => 'Looked at';

  @override
  String get signalLookedHelp =>
      'The person leaves the \"To check\" page. They come back only when enough new things happen.';

  @override
  String get reportLate => 'Open for more than 90 days';

  @override
  String get navUsers => 'Users';

  @override
  String get navTrips => 'Trips';

  @override
  String get navRequests => 'Requests and orders';

  @override
  String get navSupport => 'Support';

  @override
  String get navIdentity => 'Identity checks';

  @override
  String get navSettings => 'Settings';

  @override
  String get navLog => 'Activity log';

  @override
  String get refresh => 'Refresh';

  @override
  String get loadMore => 'Load more';

  @override
  String get empty => 'Nothing here';

  @override
  String get allStatuses => 'All';

  @override
  String get dates => 'Dates';

  @override
  String get clearDates => 'Clear dates';

  @override
  String dateRange(String from, String to) {
    return '$from to $to';
  }

  @override
  String onlyPerson(String name) {
    return 'Only about: $name';
  }

  @override
  String get removeFilter => 'Remove filter';

  @override
  String days(int count) {
    return '$count days';
  }

  @override
  String get waitingTitle => 'Waiting for you';

  @override
  String get waitingNone => 'Nothing is waiting';

  @override
  String waitingOldest(String time) {
    return 'Oldest: $time';
  }

  @override
  String get numbersTitle => 'Numbers';

  @override
  String get numberUsers => 'Registered users';

  @override
  String get numberTravelers => 'Active travelers';

  @override
  String get numberTravelersHelp => 'Published a trip in the last 30 days';

  @override
  String get numberOpenTrips => 'Trips open now';

  @override
  String get numberNewTrips => 'New trips';

  @override
  String get numberOrders => 'Completed orders';

  @override
  String get numberInvited => 'Joined by invite';

  @override
  String get numberNow => 'Now';

  @override
  String numberInRange(int count) {
    return 'In the last $count days';
  }

  @override
  String get newUsersDaily => 'New users per day';

  @override
  String get newUsersWeekly => 'New users per week';

  @override
  String newUsersTotal(int count) {
    return '$count in total';
  }

  @override
  String chartPoint(String date, int count) {
    return '$date: $count';
  }

  @override
  String get showTable => 'Show as a table';

  @override
  String get showChart => 'Show as a chart';

  @override
  String get sampleLeftOut =>
      'Sample data is not counted. Days are Qatar days.';

  @override
  String get unnamed => 'No name';

  @override
  String get deletedPerson => 'Deleted account';

  @override
  String targetName(String type) {
    String _temp0 = intl.Intl.selectLogic(type, {
      'trip': 'Trip',
      'conversation': 'Chat',
      'review': 'Review',
      'user': 'Person',
      'request': 'Request',
      'other': 'Other',
    });
    return '$_temp0';
  }

  @override
  String statusName(String status) {
    String _temp0 = intl.Intl.selectLogic(status, {
      'looked': 'Looked at',
      'open': 'Waiting',
      'resolved': 'Resolved',
      'dismissed': 'Dismissed',
      'waiting': 'Waiting for us',
      'answered': 'Answered',
      'closed': 'Closed',
      'pending': 'Waiting',
      'approved': 'Approved',
      'rejected': 'Not accepted',
      'revoked': 'Taken back',
      'published': 'Published',
      'active': 'Active',
      'completed': 'Completed',
      'cancelled': 'Cancelled',
      'expired': 'Expired',
      'submitted': 'Sent',
      'reviewing': 'Seen',
      'negotiating': 'Talking about the fee',
      'quote_accepted': 'Fee agreed',
      'traveler_accepted': 'Confirmed',
      'shopping': 'Shopping',
      'item_purchased': 'Item bought',
      'ready_for_handover': 'Ready to hand over',
      'delivered': 'Delivered',
      'customer_confirmed': 'Customer confirmed',
      'disputed': 'On hold',
      'hidden': 'Hidden',
      'suspended': 'Suspended',
      'accepted': 'Accepted',
      'replaced': 'Replaced',
      'declined': 'Declined',
      'countered': 'Answered with another fee',
      'admin_completed': 'Decided: completed',
      'admin_cancelled': 'Decided: cancelled',
      'withdrawn': 'Taken back by the person',
      'other': 'Unknown',
    });
    return '$_temp0';
  }

  @override
  String reasonName(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'prohibited_item': 'Prohibited item',
      'prohibited_items': 'Prohibited items',
      'scam': 'Scam',
      'contact_info': 'Contact details',
      'offensive': 'Offensive',
      'fake_account': 'Fake account',
      'false_review': 'False review',
      'mistake': 'It was a mistake',
      'unclear': 'Not clear',
      'no_match': 'Details do not match',
      'not_received': 'Not received',
      'wrong_item': 'Wrong item',
      'damaged': 'Damaged',
      'no_show': 'Did not come',
      'payment': 'Payment',
      'no_answer': 'No answer',
      'account_deleted': 'Account deleted',
      'blocked': 'Blocked',
      'closed': 'Closed by the system',
      'by_customer': 'Cancelled by the customer',
      'by_traveler': 'Cancelled by the traveler',
      'order_expired': 'Time limit passed',
      'admin_decision': 'Decided by the team',
      'late': 'Time limit passed',
      'on_hold': 'Put on hold by the system',
      'trip_full': 'The trip is full',
      'trip_cancelled': 'The trip was cancelled',
      'trip_closed': 'The trip ended',
      'offer_expired': 'The offer ran out of time',
      'declined': 'Declined by the other person',
      'other': 'Other',
    });
    return '$_temp0';
  }

  @override
  String actionName(String action) {
    String _temp0 = intl.Intl.selectLogic(action, {
      'looked_at_signal': 'Looked at a person to check',
      'suspend': 'Suspended',
      'lift_suspension': 'Suspension lifted',
      'suspended': 'Suspended',
      'lifted': 'Suspension lifted',
      'clear_photo': 'Photo removed',
      'clear_bio': 'Bio removed',
      'cancel_trip': 'Trip removed',
      'cancel_request': 'Request cancelled',
      'decide_report': 'Report decided',
      'resolve_dispute': 'Problem decided',
      'hide_review': 'Review hidden',
      'show_review': 'Review shown again',
      'identity_approve': 'Identity approved',
      'identity_reject': 'Identity not accepted',
      'identity_revoke': 'Level 2 taken back',
      'answer_support': 'Support answered',
      'close_support': 'Support closed',
      'update_words': 'Blocked words changed',
      'update_settings': 'Settings changed',
      'view_photo': 'Looked at a photo',
      'view_contact': 'Looked at contact details',
      'view_report': 'Looked at a report',
      'view_problem': 'Looked at a problem',
      'view_request': 'Looked at a request',
      'view_support': 'Looked at a question',
      'view_identity': 'Looked at an identity check',
      'search_by_phone': 'Searched by phone',
      'search_by_email': 'Searched by email',
      'make_admin': 'Admin right given',
      'remove_admin': 'Admin right removed',
      'remove_rejoin_block': 'Block taken off a phone or email',
      'other': 'Other',
    });
    return '$_temp0';
  }

  @override
  String topicName(String topic) {
    String _temp0 = intl.Intl.selectLogic(topic, {
      'account': 'Account',
      'order': 'Order',
      'trip': 'Trip',
      'safety': 'Safety',
      'suspension': 'Suspended account',
      'other': 'Other',
    });
    return '$_temp0';
  }

  @override
  String logTarget(String target) {
    return 'On: $target';
  }

  @override
  String get loadMoreFailed => 'Could not load more. Please try again.';

  @override
  String get fieldLevel => 'Account level';

  @override
  String accountFrom(String date) {
    return 'Account from $date';
  }

  @override
  String get pageMissing => 'This page does not exist.';

  @override
  String get startFailed =>
      'The dashboard could not start. Check that the emulators run on this PC, then reload.';

  @override
  String get notInRelease =>
      'This dashboard runs only on test servers for now.';

  @override
  String roleName(String role) {
    String _temp0 = intl.Intl.selectLogic(role, {
      'customer': 'Customer',
      'traveler': 'Traveler',
      'system': 'System',
      'admin': 'Admin',
      'other': 'Unknown',
    });
    return '$_temp0';
  }

  @override
  String get customer => 'Customer';

  @override
  String get traveler => 'Traveler';

  @override
  String get reporter => 'Reported by';

  @override
  String get reported => 'Reported person';

  @override
  String get bySystem => 'Found by the word list';

  @override
  String wordsFound(String words) {
    return 'Words found: $words';
  }

  @override
  String get reportTitle => 'Report';

  @override
  String get problemTitle => 'Problem';

  @override
  String get requestTitle => 'Request';

  @override
  String get tripTitle => 'Trip';

  @override
  String get userTitle => 'User';

  @override
  String get supportTitle => 'Question';

  @override
  String get identityTitle => 'Identity check';

  @override
  String get theirNote => 'Their note';

  @override
  String differentReporters(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count different people reported them',
      one: '1 person reported them',
      zero: 'Nobody reported them',
    );
    return '$_temp0';
  }

  @override
  String reporterAccounts(String dates) {
    return 'Their accounts are from: $dates';
  }

  @override
  String get evidenceTitle => 'Copy made at that time';

  @override
  String get evidenceNone => 'No text was copied';

  @override
  String get evidenceAtDeletion => 'Chat when the account was deleted';

  @override
  String get evidenceChat => 'Last chat messages';

  @override
  String get photoMessage => 'Photo';

  @override
  String get phoneMessage => 'Shared a phone number (not copied)';

  @override
  String get showPhoto => 'Show photo';

  @override
  String get showPhotoNote => 'Each look is written in the log';

  @override
  String get photoGone => 'The photo is not there any more';

  @override
  String get openTarget => 'Open what was reported';

  @override
  String reviewState(String state) {
    return 'The review is now: $state';
  }

  @override
  String get hideReview => 'Hide the review';

  @override
  String get showReview => 'Show the review again';

  @override
  String get decideTitle => 'Decide';

  @override
  String get decideResolved => 'Mark as resolved';

  @override
  String get decideDismissed => 'Dismiss';

  @override
  String get decideHelp =>
      'This closes the report only. Suspend the person or remove the content first if you need to.';

  @override
  String get problemCompleted => 'Finish the order as completed';

  @override
  String get problemCancelled => 'Cancel the order';

  @override
  String get problemClose => 'Close the problem';

  @override
  String get problemHelp =>
      'Both people are told that there is news. Your note stays in the log only. You cannot change this later.';

  @override
  String get problemEnded =>
      'This order already ended. You only close the problem.';

  @override
  String get customerSide => 'What the customer says';

  @override
  String get travelerSide => 'What the traveler says';

  @override
  String get noSide => 'Nothing written yet';

  @override
  String get agreedFee => 'Agreed fee (information only)';

  @override
  String get beforeProblem => 'Before the problem';

  @override
  String get itemTitle => 'Item';

  @override
  String get itemQuantity => 'Quantity';

  @override
  String get itemBrand => 'Brand';

  @override
  String get itemPrice => 'Expected price';

  @override
  String get itemBudget => 'Highest budget';

  @override
  String get itemLink => 'Link (not opened from here)';

  @override
  String get itemInstructions => 'Instructions';

  @override
  String get itemDescription => 'Description';

  @override
  String get historyTitle => 'History';

  @override
  String get offersTitle => 'Fee offers';

  @override
  String historyLine(String status, String role) {
    return '$status ($role)';
  }

  @override
  String get meetingTitle => 'Meeting point';

  @override
  String get statusLabel => 'Status';

  @override
  String get createdLabel => 'Created';

  @override
  String get closedLabel => 'Closed';

  @override
  String get deadlineLabel => 'Time limit';

  @override
  String get openProblem => 'Open the problem';

  @override
  String get openTrip => 'Open the trip';

  @override
  String get openRequest => 'Open the request';

  @override
  String get cancelRequest => 'Cancel this request';

  @override
  String get cancelRequestHelp =>
      'Possible until the item is bought. Both people see only \"closed\".';

  @override
  String get tripDeparture => 'Leaves';

  @override
  String get tripReturn => 'Back';

  @override
  String get tripArea => 'Starts in';

  @override
  String get tripPlaces => 'Places taken';

  @override
  String tripPlacesValue(int taken, int max) {
    return '$taken of $max';
  }

  @override
  String get tripMinFee => 'Lowest fee';

  @override
  String get tripNotes => 'Notes';

  @override
  String get tripRequests => 'Requests on this trip';

  @override
  String get removeTrip => 'Remove this trip';

  @override
  String get removeTripHelp =>
      'The traveler is told that the trip was removed. Customers see only \"closed\". Not possible when an item was already bought.';

  @override
  String get cancelledByUs => 'Removed by the team or the system';

  @override
  String get sample => 'Sample data';

  @override
  String get searchLabel => 'Email, mobile number, id, or the start of a name';

  @override
  String get search => 'Search';

  @override
  String get clearSearch => 'Clear';

  @override
  String get onlySuspended => 'Suspended only';

  @override
  String level(int level) {
    return 'Level $level';
  }

  @override
  String get trusted => 'Trusted traveler';

  @override
  String get ratingTraveler => 'Rating as traveler';

  @override
  String get ratingCustomer => 'Rating as customer';

  @override
  String ratingValue(String avg, int count) {
    return '$avg ($count)';
  }

  @override
  String get ratingNone => 'None';

  @override
  String get bio => 'Bio';

  @override
  String get joined => 'Joined';

  @override
  String get city => 'City';

  @override
  String get factsTitle => 'Facts';

  @override
  String get factsHelp => 'Numbers only. Nothing happens by itself.';

  @override
  String get factTrips => 'Trips';

  @override
  String get factAsCustomer => 'Requests sent';

  @override
  String get factAsTraveler => 'Requests received';

  @override
  String get factCompleted => 'Completed orders';

  @override
  String get factCancelled => 'Cancelled orders';

  @override
  String get factProblemsBy => 'Problems they opened';

  @override
  String get factProblemsAgainst => 'Problems others opened';

  @override
  String get factReports => 'Reports about them';

  @override
  String get factReporters => 'Different reporters';

  @override
  String get factBlocked => 'Blocked by others';

  @override
  String get factSamePerson => 'Most completed orders with one person';

  @override
  String get contactTitle => 'Contact details';

  @override
  String get contactShow => 'Show email and phone';

  @override
  String get contactHelp =>
      'Hidden until you need them. Each look is written in the log.';

  @override
  String get phone => 'Mobile number';

  @override
  String get notSet => 'Not added';

  @override
  String get accountActive => 'Active';

  @override
  String suspendedSince(String reason) {
    return 'Suspended: $reason';
  }

  @override
  String get cleanupDone => 'Open trips and requests are closed';

  @override
  String get cleanupRunning =>
      'Closing open trips and requests. Refresh in a moment.';

  @override
  String get suspend => 'Suspend';

  @override
  String get suspendHelp =>
      'Open trips and requests are closed, and bought orders go on hold. The person sees the reason, not your note.';

  @override
  String get lift => 'Lift the suspension';

  @override
  String get liftHelp =>
      'The person can use the app again. Closed trips and requests do not come back.';

  @override
  String get clearPhoto => 'Remove photo';

  @override
  String get clearBio => 'Remove bio';

  @override
  String get clearHelp =>
      'It is removed from the profile. This cannot be undone.';

  @override
  String get revokeLevel => 'Take back Level 2';

  @override
  String get sanctionsTitle => 'Suspensions so far';

  @override
  String get sanctionsNone => 'None';

  @override
  String get seeReports => 'Reports about them';

  @override
  String get seeTrips => 'Their trips';

  @override
  String get seeAsCustomer => 'As customer';

  @override
  String get seeAsTraveler => 'As traveler';

  @override
  String get seeLog => 'Log';

  @override
  String get answer => 'Your answer';

  @override
  String get answerHelp =>
      'The person sees \"Bilmarra support\", never your name.';

  @override
  String get send => 'Send';

  @override
  String get closeQuestion => 'Close the question';

  @override
  String get closeQuestionHelp =>
      'The person can still read it, but cannot write on it.';

  @override
  String get team => 'Bilmarra support';

  @override
  String get identityTest =>
      'Test version: nothing was really checked. No real provider is chosen yet.';

  @override
  String get approve => 'Approve';

  @override
  String get approveHelp => 'The person gets Level 2.';

  @override
  String get reject => 'Do not accept';

  @override
  String get rejectHelp => 'The person sees the reason and can ask again.';

  @override
  String get revokeHelp => 'The person goes back to the level of the account.';

  @override
  String get reason => 'Reason';

  @override
  String get note => 'Note';

  @override
  String get noteRequired => 'Note (needed, 5 to 500 characters)';

  @override
  String get noteOptional => 'Note (optional)';

  @override
  String get noteWarning =>
      'Only for the team, kept in the log. Do not write names, phone numbers, emails or messages.';

  @override
  String get noteInvalid => 'Write 5 to 500 characters.';

  @override
  String get chooseReason => 'Choose a reason.';

  @override
  String get cancel => 'Back';

  @override
  String get done => 'Done. It is in the log.';

  @override
  String get saved => 'Saved';

  @override
  String get save => 'Save';

  @override
  String get inviteSwitch => 'Invite codes';

  @override
  String get inviteSwitchHelp => 'When off, nobody can see or use a code.';

  @override
  String get wordsTitle => 'Blocked words';

  @override
  String get wordsHelp =>
      'One word or short phrase per line. Arabic and English. This is a first filter, not legal advice: some words can be missed, and some can hit a harmless item.';

  @override
  String get wordsRefuse => 'Refuse: the request, trip, name or bio is stopped';

  @override
  String get wordsCheck => 'Check: it goes through and you get a report';

  @override
  String wordsBadLine(int line) {
    return 'Line $line: write 2 to 40 characters, with at least one letter.';
  }

  @override
  String get wordsTooMany => 'At most 500 lines.';

  @override
  String tripStatusName(String status) {
    String _temp0 = intl.Intl.selectLogic(status, {
      'published': 'Published',
      'active': 'Active',
      'completed': 'Completed',
      'cancelled': 'Cancelled',
      'expired': 'Expired',
      'other': 'Unknown',
    });
    return '$_temp0';
  }

  @override
  String logWord(String word) {
    String _temp0 = intl.Intl.selectLogic(word, {
      'on': 'On',
      'off': 'Off',
      'set': 'Filled',
      'empty': 'Empty',
      'refuse': 'Refuse list',
      'check': 'Check list',
      'level': 'level',
      'admin': 'Admin',
      'none': 'None',
      'other': 'Unknown',
    });
    return '$_temp0';
  }

  @override
  String policyName(String policy) {
    String _temp0 = intl.Intl.selectLogic(policy, {
      'terms': 'Terms of use',
      'privacy': 'Privacy policy',
      'guidelines': 'Community guidelines',
      'other': 'Policy',
    });
    return '$_temp0';
  }

  @override
  String get goBack => 'Back';

  @override
  String get ownRow => 'About your own account. You cannot open it.';

  @override
  String get rejoinTitle => 'Suspended people who come back';

  @override
  String get rejoinHelp =>
      'When a suspended person deletes the account, the same phone number and email cannot open a new account for 12 months. A phone number can get a new owner. If that person writes to you, take the block off here.';

  @override
  String get rejoinContact => 'Phone number or email';

  @override
  String get rejoinInvalid =>
      'Write a phone number, for example 5512 3456, or an email.';

  @override
  String get rejoinRemove => 'Take the block off';

  @override
  String get rejoinRemoveHelp =>
      'After this, anyone with this phone number or email can open an account. The number or email is not saved in the log.';

  @override
  String get rejoinRemoveAllHelp =>
      'After this, the person can come back with the phone number, email, Google or Apple account they had. The number or email is not saved in the log.';

  @override
  String get rejoinAll =>
      'The suspension was a mistake: also free the other sign-ins of this person';

  @override
  String get rejoinAllHelp =>
      'Leave this off when the phone number or email has a new owner.';

  @override
  String get rejoinNone => 'There is no block for this phone number or email.';

  @override
  String get rejoinAccountExists =>
      'The suspended account still exists. Lift the suspension on that person\'s page instead.';

  @override
  String get supportNoProfile =>
      'This person has no profile. The account was deleted, or it was never finished. To take a block off a phone number or email, open Settings.';

  @override
  String get offTitle => 'Off until a lawyer has looked';

  @override
  String get offInternational => 'International trips';

  @override
  String get offRestricted => 'Restricted categories';

  @override
  String get offValue => 'Off';

  @override
  String get policiesTitle => 'Policy versions';

  @override
  String logBefore(String before, String after) {
    return '$before → $after';
  }

  @override
  String get errorOwn =>
      'This is about your own account. You cannot decide it or look into it.';

  @override
  String get errorDecided => 'This was already decided. Refresh the page.';

  @override
  String get errorChanged => 'This changed in the meantime. Refresh the page.';

  @override
  String get errorPurchased =>
      'An item was already bought on this trip. Decide each problem, or suspend the person.';

  @override
  String get errorNotAllowed => 'This is not possible at this step.';

  @override
  String get errorAdminTarget => 'An admin account cannot be suspended.';

  @override
  String get errorRate => 'Too many actions today. Please try later.';

  @override
  String get errorGone => 'This does not exist any more.';

  @override
  String get errorNetwork => 'No connection to the servers.';

  @override
  String get errorUnknown => 'Something went wrong. Please try again.';

  @override
  String get tryAgain => 'Try again';

  @override
  String get mapNote =>
      'The meeting address is private. Use it only for this problem.';
}
