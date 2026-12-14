// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'بالمرّة';

  @override
  String get appSlogan => 'رايح مكان؟ جيبها بالمرّة واكسب فلوس';

  @override
  String get loading => 'جارٍ التحميل';

  @override
  String get errorGeneric => 'صار خطأ.';

  @override
  String get retry => 'حاول مرة ثانية';

  @override
  String get comingSoon => 'قريبًا';

  @override
  String get languageTitle => 'اختر لغتك';

  @override
  String get languageSubtitle => 'تقدر تغيّرها لاحقًا من حسابك.';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageEnglish => 'English';

  @override
  String get continueButton => 'متابعة';

  @override
  String get onboardingTitle1 => 'رايح مكان؟';

  @override
  String get onboardingBody1 => 'انشر وين رايح وجيب أغراض لناس قريبين منك.';

  @override
  String get onboardingTitle2 => 'تحتاج شي؟';

  @override
  String get onboardingBody2 => 'دوّر على أحد رايح هناك واطلب منه يجيبه لك.';

  @override
  String get onboardingTitle3 => 'اتفقوا وخلكم بأمان';

  @override
  String get onboardingBody3 =>
      'تتفقون على الأجرة والدفع بينكم. التطبيق ما يتعامل مع الفلوس. التقوا في أماكن عامة.';

  @override
  String get onboardingNext => 'التالي';

  @override
  String get onboardingSkip => 'تخطي';

  @override
  String get onboardingStart => 'ابدأ';

  @override
  String onboardingPageLabel(int current, int total) {
    return 'صفحة $current من $total';
  }

  @override
  String get navHome => 'الرئيسية';

  @override
  String get navTrips => 'الرحلات';

  @override
  String get navPostTrip => 'أضف رحلة';

  @override
  String get navOrders => 'طلباتي';

  @override
  String get navProfile => 'حسابي';

  @override
  String get homeWelcome => 'وين رايح اليوم؟';

  @override
  String get homeSearchHint => 'ابحث عن أماكن، مولات أو محلات';

  @override
  String get homeCurrentCity => 'المدينة الحالية';

  @override
  String get cityDoha => 'الدوحة';

  @override
  String get homeNotifications => 'الإشعارات';

  @override
  String get homeCategories => 'الفئات';

  @override
  String get categoryMalls => 'مولات';

  @override
  String get categoryCoffee => 'كوفي شوب';

  @override
  String get categoryRestaurants => 'مطاعم';

  @override
  String get categorySupermarkets => 'سوبرماركت';

  @override
  String get categoryElectronics => 'إلكترونيات';

  @override
  String get categoryPharmacies => 'صيدليات';

  @override
  String get categoryCinema => 'سينما';

  @override
  String get categoryTravel => 'سفر';

  @override
  String get categoryOther => 'أماكن أخرى';

  @override
  String get sectionNearYou => 'رحلات قريبة منك';

  @override
  String get sectionToday => 'اليوم';

  @override
  String get sectionPopular => 'وجهات مشهورة';

  @override
  String get sectionInternational => 'مسافرون للخارج';

  @override
  String get sectionRecent => 'أحدث الرحلات';

  @override
  String get seeAll => 'عرض الكل';

  @override
  String get internationalOffNotice =>
      'رحلات السفر للخارج تجي لاحقًا. تحتاج مراجعة قانونية أولًا.';

  @override
  String get imGoing => 'أنا رايح';

  @override
  String get sampleDataBanner =>
      'بيانات تجريبية للاختبار. هذي مو رحلات حقيقية.';

  @override
  String get emptyTrips => 'ما فيه رحلات حاليًا.';

  @override
  String get emptyTripsHint => 'كن أول من ينشر رحلة.';

  @override
  String tripDeparts(String time) {
    return 'يطلع $time';
  }

  @override
  String tripReturns(String time) {
    return 'يرجع $time';
  }

  @override
  String tripDistanceKm(String km) {
    return 'يبعد $km كم';
  }

  @override
  String tripSpotsLeft(int available, int total) {
    return 'باقي $available من $total';
  }

  @override
  String tripAccepted(int count) {
    return 'مقبول: $count';
  }

  @override
  String tripFeeFrom(String amount) {
    return 'الأجرة من $amount';
  }

  @override
  String currencyAmount(String amount) {
    return '$amount ر.ق';
  }

  @override
  String ratingLabel(String rating) {
    return 'التقييم $rating';
  }

  @override
  String get newTraveler => 'جديد';

  @override
  String verifiedLevel(int level) {
    return 'موثّق مستوى $level';
  }

  @override
  String get notVerified => 'غير موثّق';

  @override
  String get tripsTitle => 'الرحلات';

  @override
  String tripsResultsFor(String query) {
    return 'نتائج \"$query\"';
  }

  @override
  String get clearFilter => 'مسح';

  @override
  String get tripDetailsLater => 'تفاصيل الرحلة تجي في مرحلة قادمة.';

  @override
  String get postTripTitle => 'أضف رحلة';

  @override
  String get postTripIntro => 'رايح مكان؟ خبّر الناس وجيب لهم أغراضهم.';

  @override
  String get wizardTitle => 'رحلة جديدة';

  @override
  String wizardStepOf(int step, int total) {
    return 'خطوة $step من $total';
  }

  @override
  String get wizardBack => 'رجوع';

  @override
  String get wizardNext => 'التالي';

  @override
  String get wizardPublish => 'انشر الرحلة';

  @override
  String get wizardClose => 'إغلاق';

  @override
  String get stepDestinationTitle => 'وين رايح؟';

  @override
  String get stepDestinationSearchHint => 'ابحث عن مكان';

  @override
  String get stepDestinationPlacesNote =>
      'أماكن تجريبية. البحث في Google Places يجي لاحقًا.';

  @override
  String get stepDestinationNoResults => 'ما لقينا أماكن.';

  @override
  String get stepCategoryTitle => 'وش نوع المكان؟';

  @override
  String get stepDepartureTitle => 'متى بتطلع؟';

  @override
  String get stepReturnTitle => 'متى بترجع؟';

  @override
  String get pickDate => 'اختر التاريخ';

  @override
  String get pickTime => 'اختر الوقت';

  @override
  String get notSelected => 'ما اخترت بعد';

  @override
  String get stepStartAreaTitle => 'من أي منطقة بتطلع؟';

  @override
  String get stepStartAreaNote =>
      'نعرض المنطقة بس، وما نعرض موقعك الدقيق أبدًا.';

  @override
  String get stepDeliveryTitle => 'كيف بتسلّم الأغراض؟';

  @override
  String get deliveryMeetPublic => 'لقاء في مكان عام';

  @override
  String get deliveryToCustomer => 'توصيل للعميل';

  @override
  String get deliveryPickup => 'ترتيب الاستلام';

  @override
  String get deliveryPublicTip => 'الأماكن العامة أكثر أمانًا.';

  @override
  String get stepCapacityTitle => 'كم تقدر تشيل؟';

  @override
  String get capacityMaxRequests => 'أقصى عدد طلبات';

  @override
  String get capacitySmallOnly => 'أغراض صغيرة فقط';

  @override
  String get capacityNoFragile => 'بدون أغراض قابلة للكسر';

  @override
  String get capacityMaxKg => 'أقصى وزن بالكيلو (اختياري)';

  @override
  String get decrease => 'تقليل';

  @override
  String get increase => 'زيادة';

  @override
  String get stepFeeTitle => 'أقل أجرة توصيل';

  @override
  String get stepFeeLabel => 'الأجرة بالريال القطري';

  @override
  String get stepFeeInfo =>
      'للمعلومية فقط. التطبيق ما يتعامل مع الفلوس. تتفق أنت والعميل على الأجرة وطريقة الدفع.';

  @override
  String get stepNotesTitle => 'ملاحظات (اختياري)';

  @override
  String get stepNotesHint => 'مثال: أقدر أتسوق من الدور الأرضي بس.';

  @override
  String get stepReviewTitle => 'راجع وانشر';

  @override
  String get safetyReminder =>
      'للأمان: اتفقوا قبل الشراء، احتفظوا بالفواتير، والتقوا في مكان عام.';

  @override
  String get reviewDestination => 'الوجهة';

  @override
  String get reviewCategory => 'الفئة';

  @override
  String get reviewDeparture => 'يطلع';

  @override
  String get reviewReturn => 'يرجع';

  @override
  String get reviewStartArea => 'يطلع من';

  @override
  String get reviewDelivery => 'التسليم';

  @override
  String get reviewCapacity => 'السعة';

  @override
  String get reviewFee => 'أقل أجرة';

  @override
  String get reviewNotes => 'ملاحظات';

  @override
  String get reviewNone => 'لا يوجد';

  @override
  String capacitySummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'حتى $count طلب',
      few: 'حتى $count طلبات',
      two: 'طلبين كحد أقصى',
      one: 'طلب واحد كحد أقصى',
    );
    return '$_temp0';
  }

  @override
  String capacityKgSummary(int kg) {
    return 'أقصى وزن $kg كيلو';
  }

  @override
  String get publishSuccess =>
      'تم نشر الرحلة. وضع تجريبي: محفوظة على الجهاز لين تسكّر التطبيق.';

  @override
  String get publishError => 'ما قدرنا ننشر الرحلة.';

  @override
  String get errorDestinationRequired => 'اختر وجهة.';

  @override
  String get errorCategoryRequired => 'اختر فئة.';

  @override
  String get errorDepartureRequired => 'اختر وقت الطلوع.';

  @override
  String get errorDepartureInPast => 'وقت الطلوع لازم يكون في المستقبل.';

  @override
  String get errorReturnRequired => 'اختر وقت الرجوع.';

  @override
  String get errorReturnBeforeDeparture =>
      'وقت الرجوع لازم يكون بعد وقت الطلوع.';

  @override
  String get errorStartAreaRequired => 'اختر منطقة.';

  @override
  String get errorDeliveryRequired => 'اختر طريقة تسليم وحدة على الأقل.';

  @override
  String errorMaxRequestsRange(int min, int max) {
    return 'اختر بين $min و$max طلبات.';
  }

  @override
  String errorMaxKgInvalid(int min, int max) {
    return 'اكتب وزن من $min إلى $max كيلو.';
  }

  @override
  String get errorFeeRequired => 'اكتب الأجرة.';

  @override
  String errorFeeInvalid(int min, int max) {
    return 'اكتب رقم صحيح من $min إلى $max.';
  }

  @override
  String errorNotesTooLong(int max) {
    return 'الملاحظات لازم تكون $max حرف أو أقل.';
  }

  @override
  String get ordersTitle => 'طلباتي';

  @override
  String get ordersEmpty => 'ما عندك طلبات.';

  @override
  String get ordersComingLater => 'الطلبات تجي في المراحل 5 إلى 7.';

  @override
  String get profileTitle => 'حسابي';

  @override
  String get profileGuest => 'زائر';

  @override
  String get profileSignInLater => 'تسجيل الدخول يجي في المرحلة 2.';

  @override
  String get settingsLanguage => 'اللغة';

  @override
  String get settingsTheme => 'المظهر';

  @override
  String get themeSystem => 'حسب الجهاز';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeDark => 'داكن';

  @override
  String get travelerYou => 'أنت';

  @override
  String get discardTitle => 'تلغي هذي الرحلة؟';

  @override
  String get discardBody => 'اللي كتبته بيروح.';

  @override
  String get discardConfirm => 'إلغاء الرحلة';

  @override
  String get keepEditing => 'كمّل';
}
