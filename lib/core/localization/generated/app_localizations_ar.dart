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
  String get homeCurrentCity => 'منطقتك';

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
    return 'الطلعة $time';
  }

  @override
  String tripReturns(String time) {
    return 'الرجعة $time';
  }

  @override
  String tripDistanceKm(String km) {
    return 'يبعد حوالي $km كم عن منطقتك';
  }

  @override
  String tripDistanceFromArea(String km, String area) {
    return 'يبعد حوالي $km كم عن منطقتك ($area)';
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
  String get newTraveler => 'مسافر جديد';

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
      'اختر من قائمة الأماكن عندنا. بنضيف أماكن أكثر لاحقاً.';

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
  String get reviewNone => 'ما فيه';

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
  String get publishSuccess => 'تم نشر الرحلة.';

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
  String get profileTitle => 'حسابي';

  @override
  String get profileGuest => 'زائر';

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
  String get discardTitle => 'تتخلّى عن هذي الرحلة؟';

  @override
  String get discardBody => 'اللي كتبته بيروح.';

  @override
  String get discardConfirm => 'تجاهل';

  @override
  String get keepEditing => 'كمّل التعديل';

  @override
  String get testServerBanner =>
      'وضع التجربة: خوادم تجريبية محلية. الحسابات هنا مو حقيقية وما ينرسل شي.';

  @override
  String get startupNotConfigured =>
      'هذي النسخة مو مربوطة بخادم للحين. استخدم نسخة التجربة.';

  @override
  String get startupFailed =>
      'ما قدر بالمرّة يشتغل. تأكد من الاتصال، وسكّر التطبيق وافتحه مرة ثانية.';

  @override
  String get fieldRequired => 'مطلوب';

  @override
  String fieldTooLong(int max) {
    return 'طويل وايد (الحد $max حرف)';
  }

  @override
  String get cancel => 'إلغاء';

  @override
  String get save => 'حفظ';

  @override
  String get saved => 'تم الحفظ';

  @override
  String get delete => 'حذف';

  @override
  String get add => 'إضافة';

  @override
  String get later => 'لاحقًا';

  @override
  String get signOut => 'تسجيل الخروج';

  @override
  String get signOutConfirmTitle => 'تسجيل الخروج؟';

  @override
  String get signOutConfirmBody =>
      'تقدر تسجّل دخولك مرة ثانية في أي وقت. حسابك وبياناتك تبقى.';

  @override
  String resendIn(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$seconds ثانية',
      few: '$seconds ثوانٍ',
      two: 'ثانيتين',
      one: 'ثانية',
    );
    return 'إعادة الإرسال بعد $_temp0';
  }

  @override
  String get stepDone => 'تم';

  @override
  String get stepNotDone => 'ما تم للحين';

  @override
  String verificationStepStatus(String step, String status) {
    return '$step: $status';
  }

  @override
  String get authWelcomeTitle => 'سجّل دخولك في بالمرّة';

  @override
  String get authWelcomeBody =>
      'سجّل دخولك عشان تنشر رحلات وتطلب أغراض وتدردش. تقدر تتصفح بدون حساب.';

  @override
  String get authContinuePhone => 'المتابعة برقم الجوال';

  @override
  String get authContinueEmail => 'المتابعة بالإيميل';

  @override
  String get authContinueGoogle => 'المتابعة بحساب Google';

  @override
  String get authContinueApple => 'المتابعة بحساب Apple';

  @override
  String get authProviderGoogle => 'Google';

  @override
  String get authProviderApple => 'Apple';

  @override
  String get authContinue => 'متابعة';

  @override
  String get authBrowseAsGuest => 'تصفّح بدون حساب';

  @override
  String get authPoliciesNote => 'بالمتابعة أنت توافق على:';

  @override
  String get authSignIn => 'تسجيل الدخول';

  @override
  String get authCreateAccount => 'إنشاء حساب';

  @override
  String get authSignInOrCreate => 'سجّل دخولك أو أنشئ حساب';

  @override
  String get authEmailLabel => 'الإيميل';

  @override
  String get authPasswordLabel => 'كلمة المرور';

  @override
  String get authPasswordRule => '8 أحرف على الأقل، فيها حرف ورقم.';

  @override
  String get authShowPassword => 'إظهار كلمة المرور';

  @override
  String get authHidePassword => 'إخفاء كلمة المرور';

  @override
  String get authForgotPassword => 'نسيت كلمة المرور؟';

  @override
  String get authResetTitle => 'إعادة تعيين كلمة المرور';

  @override
  String get authResetBody =>
      'اكتب إيميلك ونرسل لك رابط لتعيين كلمة مرور جديدة.';

  @override
  String get authResetSend => 'أرسل الرابط';

  @override
  String get authResetSentTitle => 'شيّك إيميلك';

  @override
  String get authResetSentBody =>
      'إذا فيه حساب بهذا الإيميل، رابط إعادة التعيين في الطريق.';

  @override
  String authTestAccountTitle(String provider) {
    return 'حساب $provider تجريبي';
  }

  @override
  String get authTestAccountBody =>
      'وضع التجربة: الدخول الحقيقي يتفعّل لاحقًا. اكتب أي إيميل عشان نسوي حساب تجريبي.';

  @override
  String get authErrorInvalidCredentials => 'الإيميل أو كلمة المرور غلط.';

  @override
  String get authErrorEmailInUse =>
      'ما قدرنا ننشئ الحساب. إذا عندك حساب، سجّل دخولك.';

  @override
  String get authErrorWeakPassword => 'اختر كلمة مرور أقوى.';

  @override
  String get authErrorInvalidEmail => 'اكتب إيميل صحيح.';

  @override
  String get authErrorInvalidPhone => 'اكتب رقم جوال قطري (8 أرقام).';

  @override
  String get authErrorInvalidCode => 'الرمز مو صحيح.';

  @override
  String get authErrorCodeExpired => 'الرمز انتهى. اطلب رمز جديد.';

  @override
  String get authErrorTooManyRequests =>
      'محاولات وايد. انتظر شوي وحاول مرة ثانية.';

  @override
  String get authErrorNetwork =>
      'ما فيه اتصال. تأكد من الإنترنت وحاول مرة ثانية.';

  @override
  String get authErrorRecentSignIn => 'لسلامتك، سجّل دخولك مرة ثانية أول.';

  @override
  String get authErrorCredentialInUse => 'هذا مربوط بحساب ثاني.';

  @override
  String get authErrorCancelled => 'تم إلغاء الدخول.';

  @override
  String get authErrorNotAvailable => 'هذا الخيار مو متوفر للحين.';

  @override
  String get authErrorPolicyOutdated =>
      'الشروط تحدّثت. اقرأها ووافق عليها مرة ثانية.';

  @override
  String get accountBlocked =>
      'ما تقدر تستخدم هذا الحساب في بالمرّة حالياً. إذا تشوف إن فيه خطأ، راسلنا.';

  @override
  String get profileTextNotAllowed =>
      'هذا النص غير مسموح في بالمرّة. لو سمحت غيّره.';

  @override
  String get completeProfileWrite => 'عندك مشكلة في حسابك؟ راسلنا';

  @override
  String get detailsTimesPhoneNote =>
      'الأوقات مقرّبة لأقرب ساعة. أكّد رقم جوالك لتشوف الأوقات الدقيقة وملاحظات المسافر.';

  @override
  String get authErrorProfileExists => 'ملفك موجود من قبل.';

  @override
  String get phoneLabel => 'رقم الجوال';

  @override
  String get phoneHint => '5555 1234';

  @override
  String get phonePrefix => '+974 ';

  @override
  String get phoneEnterBody => 'بنرسل رمز من 6 أرقام لرقم جوالك القطري.';

  @override
  String get phoneSendCode => 'أرسل الرمز';

  @override
  String phoneCodeSentTo(String phone) {
    return 'اكتب الرمز المكوّن من 6 أرقام اللي انرسل إلى $phone.';
  }

  @override
  String get phoneTestCodeHint =>
      'وضع التجربة: ما ينرسل SMS. تلقى الرمز في واجهة Firebase Emulator (Authentication) أو في السجل.';

  @override
  String get phoneCodeLabel => 'الرمز';

  @override
  String get phoneConfirm => 'تأكيد';

  @override
  String get phoneChangeNumber => 'تغيير الرقم';

  @override
  String get phoneResendCode => 'إعادة إرسال الرمز';

  @override
  String get phoneAddTitle => 'إضافة رقم الجوال';

  @override
  String get phoneAdded => 'تمت إضافة رقم الجوال وتوثيقه.';

  @override
  String get verifyEmailTitle => 'وثّق إيميلك';

  @override
  String verifyEmailBody(String email) {
    return 'أرسلنا رابط إلى $email. افتحه وارجع هنا.';
  }

  @override
  String get verifyEmailTestHint =>
      'وضع التجربة: الرابط موجود في سجل Firebase Emulator.';

  @override
  String get verifyEmailDone => 'فتحت الرابط';

  @override
  String get verifyEmailResend => 'أرسل الرابط مرة ثانية';

  @override
  String get verifyEmailSent => 'انرسل إيميل التوثيق.';

  @override
  String get verifyEmailNotYet => 'ما توثّق للحين. افتح الرابط في الإيميل أول.';

  @override
  String get completeProfileTitle => 'ملفك';

  @override
  String get completeProfileBody =>
      'كم معلومة عشان الناس يعرفون مع منو يتعاملون. إيميلك ورقمك يظلون خاصين.';

  @override
  String get completeProfileSubmit => 'حفظ ومتابعة';

  @override
  String get profileNameLabel => 'الاسم الكامل';

  @override
  String get profileNameHelper => 'يظهر للمستخدمين.';

  @override
  String get profileNameTooShort => 'قصير وايد';

  @override
  String get profileNoContactInfo =>
      'لا تكتب أرقام جوال أو إيميلات هنا. تظل خاصة.';

  @override
  String get profileCityLabel => 'المدينة / المنطقة';

  @override
  String get profileCountry => 'الدولة: قطر';

  @override
  String get profileBioLabel => 'نبذة قصيرة (اختياري)';

  @override
  String get profileBioHelper => 'مثلًا: أروح لوسيل كل جمعة.';

  @override
  String get profileAgeConfirm => 'عمري 18 سنة أو أكثر.';

  @override
  String get profileAgeRequired =>
      'لازم يكون عمرك 18 أو أكثر عشان تستخدم بالمرّة.';

  @override
  String get profilePoliciesConfirm =>
      'أوافق على شروط الخدمة وسياسة الخصوصية وإرشادات المجتمع.';

  @override
  String get profilePoliciesRequired => 'لازم توافق عشان تكمّل.';

  @override
  String policyTitle(String type) {
    String _temp0 = intl.Intl.selectLogic(type, {
      'terms': 'شروط الخدمة',
      'privacy': 'سياسة الخصوصية',
      'guidelines': 'إرشادات المجتمع',
      'other': 'السياسة',
    });
    return '$_temp0';
  }

  @override
  String get policyDraftBanner =>
      'مسودة للتجربة. لازم محامي يراجع هذا النص قبل الإطلاق.';

  @override
  String policyBody(String type) {
    String _temp0 = intl.Intl.selectLogic(type, {
      'terms': 'بالمرّة تربط ناس رايحين مكان مع ناس يبون أحد يجيب لهم شي. بالمرّة ما تتعامل مع الدفع. سعر الغرض والأجرة وطريقة الدفع يتفق عليها المستخدمين بينهم، وبالمرّة مو طرف في هذا الاتفاق. لازم يكون عمرك 18 أو أكثر. لا تطلب ولا تحمل أغراض ممنوعة. تقابلوا في أماكن عامة، احتفظ بالفواتير، واتفقوا قبل الشراء. ممكن نوقف الحسابات اللي تخالف هذي الشروط.',
      'privacy': 'نجمع اسمك وإيميلك ورقم جوالك ومدينتك وصورتك والمحتوى اللي تضيفه. إيميلك ورقمك خاصين: ما يشوفهم أي مستخدم، إلا إذا اخترت تشارك رقمك في محادثة طلب. ما نعرض موقعك المباشر. نشيل معلومات الموقع من الصور قبل الرفع. تقدر تحذف حسابك في أي وقت من الحساب والأمان، وهذا يحذف ملفك ومعلوماتك الخاصة وعناوينك وصورتك. المحادثات وتفاصيل الأغراض تنحذف بعد 6 شهور من نهاية الطلب، والرحلات والطلبات بعد 24 شهر، والبلاغات وإثباتاتها (ممكن يكون فيها اسم أو نص أو صورة) بعد 12 شهر من قرارنا، حتى لو حذفت حسابك. إذا فيه بلاغ أو مشكلة مفتوحة، نحتفظ باللي يخصها لين نقرر. والأسئلة لفريقنا تنحذف بعد 12 شهر. إذا كان الحساب موقوفًا وقت الحذف، نحتفظ برقم الجوال والإيميل وطريقة الدخول بشكل مشفّر لمدة 12 شهر، عشان ما يرجع الشخص بحساب جديد. سجل الإيقاف يبقى 12 شهر بعد حذف الحساب، والسجلات الداخلية اللي فيها رقم الحساب تبقى إلى 24 شهر. النجوم اللي عطيتها تبقى بدون اسمك.',
      'guidelines': 'كن صادق ومحترم. وصّف الأغراض بصدق. لا أغراض ممنوعة أو خطرة أو مقلّدة أو مقيّدة. لا معلومات تواصل في الملف العام أو ملاحظات الرحلة. تقابلوا في أماكن عامة. بلّغ عن أي شي مريب. المخالفات المتكررة أو الكبيرة تسبب إيقاف الحساب.',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get profileGuestBody =>
      'سجّل دخولك عشان تنشر رحلات وتطلب أغراض وتشوف طلباتك.';

  @override
  String get profileFinishTitle => 'كمّل ملفك';

  @override
  String get profileFinishBody =>
      'أضف اسمك ومنطقتك عشان تنشر رحلات وترسل طلبات وتدردش.';

  @override
  String get profileFinishButton => 'كمّل الملف';

  @override
  String get profileEdit => 'تعديل الملف';

  @override
  String get viewModeTitle => 'أستخدم بالمرّة كـ';

  @override
  String get viewModeCustomer => 'عميل';

  @override
  String get viewModeTraveler => 'مسافر';

  @override
  String get viewModeHelp => 'حساب واحد للثنين. بدّل متى ما تبي.';

  @override
  String get photoChange => 'تغيير الصورة';

  @override
  String get photoFromGallery => 'اختيار من المعرض';

  @override
  String get photoFromCamera => 'التقاط صورة';

  @override
  String get photoRemove => 'حذف الصورة';

  @override
  String get photoInvalid => 'ما نقدر نستخدم هذي الصورة. جرّب صورة ثانية.';

  @override
  String get photoPickFailed =>
      'ما قدرنا نفتح الصور أو الكاميرا. تأكد من صلاحيات التطبيق في الإعدادات.';

  @override
  String get photoPrivacyNote => 'نشيل معلومات الموقع من الصور قبل الرفع.';

  @override
  String get addressesTitle => 'العناوين المحفوظة';

  @override
  String get addressesAdd => 'إضافة عنوان';

  @override
  String get addressesEdit => 'تعديل العنوان';

  @override
  String addressesFull(int max) {
    return 'عندك $max عناوين، وهذا الحد. احذف عنوان عشان تضيف غيره.';
  }

  @override
  String get addressesEmptyTitle => 'ما فيه عناوين محفوظة';

  @override
  String get addressesEmptyBody =>
      'احفظ الأماكن اللي عادةً توصلك فيها الأغراض.';

  @override
  String get addressesPrivacyNote => 'عناوينك المحفوظة ما يشوفها أحد غيرك.';

  @override
  String get addressesDeleteTitle => 'تحذف العنوان؟';

  @override
  String addressesDeleteBody(String label) {
    return 'بينحذف \"$label\".';
  }

  @override
  String get addressLabel => 'الاسم';

  @override
  String get addressLabelHint => 'مثلًا: البيت، الدوام';

  @override
  String get addressArea => 'المنطقة';

  @override
  String get addressDetails => 'ملاحظة (اختياري)';

  @override
  String get addressDetailsHint => 'مثلًا: قريب البوابة الرئيسية';

  @override
  String areaName(String area) {
    String _temp0 = intl.Intl.selectLogic(area, {
      'doha': 'الدوحة',
      'al_rayyan': 'الريان',
      'al_wakrah': 'الوكرة',
      'al_khor': 'الخور',
      'al_shamal': 'الشمال',
      'umm_salal': 'أم صلال',
      'al_daayen': 'الضعاين',
      'al_shahaniya': 'الشحانية',
      'other': 'قطر',
    });
    return '$_temp0';
  }

  @override
  String get accountTitle => 'الحساب والأمان';

  @override
  String get accountPrivateNote =>
      'إيميلك ورقم جوالك خاصين. ما يشوفهم أي مستخدم.';

  @override
  String get accountNotAdded => 'ما انضاف';

  @override
  String get accountVerified => 'موثّق';

  @override
  String get accountNotVerified => 'غير موثّق';

  @override
  String get accountVerify => 'توثيق';

  @override
  String get emailAddTitle => 'إضافة إيميل';

  @override
  String get passwordChangeTitle => 'تغيير كلمة المرور';

  @override
  String get passwordCurrent => 'كلمة المرور الحالية';

  @override
  String get passwordNew => 'كلمة المرور الجديدة';

  @override
  String get passwordChanged => 'تم تغيير كلمة المرور.';

  @override
  String get verificationLevel1Help =>
      'المستوى 1 يحتاج إيميل موثّق ورقم جوال موثّق.';

  @override
  String get verificationStepEmail => 'الإيميل موثّق';

  @override
  String get verificationStepPhone => 'رقم الجوال موثّق';

  @override
  String get verificationCheckAgain => 'حدّث مستواي';

  @override
  String get deleteAccountTitle => 'حذف الحساب';

  @override
  String get deleteAccountBody =>
      'يحذف ملفك ومعلوماتك الخاصة وعناوينك المحفوظة وصورتك. ما تقدر ترجعه.';

  @override
  String get deleteAccountButton => 'احذف حسابي';

  @override
  String get deleteAccountConfirmTitle => 'تحذف حسابك؟';

  @override
  String get deleteAccountConfirmBody =>
      'ملفك ومعلوماتك الخاصة وعناوينك وصورتك بتنحذف نهائيًا. بعض السجلات، مثل الطلبات القديمة والبلاغات وإثباتاتها، تبقى لمدة محدودة. وإذا حسابك موقوف، رقمك وإيميلك وطريقة دخولك يبقون ممنوعين 12 شهر. التفاصيل في سياسة الخصوصية.';

  @override
  String get deleteAccountUnderstand => 'فاهم إن هذا ما يرجع.';

  @override
  String get deleteAccountWorking => 'جارٍ حذف حسابك…';

  @override
  String get deleteAccountDone => 'انحذف حسابك.';

  @override
  String get deleteAccountSignInAgainTitle => 'سجّل دخولك مرة ثانية';

  @override
  String get deleteAccountSignInAgainBody =>
      'لسلامتك، سجّل دخولك مرة ثانية وبعدين احذف حسابك.';

  @override
  String get yourDataTitle => 'بياناتك';

  @override
  String get yourDataIntro => 'وش نحتفظ فيه، وكم المدة، ووش تقدر تسوي.';

  @override
  String get yourDataKeepTitle => 'كم مدة نحتفظ فيها';

  @override
  String get yourDataChats => 'المحادثات وتفاصيل الأغراض';

  @override
  String get yourDataChatsBody =>
      'تنحذف بعد 6 شهور من نهاية الطلب. اسم الغرض والأجرة والحالة تبقى أكثر.';

  @override
  String get yourDataOrders => 'الرحلات والطلبات';

  @override
  String get yourDataOrdersBody => 'تنحذف بعد 24 شهر من نهايتها.';

  @override
  String get yourDataReports => 'البلاغات والمشاكل';

  @override
  String get yourDataReportsBody => 'تنحذف مع إثباتاتها بعد 12 شهر من قرارنا.';

  @override
  String get yourDataHelp => 'أسئلتك لفريقنا';

  @override
  String get yourDataHelpBody => 'تنحذف بعد 12 شهر من قفل السؤال.';

  @override
  String get yourDataAccount => 'الملف والتقييمات والعناوين والمفضلة';

  @override
  String get yourDataAccountBody =>
      'تبقى إلى أن تحذف حسابك. النجوم اللي عطيتها تبقى بدون اسمك.';

  @override
  String get yourDataOpenNote =>
      'إذا فيه بلاغ أو مشكلة مفتوحة، نحتفظ باللي يخصها لين نقرر. البلاغات والمشاكل تبقى 12 شهر بعد القرار، حتى لو حذفت حسابك. وسجل الإيقاف يبقى 12 شهر بعد حذف الحساب، والسجلات الداخلية إلى 24 شهر.';

  @override
  String get yourDataSafetyTitle => 'فحوصات السلامة';

  @override
  String get yourDataSafetyBody =>
      'عشان سلامة الجميع نعدّ بعض الأشياء، مثل البلاغات والحظر والطلبات الملغية والنصوص المرفوضة. إذا طلع شي غير عادي، يراجعه شخص من فريقنا. نحذف هذي الأرقام بعد 30 يوم من آخر استخدام. التطبيق ما يوقف أي حساب من نفسه.';

  @override
  String get yourDataChoicesTitle => 'وش تقدر تسوي';

  @override
  String get yourDataPrivateNote =>
      'إيميلك ورقم جوالك خاصين. الناس يشوفون رقمك فقط إذا شاركته في محادثة طلب.';

  @override
  String get chatRemovedTitle => 'الرسائل انحذفت';

  @override
  String get chatRemovedBody => 'نحذف المحادثات بعد 6 شهور من نهاية الطلب.';

  @override
  String get askToBring => 'اطلب توصيل غرضك';

  @override
  String get availabilityAccepting => 'يستقبل طلبات';

  @override
  String get availabilityClosed => 'مغلقة';

  @override
  String get availabilityFull => 'ممتلئة';

  @override
  String get clearAll => 'مسح الكل';

  @override
  String get clearFilters => 'مسح الفلاتر';

  @override
  String get close => 'إغلاق';

  @override
  String get detailsCapacity => 'وش يقدر يشيل';

  @override
  String get detailsDelivery => 'طريقة التسليم';

  @override
  String get detailsFee => 'أجرة التوصيل';

  @override
  String get detailsFeeNote =>
      'للعلم فقط. تتفق مع المسافر على الأجرة وطريقة الدفع. التطبيق لا يتعامل مع الأموال.';

  @override
  String get detailsLocationPrivacy =>
      'نعرض المنطقة التقريبية فقط. لا نشارك موقع المسافر الدقيق أبدًا.';

  @override
  String get detailsNotes => 'ملاحظات';

  @override
  String get detailsTimesRoundedNote =>
      'الأوقات مقرّبة لأقرب ساعة. سجّل الدخول لتشوف الأوقات الدقيقة.';

  @override
  String get detailsTraveler => 'المسافر';

  @override
  String get detailsTripClosed => 'هذي الرحلة مغلقة';

  @override
  String get detailsTripFull => 'هذي الرحلة ممتلئة';

  @override
  String get detailsWhen => 'متى';

  @override
  String get detailsWhere => 'وين';

  @override
  String get detailsYourTrip => 'هذي رحلتك';

  @override
  String get favoritesDestinations => 'الأماكن';

  @override
  String get favoritesLimit => 'تقدر تحفظ 100 مفضلة كحد أقصى. احذف وحدة أولاً.';

  @override
  String get favoritesNoDestinations => 'ما فيه أماكن محفوظة بعد.';

  @override
  String get favoritesNoDestinationsHint =>
      'احفظ مكان من صفحة الرحلة عشان تلقى رحلاته بسرعة.';

  @override
  String get favoritesNoTravelers => 'ما تتابع أحد بعد.';

  @override
  String get favoritesNoTravelersHint =>
      'تابع المسافرين اللي تثق فيهم من رحلتهم أو صفحتهم.';

  @override
  String get favoritesSeeTrips => 'شوف الرحلات لهذا المكان';

  @override
  String get favoritesTitle => 'المفضلة';

  @override
  String get favoritesTravelers => 'المسافرين';

  @override
  String get filterAcceptingOnly => 'الرحلات اللي تستقبل طلبات فقط';

  @override
  String get filterAfternoon => 'الظهر';

  @override
  String get filterAny => 'الكل';

  @override
  String get filterAnyArea => 'أي منطقة';

  @override
  String get filterApply => 'اعرض النتائج';

  @override
  String get filterCategory => 'الفئة';

  @override
  String get filterDay => 'اليوم';

  @override
  String get filterEvening => 'المساء';

  @override
  String get filterFee => 'أجرة التوصيل (ر.ق)';

  @override
  String get filterFeeHint => 'أقل أجرة يتوقعها المسافر. للعلم فقط.';

  @override
  String get filterFeeMax => 'إلى';

  @override
  String get filterFeeMin => 'من';

  @override
  String get filterFeeOrder => 'لازم يكون أكبر من \"من\".';

  @override
  String get filterMorning => 'الصبح';

  @override
  String get filterNight => 'الليل';

  @override
  String get filterRating => 'تقييم المسافر';

  @override
  String get filterRemove => 'إزالة الفلتر';

  @override
  String get filterReset => 'إعادة ضبط';

  @override
  String get filterStartArea => 'منطقة الانطلاق';

  @override
  String get filterTimeOfDay => 'وقت اليوم';

  @override
  String get filterTitle => 'الفلاتر';

  @override
  String get filterToday => 'اليوم';

  @override
  String get filterTomorrow => 'بكرة';

  @override
  String get filterVerifiedOnly => 'المسافرين الموثّقين فقط';

  @override
  String get followTraveler => 'متابعة';

  @override
  String get homeAreaHint =>
      'نستخدمها لـ\"قريب منك\" والمسافات. ما نستخدم موقعك عبر GPS.';

  @override
  String get homeAreaTitle => 'منطقتك';

  @override
  String get loadMore => 'عرض المزيد';

  @override
  String get loadMoreFailed => 'ما قدرنا نحمّل رحلات أكثر.';

  @override
  String get mapNoPlaces => 'ما فيه رحلات نعرضها على الخريطة.';

  @override
  String get mapSimpleNote =>
      'خريطة مبسطة. الدبابيس تبيّن أماكن عامة فيها رحلات، مو أشخاص.';

  @override
  String get mapTapPin => 'اضغط على دبوس عشان تشوف رحلاته.';

  @override
  String get moreOptions => 'خيارات أكثر';

  @override
  String get ok => 'حسناً';

  @override
  String get reportAlready => 'سبق وبلّغت عن هذي الرحلة. شكرًا لك.';

  @override
  String get reportAlreadyThis => 'سبق وبلّغت عن هذا. شكرًا لك.';

  @override
  String get reportChooseReason => 'اختر السبب.';

  @override
  String get reportNoteLabel => 'تفاصيل إضافية (اختياري)';

  @override
  String get reportReasonContact => 'ينشر رقم أو بيانات تواصل';

  @override
  String get reportReasonOffensive => 'مسيء أو جارح';

  @override
  String get reportReasonOther => 'شيء آخر';

  @override
  String get reportReasonProhibited => 'أغراض ممنوعة أو غير قانونية';

  @override
  String get reportReasonScam => 'يبدو احتيال';

  @override
  String get reportSend => 'أرسل البلاغ';

  @override
  String get reportSent => 'تم إرسال البلاغ. فريقنا بيراجعه.';

  @override
  String get reportTrip => 'بلّغ عن الرحلة';

  @override
  String get reportTripBody => 'قل لنا وش المشكلة. المسافر ما بيعرف مين بلّغ.';

  @override
  String get reportTripTitle => 'بلّغ عن هذي الرحلة';

  @override
  String get saveDestination => 'احفظ المكان';

  @override
  String get searchClearRecent => 'مسح';

  @override
  String get searchClearText => 'مسح النص';

  @override
  String get searchNoPlaces => 'ما فيه أماكن مطابقة';

  @override
  String get searchNoPlacesHint =>
      'جرّب كتابة ثانية، أو ابحث عن المكان بالعربي أو الإنجليزي.';

  @override
  String get searchNoResults => 'ما فيه رحلات مطابقة';

  @override
  String get searchNoResultsHint => 'جرّب فلاتر أقل أو مكان ثاني.';

  @override
  String get searchNoneYet => 'ما لقينا شي في أول الرحلات';

  @override
  String get searchNoneYetHint =>
      'فيه رحلات أكثر. اضغط \"عرض المزيد\" أو جرّب فلاتر أقل.';

  @override
  String get searchNoneYetSortHint =>
      'شفنا أول الرحلات بس. جرّب فلاتر أقل، أو رتّب حسب الأقرب انتهاءً.';

  @override
  String get searchPlaces => 'الأماكن';

  @override
  String get searchRecent => 'عمليات البحث الأخيرة';

  @override
  String get searchRecentPrivacy => 'محفوظة على هذا الجوال فقط.';

  @override
  String get searchRemoveRecent => 'إزالة';

  @override
  String get searchTitle => 'بحث';

  @override
  String get sectionForYou => 'مختارة لك';

  @override
  String get sectionForYouHint =>
      'حسب أماكنك المحفوظة والمسافرين اللي تتابعهم وبحثك.';

  @override
  String get sortEndingSoonest => 'الأقرب انتهاءً';

  @override
  String get sortEndingSoonestNote => 'مرتبة حسب وقت العودة المتوقع.';

  @override
  String get sortHighestRating => 'الأعلى تقييماً';

  @override
  String get sortLowestFee => 'الأقل أجرة';

  @override
  String get sortNearest => 'الأقرب';

  @override
  String get sortNewest => 'الأحدث';

  @override
  String get sortTitle => 'ترتيب';

  @override
  String get travelerNoTrips => 'ما فيه رحلات قادمة.';

  @override
  String get travelerNotFound => 'هذا الملف غير متاح.';

  @override
  String get travelerProfileTitle => 'الملف الشخصي';

  @override
  String get travelerUpcomingTrips => 'الرحلات القادمة';

  @override
  String get tripDetailsTitle => 'تفاصيل الرحلة';

  @override
  String get tripNotFound => 'هذي الرحلة غير متاحة.';

  @override
  String get tripNotFoundHint => 'يمكن انتهت أو انحذفت.';

  @override
  String get unfollowTraveler => 'تتابعه';

  @override
  String get unsaveDestination => 'محفوظ';

  @override
  String get viewList => 'قائمة';

  @override
  String get viewMap => 'خريطة';

  @override
  String filterFeeChip(String min, String max) {
    return 'الأجرة من $min إلى $max';
  }

  @override
  String filterFeeInvalid(int max) {
    return 'أدخل من 0 إلى $max.';
  }

  @override
  String filterRatingAtLeast(int rating) {
    return '$rating نجوم أو أكثر';
  }

  @override
  String filterTitleCount(int count) {
    return 'الفلاتر ($count)';
  }

  @override
  String homeAreaChangeLabel(String area) {
    return 'منطقتك: $area. تغيير';
  }

  @override
  String mapPinLabel(String place, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count رحلة',
      many: '$count رحلة',
      few: '$count رحلات',
      two: 'رحلتان',
      one: 'رحلة واحدة',
      zero: 'لا رحلات',
    );
    return '$place، $_temp0';
  }

  @override
  String mapTripsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count رحلة',
      many: '$count رحلة',
      few: '$count رحلات',
      two: 'رحلتان',
      one: 'رحلة واحدة',
      zero: 'لا رحلات',
    );
    return '$_temp0';
  }

  @override
  String ratingWithCount(String rating, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'من $count شخص',
      few: 'من $count أشخاص',
      two: 'من شخصين',
      one: 'من شخص واحد',
    );
    return 'التقييم $rating ($_temp0)';
  }

  @override
  String searchNoPlaceTrips(String query) {
    return 'ما فيه مكان يطابق \"$query\"';
  }

  @override
  String sortBy(String sort) {
    return 'الترتيب: $sort';
  }

  @override
  String sortWindowNote(int count) {
    return 'مرتبة من أول $count رحلة. استخدم الفلاتر لتضييق القائمة.';
  }

  @override
  String timeAbout(String time) {
    return 'حوالي $time';
  }

  @override
  String tripFromArea(String area) {
    return 'من $area';
  }

  @override
  String searchPlacesCappedNote(int count) {
    return 'نعرض رحلات أول $count مكان مطابق. اكتب أكثر عشان تضيّق البحث.';
  }

  @override
  String joinDot(String first, String second) {
    return '$first · $second';
  }

  @override
  String get unfollowAction => 'إلغاء المتابعة';

  @override
  String get unsaveAction => 'إزالة من المحفوظات';

  @override
  String get placesLoadFailed => 'ما قدرنا نحمّل الأماكن.';

  @override
  String get refreshFailed => 'ما قدرنا نحدّث. نعرض آخر قائمة.';

  @override
  String get placeNotAvailable => 'هذا المكان غير متاح.';

  @override
  String errorDepartureTooFar(int days) {
    return 'اختر وقتاً خلال $days يوم من اليوم.';
  }

  @override
  String errorTripTooLong(int days) {
    return 'لازم يكون الرجوع خلال $days أيام من الانطلاق.';
  }

  @override
  String get wizardEditTitle => 'تعديل الرحلة';

  @override
  String get wizardSaveChanges => 'حفظ التعديلات';

  @override
  String get tripUpdated => 'تم تحديث الرحلة.';

  @override
  String get draftResumeTitle => 'تكمّل رحلتك؟';

  @override
  String get draftResumeBody => 'عندك رحلة ما اكتملت محفوظة على هذا الجوال.';

  @override
  String get draftResumeContinue => 'كمّل';

  @override
  String get draftResumeStartOver => 'ابدأ من جديد';

  @override
  String get phoneNeededTitle => 'أضف رقم جوالك أولاً';

  @override
  String get phoneNeededBody =>
      'عشان تنشر رحلة، حسابك يحتاج رقم جوال. ما أحد يشوفه إلا إذا اخترت تشاركه في محادثة طلب.';

  @override
  String get phoneNeededAction => 'أضف رقم الجوال';

  @override
  String get myTripsTitle => 'رحلاتي';

  @override
  String get myTripsOpen => 'رحلات مفتوحة';

  @override
  String get myTripsPast => 'رحلات سابقة';

  @override
  String get myTripsEmpty => 'ما نشرت أي رحلة للحين.';

  @override
  String myTripsOpenCount(int count, int max) {
    return 'الرحلات المفتوحة: $count من $max';
  }

  @override
  String get myTripsLoadFailed => 'ما قدرنا نحمّل رحلاتك.';

  @override
  String get tripStatusDraft => 'مسودة';

  @override
  String get tripStatusPublished => 'منشورة';

  @override
  String get tripStatusActive => 'في الطريق';

  @override
  String get tripStatusCompleted => 'تمّت';

  @override
  String get tripStatusCancelled => 'ملغاة';

  @override
  String get tripStatusExpired => 'انتهت';

  @override
  String get tripEdit => 'تعديل الرحلة';

  @override
  String get tripCancel => 'إلغاء الرحلة';

  @override
  String get tripCancelConfirmTitle => 'تلغي هذي الرحلة؟';

  @override
  String get tripCancelConfirmBody =>
      'بتنشال من البحث، وما تقدر تتراجع عن الإلغاء.';

  @override
  String get tripCancelKeep => 'خلّ الرحلة';

  @override
  String get tripCancelled => 'تم إلغاء الرحلة.';

  @override
  String get notNow => 'مو الحين';

  @override
  String get tripMarkDone => 'خلصت الرحلة';

  @override
  String get tripMarkDoneConfirmTitle => 'خلصت رحلتك؟';

  @override
  String get tripMarkDoneConfirmBody => 'بتنشال من البحث.';

  @override
  String get tripMarkedDone => 'تمام، الرحلة خلصت.';

  @override
  String get tripActionPhoneRequired => 'أضف رقم جوال لحسابك أولاً.';

  @override
  String tripActionOpenLimit(int max) {
    return 'عندك $max رحلات مفتوحة. ألغِ رحلة أو أنهِها أولاً.';
  }

  @override
  String get tripActionRateLimited =>
      'محاولات كثيرة. انتظر شوي وحاول مرة ثانية.';

  @override
  String get tripActionNotEditable => 'ما تقدر تعدّل هذي الرحلة الحين.';

  @override
  String get tripActionHasCommitments =>
      'هذي الرحلة فيها طلبات مقبولة، فما تقدر تعدّلها.';

  @override
  String get tripActionHasPurchasedOrders =>
      'سبق واشتريت غرض لهالرحلة. خلّص طلباتك أول.';

  @override
  String get tripActionNotAllowedNow => 'ما تقدر تسوي هذا على الرحلة الحين.';

  @override
  String get tripActionContactInfo =>
      'الملاحظات ما تقبل أرقام جوال أو إيميلات أو روابط أو حسابات تواصل.';

  @override
  String get tripActionPlaceNotFound =>
      'هذا المكان ما عاد في القائمة. اختر مكاناً ثانياً.';

  @override
  String get tripActionInvalid => 'بعض التفاصيل غير صحيحة. راجعها لو سمحت.';

  @override
  String get tripActionInternational => 'الرحلات خارج قطر غير متاحة للحين.';

  @override
  String get tripActionNotFound => 'ما لقينا الرحلة.';

  @override
  String get tripActionSuspended => 'حسابك موقوف.';

  @override
  String get tripActionSignIn => 'سجّل دخولك مرة ثانية لو سمحت.';

  @override
  String get tripActionNetwork =>
      'ما في اتصال. تأكد من الإنترنت وحاول مرة ثانية.';

  @override
  String get tripActionUnknown => 'صار خطأ. حاول مرة ثانية.';

  @override
  String get accountGoneSignedOut => 'تم تسجيل خروجك لأن حسابك ما عاد متاحاً.';

  @override
  String mapGroupTrips(int count) {
    return 'رحلات هنا: $count';
  }

  @override
  String get mapGroupHint => 'كبّر الخريطة أو اختر رحلة.';

  @override
  String get draftSaveForLater => 'احفظها لوقت لاحق';

  @override
  String get reviewChange => 'تغيير';

  @override
  String get editDiscardTitle => 'تطلع بدون حفظ؟';

  @override
  String get editDiscardBody => 'بتضيع تعديلاتك.';

  @override
  String get editNotPossible => 'ما تقدر تعدّل هذي الرحلة الحين.';

  @override
  String get backToTrip => 'الرجوع للرحلة';

  @override
  String get requestsTitle => 'طلباتي';

  @override
  String get requestsSent => 'طلبت أنا';

  @override
  String get requestsReceived => 'على رحلاتي';

  @override
  String get requestsSentEmpty => 'ما طلبت من أحد بعد.';

  @override
  String get requestsSentEmptyHint =>
      'دوّر على رحلة واطلب من المسافر يجيب غرضك.';

  @override
  String get requestsReceivedEmpty => 'ما في طلبات على رحلاتك بعد.';

  @override
  String get requestsReceivedEmptyHint =>
      'لما أحد يطلب منك تجيب له شي، بيطلع هنا.';

  @override
  String get requestsFindTrip => 'دوّر على رحلة';

  @override
  String get requestsLoadMoreFailed => 'ما قدرنا نحمّل طلبات أكثر.';

  @override
  String requestStatus(String status) {
    String _temp0 = intl.Intl.selectLogic(status, {
      'submitted': 'انرسل',
      'reviewing': 'شافه المسافر',
      'negotiating': 'جاري الاتفاق على الأجرة',
      'quoteAccepted': 'تم الاتفاق',
      'rejected': 'مرفوض',
      'cancelled': 'ملغي',
      'expired': 'انتهى',
      'other': 'طلب',
    });
    return '$_temp0';
  }

  @override
  String requestCloseReason(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'declined': 'المسافر رفض هالطلب.',
      'tripFull': 'الرحلة امتلت.',
      'byCustomer': 'صاحب الطلب ألغاه.',
      'byTraveler': 'المسافر ألغى هالطلب.',
      'tripCancelled': 'الرحلة انلغت.',
      'tripClosed': 'الرحلة خلصت.',
      'offerExpired': 'آخر عرض انتهى بدون رد.',
      'suspended': 'تم إيقاف أحد الحسابات.',
      'accountDeleted': 'أحد الحسابات انحذف.',
      'closed': 'هالطلب انسكّر.',
      'orderExpired': 'انتهى الوقت.',
      'adminDecision': 'فريقنا قرر إلغاءه.',
      'other': 'هالطلب مسكّر.',
    });
    return '$_temp0';
  }

  @override
  String declineReasonLabel(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'notAvailable': 'ما أقدر الحين',
      'itemNotFound': 'الغرض ما ينباع هناك',
      'tooFar': 'مكان التسليم بعيد علي',
      'feeTooLow': 'الأجرة قليلة',
      'other': 'سبب ثاني',
    });
    return '$_temp0';
  }

  @override
  String offerStatusLabel(String status) {
    String _temp0 = intl.Intl.selectLogic(status, {
      'open': 'بانتظار الرد',
      'countered': 'انرد عليه بعرض ثاني',
      'accepted': 'مقبول',
      'expired': 'انتهى',
      'closed': 'مسكّر',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get requestFormTitle => 'اطلب من المسافر يجيبه لك';

  @override
  String get requestItemName => 'اسم الغرض';

  @override
  String get requestItemNameHint => 'مثال: قهوة ستاربكس';

  @override
  String get requestDescription => 'الوصف (اختياري)';

  @override
  String get requestQuantity => 'الكمية';

  @override
  String get requestPrice => 'سعر الغرض التقريبي (ر.ق)';

  @override
  String get requestBudget => 'أقصى ميزانية (ر.ق)';

  @override
  String get requestBudgetHint => 'أكثر مبلغ يصرفه المسافر على الغرض.';

  @override
  String get requestFee => 'الأجرة اللي تقترحها (ر.ق)';

  @override
  String requestFeeHint(String fee) {
    return 'المسافر يطلب من $fee. تقدرون تتفقون على أجرة ثانية.';
  }

  @override
  String get requestBrand => 'الماركة المفضلة (اختياري)';

  @override
  String get requestAltAllowed => 'يمشي غرض مشابه';

  @override
  String get requestAltAllowedHint => 'إذا الغرض نفسه مو موجود.';

  @override
  String get requestAltNo => 'الغرض نفسه بس';

  @override
  String get requestLink => 'رابط المنتج (اختياري)';

  @override
  String get requestLinkHint => 'رابط متجر يبدأ بـ https://';

  @override
  String get requestDelivery => 'طريقة التسليم';

  @override
  String get requestInstructions => 'تعليمات خاصة (اختياري)';

  @override
  String get requestPhoto => 'صورة الغرض (اختياري)';

  @override
  String get requestPhotoAdd => 'أضف صورة';

  @override
  String get requestPhotoRemove => 'احذف الصورة';

  @override
  String get requestPhotoPrivacy =>
      'تشوفها أنت وهالمسافر بس. نشيل بيانات الموقع منها.';

  @override
  String get requestAllowedConfirm => 'هالغرض مسموح: مو من الممنوعات.';

  @override
  String get requestSeeGuidelines => 'اقرأ إرشادات المجتمع';

  @override
  String get requestSafetyTitle => 'قبل لا يشتري المسافر';

  @override
  String get requestSafetyNote =>
      'اتفقوا متى وكيف تدفع قبل لا يشتري المسافر. بالمرّة ما تتعامل مع الدفع. احتفظوا بالفواتير وتقابلوا في أماكن عامة.';

  @override
  String requestTotalInfo(String total, String price, String fee) {
    return 'تقريباً $total بالمجموع: الغرض $price + الأجرة $fee. للعلم فقط.';
  }

  @override
  String get requestSend => 'أرسل الطلب';

  @override
  String get requestSentMessage => 'انرسل الطلب.';

  @override
  String get requestFormClosed => 'ما تقدر تطلب على هالرحلة الحين.';

  @override
  String get requestPhoneNeededBody =>
      'عشان ترسل طلب، حسابك يحتاج رقم جوال. ما أحد يشوفه إلا إذا اخترت تشاركه في محادثة طلب.';

  @override
  String get requestFixErrors => 'راجع الخانات المحددة.';

  @override
  String get requestRepeatPrefilled => 'عبّيناه من طلبك السابق. راجع التفاصيل.';

  @override
  String get requestErrorRequired => 'مطلوب';

  @override
  String get requestErrorTooShort => 'قصير وايد';

  @override
  String requestErrorTooLong(int max) {
    return 'طويل وايد (الحد $max حرف)';
  }

  @override
  String requestErrorRange(int min, int max) {
    return 'اكتب رقم صحيح من $min إلى $max';
  }

  @override
  String get requestErrorBudget => 'الميزانية لازم تكون على الأقل سعر الغرض.';

  @override
  String get requestErrorContact =>
      'بدون أرقام جوال أو إيميلات أو روابط أو حسابات تواصل.';

  @override
  String get requestErrorLink => 'استخدم رابط متجر يبدأ بـ https://';

  @override
  String get requestErrorAllowed => 'أكّد إن الغرض مسموح.';

  @override
  String get requestErrorDelivery => 'اختر طريقة التسليم.';

  @override
  String get requestDetailsTitle => 'الطلب';

  @override
  String get requestNotAvailable => 'هالطلب مو متاح.';

  @override
  String get requestNotAvailableHint => 'يمكن يخص شخص ثاني أو انحذف.';

  @override
  String get requestSectionItem => 'الغرض';

  @override
  String get requestSectionTrip => 'الرحلة';

  @override
  String get requestSectionPeople => 'الأشخاص';

  @override
  String get requestSectionOffers => 'عروض الأجرة';

  @override
  String requestQuantityLine(int count) {
    return 'الكمية: $count';
  }

  @override
  String requestBrandLine(String brand) {
    return 'الماركة: $brand';
  }

  @override
  String requestLinkLine(String host) {
    return 'الرابط: $host';
  }

  @override
  String get requestLinkCopy => 'انسخ الرابط';

  @override
  String get requestLinkCopied => 'انتسخ الرابط. تأكد منه قبل لا تفتحه.';

  @override
  String requestPriceLine(String amount) {
    return 'سعر الغرض التقريبي: $amount';
  }

  @override
  String requestBudgetLine(String amount) {
    return 'أقصى ميزانية: $amount';
  }

  @override
  String requestInstructionsLine(String text) {
    return 'التعليمات: $text';
  }

  @override
  String get requestDeletedUser => 'مستخدم محذوف';

  @override
  String get requestTextRemoved => 'انحذفت التفاصيل';

  @override
  String requestCustomerLine(String name) {
    return 'صاحب الطلب: $name';
  }

  @override
  String requestTravelerLine(String name) {
    return 'المسافر: $name';
  }

  @override
  String requestCurrentOffer(String amount) {
    return 'العرض الحالي: $amount';
  }

  @override
  String requestOfferExpires(String time) {
    return 'الرد قبل $time';
  }

  @override
  String requestAgreedTitle(String amount) {
    return 'تم الاتفاق على الأجرة: $amount';
  }

  @override
  String get requestFeeInfoNote =>
      'الأجور للعلم فقط. بالمرّة ما تتعامل مع الدفع.';

  @override
  String get requestWaitingOther => 'ننتظر رد الطرف الثاني على عرضك.';

  @override
  String requestOfferYou(String amount) {
    return 'عرضت $amount';
  }

  @override
  String requestOfferCustomer(String amount) {
    return 'صاحب الطلب عرض $amount';
  }

  @override
  String requestOfferTraveler(String amount) {
    return 'المسافر عرض $amount';
  }

  @override
  String requestOfferNote(String note) {
    return 'ملاحظة: $note';
  }

  @override
  String requestAccept(String amount) {
    return 'اقبل $amount';
  }

  @override
  String get requestCounter => 'اعرض أجرة ثانية';

  @override
  String get requestDecline => 'ارفض';

  @override
  String get requestCancelAction => 'ألغِ الطلب';

  @override
  String requestAcceptTitle(String amount) {
    return 'توافق على $amount؟';
  }

  @override
  String requestAcceptBody(String total) {
    return 'الأجرة بتنحفظ لكم الثنين. مع الغرض تقريباً $total بالمجموع. اتفقوا متى وكيف الدفع قبل الشراء. بالمرّة ما تتعامل مع الدفع.';
  }

  @override
  String get requestAcceptYes => 'موافق';

  @override
  String get requestAcceptedMessage => 'تم الاتفاق على الأجرة.';

  @override
  String get requestCounterFee => 'الأجرة (ر.ق)';

  @override
  String get requestCounterNote => 'ملاحظة قصيرة (اختياري)';

  @override
  String get requestCounterSend => 'أرسل العرض';

  @override
  String get requestCounterSentMessage => 'انرسل العرض.';

  @override
  String requestOffersLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'بقى $count عرض',
      few: 'بقى $count عروض',
      two: 'بقى عرضين',
      one: 'بقى عرض واحد',
      zero: 'ما بقى عروض',
    );
    return '$_temp0';
  }

  @override
  String get requestDeclineTitle => 'ترفض هالطلب؟';

  @override
  String get requestDeclineReason => 'السبب (اختياري)';

  @override
  String get requestDeclinedMessage => 'انرفض الطلب.';

  @override
  String get requestCancelTitle => 'تلغي هالطلب؟';

  @override
  String get requestCancelBody => 'المسافر بيشوف إنك ألغيته.';

  @override
  String get requestCancelledMessage => 'انلغى الطلب.';

  @override
  String get requestKeep => 'خلّه';

  @override
  String get requestAgain => 'اطلب مرة ثانية';

  @override
  String get requestAgainHint =>
      'اختر رحلة مفتوحة لنفس المكان. تفاصيلك معبّاة.';

  @override
  String get requestViewTrip => 'شوف الرحلة';

  @override
  String requestTripRequests(int count) {
    return 'الطلبات ($count)';
  }

  @override
  String get requestTripRequestsTitle => 'طلبات هالرحلة';

  @override
  String get requestTripRequestsEmpty => 'ما في طلبات على هالرحلة بعد.';

  @override
  String requestCardFee(String amount) {
    return 'الأجرة $amount';
  }

  @override
  String requestFailure(String code) {
    String _temp0 = intl.Intl.selectLogic(code, {
      'phoneRequired': 'أضف رقم جوال أولاً.',
      'ownTrip': 'هذي رحلتك.',
      'tripClosed': 'هالرحلة ما تستقبل طلبات الحين.',
      'tripFull': 'هالرحلة ممتلئة.',
      'declinedBefore': 'المسافر رفض طلبك على هالرحلة.',
      'openRequestOnTrip': 'عندك طلب مفتوح على هالرحلة.',
      'openRequestsLimit': 'عندك 10 طلبات مفتوحة. انتظر الردود أو ألغِ واحد.',
      'tripWaitingLimit': 'هالرحلة فيها طلبات كثيرة تنتظر. جرّب بعدين.',
      'offersLimit': 'ما تقدر ترسل عروض أكثر على هالطلب. اقبل أو ارفض أو ألغِ.',
      'offerExpired': 'هالعرض انتهى.',
      'offerChanged': 'العرض تغيّر. شيّك عليه مرة ثانية.',
      'ownOffer': 'أنت اللي عرضت. انتظر الرد.',
      'notOpen': 'هالطلب مو مفتوح الحين.',
      'otherUnavailable': 'الطرف الثاني مو متاح.',
      'contactInfo': 'بدون أرقام جوال أو إيميلات أو روابط أو حسابات تواصل.',
      'itemNotAllowed':
          'هذا ممنوع في بالمرّة. عدّل النص، أو شوف قائمة الأغراض الممنوعة.',
      'badLink': 'هالرابط مو مسموح. استخدم رابط متجر يبدأ بـ https://',
      'photoInvalid': 'ما قدرنا نستخدم الصورة. اختر صورة ثانية.',
      'invalidInput': 'بعض التفاصيل غلط. راجعها.',
      'rateLimited': 'محاولات كثيرة. انتظر شوي وجرّب مرة ثانية.',
      'notFound': 'هالطلب مو متاح.',
      'suspended': 'حسابك موقوف.',
      'blocked': 'ما تقدر تستخدم هذا الحساب في بالمرّة حالياً. إذا تشوف إن فيه خطأ، راسلنا.',
      'signInRequired': 'سجّل دخولك مرة ثانية.',
      'network': 'ما في اتصال. تأكد من الإنترنت وجرّب مرة ثانية.',
      'other': 'صار خطأ. جرّب مرة ثانية.',
    });
    return '$_temp0';
  }

  @override
  String get sampleDataTag => 'بيانات تجريبية';

  @override
  String get requestYourTurn => 'دورك: رد على هذا العرض.';

  @override
  String get requestOfferExpiredWaiting =>
      'انتهى هذا العرض بدون رد. الطلب بيتسكّر قريب.';

  @override
  String get requestNotNow => 'مو الحين';

  @override
  String get requestTripRequestsAll => 'الطلبات';

  @override
  String get requestTripRequestsMany => 'الطلبات (+20)';

  @override
  String get requestOffersEmpty => 'ما في عروض للحين.';

  @override
  String get requestMoreDetails => 'تفاصيل أكثر (اختياري)';

  @override
  String get requestMoreDetailsHint =>
      'الوصف، الماركة، الرابط، التعليمات والصورة.';

  @override
  String get chatTitle => 'المحادثة';

  @override
  String get chatNotAvailable => 'هذي المحادثة غير متاحة';

  @override
  String get chatMenu => 'خيارات المحادثة';

  @override
  String get chatOpen => 'المحادثة';

  @override
  String chatOpenUnread(int count) {
    return 'المحادثة ($count جديدة)';
  }

  @override
  String chatUnreadTab(String tab, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count رسالة غير مقروءة',
      few: '$count رسائل غير مقروءة',
      two: 'رسالتين غير مقروءة',
      one: 'رسالة وحدة غير مقروءة',
    );
    return '$tab، $_temp0';
  }

  @override
  String chatUnreadCount(int count) {
    return '$count جديدة';
  }

  @override
  String get chatNotSent => 'ما انرسلت';

  @override
  String chatCaptionTooLong(int max) {
    return 'التعليق لازم ما يزيد عن $max حرف.';
  }

  @override
  String get chatLiveError => 'الرسائل وقفت عن التحديث. تأكد من الاتصال.';

  @override
  String get chatSafety =>
      'اتفقوا على طريقة ووقت الدفع قبل شراء أي شيء. بالمرّة ما يتعامل مع المدفوعات. لا تشارك بيانات البطاقة أو الحساب البنكي أبدًا.';

  @override
  String get chatShareTip => 'للتواصل بالهاتف، استخدم «شارك رقمي» من القائمة.';

  @override
  String get chatEmptyTitle => 'ما فيه رسائل بعد';

  @override
  String get chatEmptyBody => 'ابدأوا بالسلام واتفقوا على التفاصيل.';

  @override
  String get chatReadOnly => 'هالطلب مسكّر. المحادثة الحين للقراءة بس.';

  @override
  String get chatInputHint => 'اكتب رسالة';

  @override
  String get chatSend => 'إرسال';

  @override
  String get chatAddPhoto => 'أضف صورة';

  @override
  String get chatSendPhoto => 'صورة';

  @override
  String get chatSendReceipt => 'صورة الإيصال';

  @override
  String get chatReceiptHint =>
      'غطِّ أرقام البطاقة والبيانات الشخصية قبل إرسال الإيصال.';

  @override
  String get chatReceiptTag => 'إيصال';

  @override
  String get chatPhotoLabel => 'صورة في المحادثة';

  @override
  String get chatToday => 'اليوم';

  @override
  String get chatYesterday => 'أمس';

  @override
  String get chatLoadOlder => 'عرض الرسائل الأقدم';

  @override
  String get chatLoadOlderFailed => 'تعذّر التحميل. حاول مرة ثانية';

  @override
  String get chatMessageDeleted => 'تم حذف هذي الرسالة.';

  @override
  String get chatMessageUnsupported => 'حدّث التطبيق عشان تشوف هذي الرسالة.';

  @override
  String get chatSending => 'جارٍ الإرسال…';

  @override
  String get chatSeen => 'تمت القراءة';

  @override
  String get chatRetry => 'إعادة المحاولة';

  @override
  String get chatDiscard => 'إلغاء الرسالة';

  @override
  String chatMessageSemantics(String name, String time) {
    return 'رسالة من $name، $time';
  }

  @override
  String get chatShareNumber => 'شارك رقمي';

  @override
  String get chatStopSharing => 'أوقف مشاركة رقمي';

  @override
  String get chatShareTitle => 'تبي تشارك رقمك؟';

  @override
  String chatShareBody(String phone, String name) {
    return 'رقمك $phone بيظهر في هذي المحادثة. $name بس يقدر يشوفه. تقدر توقف المشاركة في أي وقت، بس اللي شافه قبل ما نقدر نرجّعه.';
  }

  @override
  String get chatShareConfirm => 'مشاركة';

  @override
  String get chatShared => 'تمت مشاركة رقمك في هذي المحادثة.';

  @override
  String get chatStopped => 'رقمك ما عاد مشارك.';

  @override
  String get chatYouSharedNumber => 'شاركت رقمك';

  @override
  String get chatTheySharedNumber => 'شارك رقمه';

  @override
  String get chatNumberNotShared => 'ما عاد مشارك.';

  @override
  String get chatCall => 'اتصال';

  @override
  String get chatCallFailed => 'تعذّر فتح تطبيق الهاتف.';

  @override
  String get chatCopy => 'نسخ';

  @override
  String get chatNumberCopied => 'تم نسخ الرقم.';

  @override
  String get chatReport => 'الإبلاغ عن المحادثة';

  @override
  String get chatReportTitle => 'الإبلاغ عن المحادثة';

  @override
  String get chatReportBody =>
      'فريقنا بيشوف آخر رسائل هذي المحادثة. الطرف الثاني ما يعرف منو بلّغ.';

  @override
  String get chatBlock => 'حظر';

  @override
  String chatBlockTitle(String name) {
    return 'تحظر $name؟';
  }

  @override
  String get chatBlockBody =>
      'ما راح تقدرون تراسلون بعض، ولا ترسلون لبعض طلبات جديدة. طلباتك المفتوحة مع هذا الشخص بتنغلق. الطلبات اللي ما تم شراؤها للحين بتنلغي، واللي تم شراؤها بتصير معلّقة. ما راح نخبره إنك حظرته.';

  @override
  String get chatBlockConfirm => 'حظر';

  @override
  String get chatBlocked => 'تم الحظر. هذي المحادثة مغلقة.';

  @override
  String chatFailure(String code) {
    String _temp0 = intl.Intl.selectLogic(code, {
      'chatClosed': 'هذي المحادثة مسكّرة.',
      'contactInfo': 'ممنوع أرقام الهاتف والإيميلات والروابط في المحادثة. لمشاركة رقمك استخدم «شارك رقمي».',
      'photoInvalid': 'ما قدرنا نستخدم الصورة. اختر صورة ثانية.',
      'notAgreed': 'تقدر تشارك رقمك والطلب مفتوح بعد الاتفاق.',
      'phoneRequired': 'أضف رقم هاتف لحسابك أول.',
      'codeInText': 'لا تكتب رمز التسليم في المحادثة. ورّه بس إذا الغرض عندك.',
      'receiptNotAllowed': 'صور الإيصال يرسلها المسافر والطلب مفتوح.',
      'photoBusy': 'انتظر لين تنرسل الصورة الثانية.',
      'alreadyReported': 'سبق وبلّغت عن هذي المحادثة.',
      'invalidInput': 'ما يمكن إرسال هذي الرسالة. راجعها.',
      'rateLimited': 'رسائل كثيرة. انتظر شوي.',
      'notFound': 'هذي المحادثة غير متاحة.',
      'suspended': 'حسابك موقوف.',
      'signInRequired': 'سجّل الدخول مرة ثانية.',
      'network': 'ما فيه اتصال. تأكد من الإنترنت وحاول مرة ثانية.',
      'other': 'صار خطأ. حاول مرة ثانية.',
    });
    return '$_temp0';
  }

  @override
  String get blockedTitle => 'الأشخاص اللي حظرتهم';

  @override
  String get blockedEmptyTitle => 'ما فيه أحد محظور';

  @override
  String get blockedEmptyBody => 'الأشخاص اللي تحظرهم من المحادثة يظهرون هنا.';

  @override
  String get blockedHint => 'إلغاء الحظر ما يفتح المحادثات أو الطلبات المغلقة.';

  @override
  String get blockedUnblock => 'إلغاء الحظر';

  @override
  String blockedUnblockTitle(String name) {
    return 'تلغي حظر $name؟';
  }

  @override
  String get blockedUnblockBody =>
      'تقدرون ترسلون لبعض طلبات جديدة مرة ثانية. المحادثات المغلقة تبقى مغلقة.';

  @override
  String get blockedUnblocked => 'تم إلغاء الحظر.';

  @override
  String orderStatusLabel(String status) {
    String _temp0 = intl.Intl.selectLogic(status, {
      'quoteAccepted': 'تم الاتفاق على الأجرة',
      'travelerAccepted': 'المسافر أكّد',
      'shopping': 'يتسوّق الحين',
      'itemPurchased': 'تم شراء الغرض',
      'readyForHandover': 'جاهز للتسليم',
      'delivered': 'تم التسليم',
      'customerConfirmed': 'تم الاستلام',
      'completed': 'مكتمل',
      'disputed': 'معلّق',
      'cancelled': 'ملغي',
      'expired': 'انتهى',
      'other': 'طلب',
    });
    return '$_temp0';
  }

  @override
  String orderNext(String key) {
    String _temp0 = intl.Intl.selectLogic(key, {
      'customerQuoteAccepted': 'بانتظار تأكيد المسافر.',
      'travelerQuoteAccepted': 'أكّد إنك بتجيب هالغرض.',
      'customerTravelerAccepted':
          'المسافر بيجيب غرضك. اتفقوا متى وكيف الدفع قبل الشراء.',
      'travelerTravelerAccepted':
          'اتفقوا متى وكيف الدفع قبل ما تشتري. تقدر تبدأ قبل الرحلة بساعة.',
      'customerShopping': 'المسافر يتسوّق الحين.',
      'travelerShopping': 'اضغط «اشتريته» إذا صار الغرض عندك.',
      'customerItemPurchased': 'تم شراء غرضك. اتفقوا على مكان اللقاء.',
      'travelerItemPurchased': 'اتفقوا على مكان اللقاء. اضغط «وصلت» إذا وصلت.',
      'customerReadyForHandover':
          'المسافر في مكان اللقاء. شيّك على الغرض، وبعدها ورّه الرمز.',
      'travelerReadyForHandover': 'سلّم الغرض، واطلب الرمز، واكتبه.',
      'customerDelivered': 'انسلّم الغرض بالرمز حقك. اضغط «استلمته» للتأكيد.',
      'travelerDelivered': 'تم تسليم الغرض. بانتظار تأكيد صاحب الطلب.',
      'customerCustomerConfirmed': 'الغرض عندك. الطلب بيكتمل بروحه.',
      'travelerCustomerConfirmed': 'الغرض عند صاحب الطلب. الطلب بيكتمل بروحه.',
      'customerDisputed': 'الطلب معلّق. اضغط «شوف المشكلة».',
      'travelerDisputed': 'الطلب معلّق. اضغط «شوف المشكلة».',
      'customerCompleted': 'هالطلب اكتمل. شكرًا!',
      'travelerCompleted': 'هالطلب اكتمل. شكرًا!',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String orderDeadline(String key, String time) {
    String _temp0 = intl.Intl.selectLogic(key, {
      'travelerQuoteAccepted': 'أكّد قبل $time',
      'customerQuoteAccepted': 'المسافر يأكّد قبل $time',
      'beforePurchase': 'الشراء قبل $time، وإلا ينتهي الطلب',
      'afterPurchase': 'التسليم قبل $time، وإلا يصير الطلب معلّق',
      'handedOver': 'تقدر تبلّغ عن مشكلة لين $time',
      'other': 'لين $time',
    });
    return '$_temp0';
  }

  @override
  String orderLate(String key) {
    String _temp0 = intl.Intl.selectLogic(key, {
      'afterPurchase': 'انتهى الوقت. الطلب بيصير معلّق قريب.',
      'handedOver': 'انتهى وقت التبليغ عن مشكلة. الطلب بيكتمل قريب.',
      'other': 'انتهى الوقت. الطلب بينتهي قريب.',
    });
    return '$_temp0';
  }

  @override
  String get orderYourTurn => 'دورك';

  @override
  String get orderNotAvailable => 'هالطلب مو متاح.';

  @override
  String get orderTitle => 'الطلب';

  @override
  String orderStepState(String state) {
    String _temp0 = intl.Intl.selectLogic(state, {
      'done': 'تم',
      'current': 'الحين',
      'upcoming': 'بعدين',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get orderMeetingPickTime => 'اختر الوقت';

  @override
  String get orderBack => 'رجوع للطلب';

  @override
  String get orderProgressTitle => 'وين وصل الطلب';

  @override
  String get orderAcceptAction => 'بجيبه';

  @override
  String get orderShopAction => 'أتسوّق الحين';

  @override
  String get orderBuyAction => 'اشتريته';

  @override
  String get orderBuyTitle => 'اشتريت الغرض؟';

  @override
  String get orderBuyBody =>
      'بعد هالخطوة ما يقدر أحد يلغي الطلب. إذا صار شي استخدم «بلّغ عن مشكلة».';

  @override
  String get orderArriveAction => 'وصلت';

  @override
  String get orderShowCodeAction => 'اعرض الرمز';

  @override
  String get orderTypeCodeAction => 'اكتب الرمز';

  @override
  String get orderReceiptAction => 'أرسل صورة الإيصال';

  @override
  String get orderGotItAction => 'استلمته';

  @override
  String get orderGotItTitle => 'الغرض عندك؟';

  @override
  String get orderGotItBody =>
      'اضغط «استلمته» بس إذا الغرض عندك وشيّكت عليه. ما تقدر تتراجع بعدها.';

  @override
  String get orderMore => 'خيارات أكثر';

  @override
  String get orderCancelAction => 'إلغاء الطلب';

  @override
  String get orderCancelTitle => 'تلغي هالطلب؟';

  @override
  String get orderCancelBody =>
      'الطرف الثاني بيشوف إنك ألغيته، والمكان في الرحلة بيرجع متاح.';

  @override
  String get orderCancelReasonTitle => 'ليش؟';

  @override
  String get orderCancelled => 'انلغى الطلب.';

  @override
  String get orderProblemReport => 'بلّغ عن مشكلة';

  @override
  String get orderProblemSee => 'شوف المشكلة';

  @override
  String get orderProblemTitle => 'مشكلة في الطلب';

  @override
  String get orderProblemWhat => 'شنو المشكلة؟';

  @override
  String get orderProblemBody =>
      'الطلب بيصير معلّق. الطرف الثاني بيشوف السبب، مو ملاحظتك. بالمرّة ما تتعامل مع الدفع وما تقدر تتأكد منه.';

  @override
  String get orderProblemNote => 'ملاحظة لفريقنا (اختياري)';

  @override
  String get orderProblemReasonNeeded => 'اختر السبب.';

  @override
  String get orderProblemSent => 'وصل البلاغ. الطلب معلّق.';

  @override
  String get orderProblemByYou => 'أنت بلّغت عن مشكلة.';

  @override
  String get orderProblemByCustomer => 'صاحب الطلب بلّغ عن مشكلة.';

  @override
  String get orderProblemByTraveler => 'المسافر بلّغ عن مشكلة.';

  @override
  String get orderProblemBySystem => 'الطلب صار معلّق.';

  @override
  String get orderProblemWait => 'إذا ما حلّيتوها بينكم، فريقنا يقرر.';

  @override
  String get orderProblemWithdraw => 'المشكلة انحلت';

  @override
  String get orderProblemWithdrawTitle => 'تسحب البلاغ؟';

  @override
  String get orderProblemWithdrawBody => 'الطلب بيكمل من المكان اللي وقف عنده.';

  @override
  String get orderProblemWithdrawn => 'الطلب مستمر.';

  @override
  String get orderProblemAddSide => 'أضف وجهة نظرك';

  @override
  String get orderProblemAddSideBody =>
      'ترسلها مرة وحدة. بعدها ما ينسحب البلاغ وفريقنا يقرر. ملاحظتك يقراها فريقنا بس.';

  @override
  String get orderProblemSideAdded => 'أضفت وجهة نظرك.';

  @override
  String get orderProblemOtherAdded => 'الطرف الثاني أضاف وجهة نظره.';

  @override
  String get orderSend => 'إرسال';

  @override
  String get orderCodeTitle => 'رمز التسليم';

  @override
  String get orderCodeWarning =>
      'شيّك على الغرض أول. عط الرمز بس بعد ما يصير الغرض عندك.';

  @override
  String get orderCodeExpired => 'هالرمز انتهى.';

  @override
  String get orderCodeNew => 'رمز جديد';

  @override
  String get orderCodeNewHint => 'الرمز الجديد يوقف القديم.';

  @override
  String get orderCodeCannot => 'ما ينفع الرمز؟ إذا الغرض عندك اضغط «استلمته».';

  @override
  String get orderCodeTypeHint =>
      'سلّم الغرض لصاحب الطلب، وبعدها اطلب منه الرمز (6 أرقام).';

  @override
  String get orderCodeField => 'الرمز (6 أرقام)';

  @override
  String get orderCodeCheck => 'تأكد من الرمز';

  @override
  String get orderCodeShort => 'اكتب الـ6 أرقام كلها.';

  @override
  String get orderCodeNoneLeft =>
      'الرمز غلط. اطلب من صاحب الطلب يضغط «رمز جديد».';

  @override
  String get orderCodeNotLive =>
      'هالرمز ما يشتغل الحين. اطلب من صاحب الطلب يضغط «رمز جديد».';

  @override
  String get orderCodeStopped =>
      'ما عاد ينفع الرمز. اطلب من صاحب الطلب يضغط «استلمته». وإذا ما ضغط، بلّغ عن مشكلة.';

  @override
  String get orderDelivered => 'تم التسليم.';

  @override
  String get orderMeetingTitle => 'مكان اللقاء';

  @override
  String get orderMeetingNone => 'ما في مكان لقاء للحين.';

  @override
  String get orderMeetingSuggest => 'اقترح مكان لقاء';

  @override
  String get orderMeetingChange => 'تغيير';

  @override
  String get orderMeetingAgree => 'موافق';

  @override
  String get orderMeetingAgreed => 'اتفقتوا على المكان.';

  @override
  String get orderMeetingWaiting => 'بانتظار موافقة الطرف الثاني.';

  @override
  String get orderMeetingAsk => 'الطرف الثاني اقترح هالمكان.';

  @override
  String get orderMeetingSafety => 'التقوا في مكان عام فيه ناس.';

  @override
  String get orderMeetingPlace => 'مكان عام';

  @override
  String get orderMeetingAddress => 'عنواني';

  @override
  String get orderMeetingAddressField => 'العنوان';

  @override
  String get orderMeetingAddressHint =>
      'يشوفه بس المسافر في هالطلب، وينحذف بعد التسليم.';

  @override
  String get orderMeetingAddressLater => 'تقدر تكتب عنوانك بعد شراء الغرض.';

  @override
  String get orderMeetingSearch => 'ابحث عن مكان';

  @override
  String get orderMeetingNoPlace => 'ما لقينا مكان.';

  @override
  String get orderMeetingChoose => 'اختر مكان.';

  @override
  String get orderMeetingWhen => 'متى (اختياري)';

  @override
  String get orderMeetingClearTime => 'شيل الوقت';

  @override
  String get orderMeetingPast => 'اختر وقت بعد الحين.';

  @override
  String get orderMeetingNote => 'ملاحظة (اختياري)';

  @override
  String get orderMeetingNoteHint => 'مثال: البوابة الرئيسية، جنب الكافيه';

  @override
  String get orderMeetingSent => 'انرسل مكان اللقاء.';

  @override
  String orderClosedStep(String status) {
    return 'هالخطوة خلصت. حالة الطلب: $status';
  }

  @override
  String orderCodeLeft(String time) {
    return 'ينفع لمدة $time';
  }

  @override
  String orderCodeSemantics(String digits) {
    return 'الرمز: $digits';
  }

  @override
  String orderCodeWrong(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'الرمز غلط. باقي $count محاولة.',
      few: 'الرمز غلط. باقي $count محاولات.',
      two: 'الرمز غلط. باقي محاولتين.',
      one: 'الرمز غلط. باقي محاولة وحدة.',
    );
    return '$_temp0';
  }

  @override
  String orderMeetingNoteLine(String note) {
    return 'ملاحظة: $note';
  }

  @override
  String orderAddressLength(int min, int max) {
    return 'اكتب من $min إلى $max حرف.';
  }

  @override
  String orderCompletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count طلب مكتمل',
      few: '$count طلبات مكتملة',
      two: 'طلبين مكتملين',
      one: 'طلب مكتمل واحد',
      zero: 'ما في طلبات مكتملة للحين',
    );
    return '$_temp0';
  }

  @override
  String orderCancelReason(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'changedPlans': 'تغيّرت خططي',
      'itemNotFound': 'ما لقينا الغرض',
      'priceChanged': 'تغيّر السعر',
      'noReply': 'الطرف الثاني ما يرد',
      'other': 'سبب ثاني',
    });
    return '$_temp0';
  }

  @override
  String orderDisputeReason(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'notReceived': 'ما استلمت الغرض',
      'wrongItem': 'الغرض غلط',
      'damaged': 'الغرض خربان',
      'noShow': 'الطرف الثاني ما جا',
      'payment': 'مشكلة في الدفع بيننا',
      'other': 'شي ثاني',
    });
    return '$_temp0';
  }

  @override
  String orderDisputeReasonShown(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'notReceived': 'السبب: ما انستلم الغرض',
      'wrongItem': 'السبب: غرض غلط',
      'damaged': 'السبب: الغرض خربان',
      'noShow': 'السبب: أحد الطرفين ما جا',
      'payment': 'السبب: مشكلة في الدفع بينكم',
      'other': 'السبب: شي ثاني',
    });
    return '$_temp0';
  }

  @override
  String orderFailure(String code) {
    String _temp0 = intl.Intl.selectLogic(code, {
      'changed': 'الطلب تغيّر الحين. شيّك مرة ثانية.',
      'notAllowed': 'هالخطوة مو ممكنة الحين.',
      'late': 'انتهى وقت هالخطوة.',
      'tripClosed': 'الرحلة انلغت.',
      'tripNotStarted': 'تقدر تسويها قبل الرحلة بساعة.',
      'meetingClosed': 'ما تقدر تغيّر مكان اللقاء الحين.',
      'addressNotAllowed': 'صاحب الطلب يكتب العنوان بعد شراء الغرض.',
      'notReady': 'المسافر ما وصل مكان اللقاء للحين.',
      'codeLocked': 'ما في رموز أكثر لهالطلب. إذا الغرض عندك اضغط «استلمته».',
      'codeInText': 'لا تكتب رمز التسليم هنا. ورّه بس إذا الغرض عندك.',
      'otherAnswered': 'الطرف الثاني أضاف وجهة نظره، والحين فريقنا يقرر.',
      'alreadyAnswered': 'سبق وأضفت وجهة نظرك.',
      'disputesLimit': 'سبق وبلّغت عن مشكلتين في هالطلب.',
      'cannotWithdraw': 'ما تقدر تسحب البلاغ الحين. فريقنا يقرر.',
      'contactInfo': 'بدون أرقام جوال أو إيميلات أو روابط.',
      'invalidInput': 'بعض التفاصيل غلط. راجعها.',
      'rateLimited': 'محاولات كثيرة. انتظر شوي وجرّب مرة ثانية.',
      'notFound': 'هالطلب مو متاح.',
      'suspended': 'حسابك موقوف.',
      'signInRequired': 'سجّل دخولك مرة ثانية.',
      'network': 'ما في اتصال. تأكد من الإنترنت وجرّب مرة ثانية.',
      'other': 'صار خطأ. جرّب مرة ثانية.',
    });
    return '$_temp0';
  }

  @override
  String get reviewTitle => 'التقييم';

  @override
  String get reviewsTitle => 'التقييمات';

  @override
  String get reviewsMine => 'ملفي العام وتقييماتي';

  @override
  String get reviewAskTitle => 'كيف كانت التجربة؟';

  @override
  String reviewAskPerson(String name) {
    return 'كيف كانت تجربتك مع $name؟';
  }

  @override
  String reviewUntil(String date) {
    return 'تقدر تقيّم لين $date.';
  }

  @override
  String get reviewLeave => 'اكتب تقييمك';

  @override
  String get reviewSee => 'شوف التقييمات';

  @override
  String get reviewSeeMine => 'شوف تقييمي';

  @override
  String reviewSaved(String date) {
    return 'انحفظ تقييمك. بيظهر إذا كتبتوا الثنين، أو يوم $date.';
  }

  @override
  String get reviewSavedShort => 'انحفظ تقييمك.';

  @override
  String get reviewPublished => 'التقييمين ظهروا الحين.';

  @override
  String reviewHiddenHint(String date) {
    return 'محد يشوف تقييمك لين تكتبون الثنين، أو لين $date. ما تقدر تغيّره بعد الإرسال.';
  }

  @override
  String reviewScoreName(String score) {
    String _temp0 = intl.Intl.selectLogic(score, {
      'communication': 'التواصل',
      'reliability': 'الالتزام',
      'timeliness': 'الوقت',
      'overall': 'التقييم العام',
      'other': 'التقييم',
    });
    return '$_temp0';
  }

  @override
  String reviewStars(int count) {
    return '$count من 5';
  }

  @override
  String reviewStarsFor(String name, int count) {
    return '$name: $count من 5';
  }

  @override
  String get reviewStarsNeeded => 'اختر النجوم للأربعة كلهم.';

  @override
  String get reviewText => 'كم كلمة (اختياري)';

  @override
  String get reviewTextHint =>
      'أي شخص عنده حساب يقدر يقراه. بدون أرقام جوال أو روابط.';

  @override
  String get reviewSend => 'أرسل التقييم';

  @override
  String get reviewYours => 'تقييمك';

  @override
  String get reviewTheirs => 'تقييم الطرف الثاني لك';

  @override
  String get reviewTheirsNone => 'ما فيه تقييم من الطرف الثاني نعرضه.';

  @override
  String get reviewTimeOver => 'انتهى وقت التقييم.';

  @override
  String get reviewNotYet => 'تقدر تقيّم بعد ما يكتمل الطلب.';

  @override
  String get reviewHiddenByTeam => 'فريقنا أخفى هذا التقييم.';

  @override
  String reviewFailure(String code) {
    String _temp0 = intl.Intl.selectLogic(code, {
      'notCompleted': 'تقدر تقيّم بعد ما يكتمل الطلب.',
      'closed': 'انتهى وقت التقييم.',
      'alreadyReviewed': 'قيّمت هذا الطلب من قبل.',
      'otherUnavailable': 'هذا الشخص ما عاد عنده حساب.',
      'contactInfo': 'بدون أرقام جوال أو إيميلات أو روابط أو حسابات تواصل.',
      'suspended': 'حسابك ما يقدر يسوي هذا الحين.',
      'rateLimited': 'محاولات وايد. انتظر شوي وحاول مرة ثانية.',
      'network': 'ما فيه اتصال. تأكد من الإنترنت وحاول مرة ثانية.',
      'other': 'صار خطأ. حاول مرة ثانية.',
    });
    return '$_temp0';
  }

  @override
  String get reviewsAsTraveler => 'كمسافر';

  @override
  String get reviewsAsCustomer => 'كعميل';

  @override
  String get reviewsEmpty => 'ما فيه تقييمات للحين.';

  @override
  String get reviewsMoreFailed => 'ما قدرنا نحمّل تقييمات أكثر.';

  @override
  String get reviewReport => 'بلّغ عن هذا التقييم';

  @override
  String get reviewReportBody =>
      'قل لنا وش المشكلة فيه. الكاتب ما يشوف من بلّغ.';

  @override
  String get reportGone => 'هذا ما عاد متاح.';

  @override
  String customerRatingLine(String rating) {
    return 'كعميل: $rating';
  }

  @override
  String get customerRatingNone => 'عميل جديد';

  @override
  String get trustedTraveler => 'مسافر مجرّب';

  @override
  String get trustedTravelerBody =>
      'هذا المسافر سلّم لـ 5 عملاء مختلفين على الأقل، وتقييماته زينة، وإيميله وجواله موثّقين. هذا مو تحقق من الهوية.';

  @override
  String get savedWhenOnline => 'ما فيه اتصال. بينحفظ أول ما يرجع الإنترنت.';

  @override
  String get notificationsEmpty => 'ما فيه إشعارات للحين';

  @override
  String get notificationsEmptyBody =>
      'أخبار رحلاتك وطلباتك وتقييماتك تظهر هنا.';

  @override
  String get notificationsKept => 'الإشعارات تبقى هنا 30 يوم.';

  @override
  String get notificationsMarkAll => 'خلّها كلها مقروءة';

  @override
  String notificationsUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'الإشعارات، $count غير مقروءة',
      two: 'الإشعارات، اثنين غير مقروءة',
      one: 'الإشعارات، واحد غير مقروء',
      zero: 'الإشعارات',
    );
    return '$_temp0';
  }

  @override
  String get notificationUnread => 'غير مقروء';

  @override
  String get notificationOpen => 'افتح';

  @override
  String notificationBefore(String time) {
    return 'قبل $time';
  }

  @override
  String get notificationSettingsTitle => 'إعدادات الإشعارات';

  @override
  String get notificationSettingsBody =>
      'اختر وش نرسل لجوالك. أخبار طلباتك وتقييماتك تظهر دايم في التطبيق.';

  @override
  String notificationGroup(String group) {
    String _temp0 = intl.Intl.selectLogic(group, {
      'orders': 'الطلبات',
      'messages': 'الرسائل',
      'reviews': 'التقييمات والدعوات',
      'tripAlerts': 'رحلات جديدة لأماكنك المحفوظة',
      'other': 'غيرها',
    });
    return '$_temp0';
  }

  @override
  String notificationGroupHint(String group) {
    String _temp0 = intl.Intl.selectLogic(group, {
      'orders': 'العروض والخطوات وأماكن اللقاء والمهل',
      'messages': 'رسائل المحادثة الجديدة. في التطبيق تشوفها في المحادثة.',
      'reviews': 'التقييمات الجديدة والأصدقاء اللي انضموا',
      'tripAlerts': 'للأماكن اللي في المفضلة. مرة في اليوم لكل مكان بالكثير. إذا قفلتها ما تظهر في التطبيق بعد.',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get notificationsNotConnected =>
      'إشعارات الجوال مو مربوطة للحين (نسخة تجريبية). تشوف الإشعارات الجديدة داخل التطبيق.';

  @override
  String get notificationsPhoneOff =>
      'إشعارات الجوال مقفلة. تقدر تشغّلها من إعدادات جوالك.';

  @override
  String get notificationsAskTitle => 'تبي توصلك الأخبار على جوالك؟';

  @override
  String get notificationsAskBody =>
      'نخبرك عن الردود والرسائل الجديدة والمهل. ما نعرض أسماء ولا أغراض على الشاشة المقفلة. والتطبيق يشتغل حتى بدونها.';

  @override
  String get notificationsTurnOn => 'شغّلها';

  @override
  String get inviteTitle => 'ادعُ صديق';

  @override
  String get inviteBody => 'عط هذا الرمز لصديقك. يكتبه لما يسوي ملفه.';

  @override
  String get inviteNoReward => 'ما فيه مكافأة. تساعد ناس أكثر يلقون رحلات.';

  @override
  String get inviteCodeLabel => 'رمزك';

  @override
  String get inviteCopy => 'انسخ الرمز';

  @override
  String get inviteCopied => 'انتسخ الرمز.';

  @override
  String inviteJoined(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'انضم $count صديق.',
      few: 'انضم $count أصدقاء.',
      two: 'انضم صديقين.',
      one: 'انضم صديق واحد.',
      zero: 'ما انضم أحد للحين.',
    );
    return '$_temp0';
  }

  @override
  String get inviteOff => 'الدعوات مقفلة الحين.';

  @override
  String get inviteCodeField => 'رمز الدعوة (اختياري)';

  @override
  String get inviteCodeHelper => '8 حروف وأرقام من صديقك';

  @override
  String get inviteCodeInvalid => 'هذا ما يشبه رمز. تأكد منه أو خلّه فاضي.';

  @override
  String get inviteCodeUnknown => 'ملفك جاهز. ما لقينا رمز الدعوة.';

  @override
  String notificationTitle(String type) {
    String _temp0 = intl.Intl.selectLogic(type, {
      'newRequest': 'طلب جديد',
      'newOffer': 'عرض أجرة جديد',
      'offerAccepted': 'انقبل طلبك',
      'confirmOrder': 'أكّد لو سمحت',
      'requestRejected': 'ما انقبل الطلب',
      'requestClosed': 'انقفل الطلب',
      'requestExpired': 'انتهى الطلب',
      'orderConfirmed': 'تأكد الطلب',
      'itemPurchased': 'تم شراء الغرض',
      'travelerArriving': 'وصل المسافر',
      'delivered': 'تم التسليم',
      'customerConfirmed': 'صاحب الطلب استلم الغرض',
      'orderExpired': 'انتهى الطلب',
      'orderOnHold': 'الطلب معلّق',
      'problemOpened': 'فيه بلاغ عن مشكلة',
      'problemUpdate': 'جديد بخصوص المشكلة',
      'meetingSuggested': 'مكان اللقاء',
      'meetingAgreed': 'تم الاتفاق على مكان اللقاء',
      'tripStarting': 'الرحلة قربت',
      'offerReminder': 'العرض قرّب ينتهي',
      'orderReminder': 'الوقت قرّب يخلص',
      'leaveReview': 'كيف كانت التجربة؟',
      'newReview': 'تقييم جديد',
      'friendJoined': 'انضم صديق',
      'tripAlert': 'رحلة جديدة',
      'tripRemoved': 'انشالت رحلتك',
      'supportReply': 'دعم بالمرّة',
      'identityResult': 'التحقق من الهوية',
      'other': 'إشعار',
    });
    return '$_temp0';
  }

  @override
  String notificationBody(String type) {
    String _temp0 = intl.Intl.selectLogic(type, {
      'newRequest': 'شخص يبيك تجيب له غرض.',
      'newOffer': 'عندك عرض جديد ينتظر ردك.',
      'offerAccepted': 'المسافر بيجيب غرضك.',
      'confirmOrder': 'انقبل عرضك. أكّد إنك بتجيب الغرض.',
      'requestRejected': 'تقدر تطلب من مسافر ثاني.',
      'requestClosed': 'هذا الطلب انقفل.',
      'requestExpired': 'انتهى وقت الرد.',
      'orderConfirmed': 'المسافر بيجيب غرضك.',
      'itemPurchased': 'المسافر اشترى غرضك.',
      'travelerArriving': 'شيّك على غرضك وبعدين اعرض الرمز.',
      'delivered': 'كل شي تمام؟ أكّد أو بلّغ عن مشكلة.',
      'customerConfirmed': 'صاحب الطلب أكّد الاستلام.',
      'orderExpired': 'انتهت المهلة.',
      'orderOnHold': 'افتح الطلب وشوف وش تقدر تسوي.',
      'problemOpened': 'افتح الطلب وأضف وجهة نظرك.',
      'problemUpdate': 'فيه جديد عن مشكلة في هذا الطلب.',
      'meetingSuggested': 'فيه اقتراح لمكان اللقاء. موافق؟',
      'meetingAgreed': 'اتفقتوا الثنين على مكان اللقاء.',
      'tripStarting': 'الرحلة تبدأ خلال أقل من ساعة.',
      'offerReminder': 'هذا العرض ينتظر ردك.',
      'orderReminder': 'هذا الطلب ينتظر خطوة منك.',
      'leaveReview': 'تقدر تقيّم خلال 7 أيام من اكتمال الطلب.',
      'newReview': 'عندك تقييم جديد.',
      'friendJoined': 'شخص انضم برمز دعوتك.',
      'tripAlert': 'فيه رحلة جديدة لمكان حفظته.',
      'tripRemoved': 'فريقنا شالها لأنها تخالف القوانين.',
      'supportReply': 'ردينا على سؤالك.',
      'identityResult': 'فيه جديد بخصوص التحقق من هويتك.',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get helpTitle => 'المساعدة';

  @override
  String get helpQuestions => 'أسئلة متكررة';

  @override
  String get helpWrite => 'راسلنا';

  @override
  String get helpWriteBody =>
      'ما لقيت جوابك؟ أرسل لنا سؤالك، والرد يوصلك هنا في التطبيق.';

  @override
  String get helpWriteSignIn => 'سجّل دخولك عشان تراسلنا';

  @override
  String get helpMine => 'أسئلتي';

  @override
  String get helpMineEmpty => 'ما عندك أسئلة';

  @override
  String get helpNew => 'سؤال جديد';

  @override
  String get helpTopic => 'عن وش السؤال؟';

  @override
  String helpTopicName(String topic) {
    String _temp0 = intl.Intl.selectLogic(topic, {
      'account': 'حسابي',
      'order': 'طلب',
      'trip': 'رحلة',
      'safety': 'السلامة',
      'suspension': 'إيقاف حسابي',
      'other': 'شي ثاني',
    });
    return '$_temp0';
  }

  @override
  String get helpText => 'سؤالك';

  @override
  String get helpTextHint => 'اكتب من 10 إلى 1000 حرف. لا تكتب كلمات مرور.';

  @override
  String get helpTextInvalid => 'اكتب من 10 إلى 1000 حرف.';

  @override
  String get helpTopicRequired => 'اختر عن وش السؤال.';

  @override
  String helpAboutOrder(String item) {
    return 'بخصوص هذا الطلب: $item';
  }

  @override
  String get helpAboutOrderNoName => 'بخصوص واحد من طلباتك';

  @override
  String get helpSend => 'أرسل';

  @override
  String get helpSent => 'وصلنا سؤالك. الرد بيكون هنا.';

  @override
  String get helpReply => 'اكتب رد';

  @override
  String get helpStatusWaiting => 'ينتظر ردنا';

  @override
  String get helpStatusAnswered => 'تم الرد';

  @override
  String get helpStatusClosed => 'مقفل';

  @override
  String get helpClosedNote => 'هذا السؤال مقفل. تقدر ترسل سؤال جديد.';

  @override
  String get helpFull =>
      'وصل هذا السؤال لأكثر عدد من الرسائل. أرسل سؤال جديد لو سمحت.';

  @override
  String get helpFromUs => 'دعم بالمرّة';

  @override
  String get helpFromYou => 'أنت';

  @override
  String get helpOpenLimit => 'عندك 3 أسئلة مفتوحة. انتظر ردنا أول لو سمحت.';

  @override
  String get helpRateLimit => 'أرسلت رسائل كثيرة اليوم. حاول بكرة لو سمحت.';

  @override
  String get helpGone => 'هذا السؤال غير متوفر.';

  @override
  String get helpWithOrder => 'اطلب مساعدة في هذا الطلب';

  @override
  String get suspendedTitle => 'حسابك موقوف';

  @override
  String suspendedReason(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'prohibited_items': 'السبب: أغراض ممنوعة.',
      'scam': 'السبب: اشتباه في احتيال.',
      'offensive': 'السبب: تصرف مسيء.',
      'fake_account': 'السبب: الحساب ما يبين إنه حقيقي.',
      'other': 'السبب: مخالفة قوانين التطبيق.',
    });
    return '$_temp0';
  }

  @override
  String get suspendedBody =>
      'ما تقدر تنشر رحلات أو ترسل طلبات أو تستخدم المحادثة. تقدر تتصفح، وتضيف وجهة نظرك في مشكلة، وتراسلنا.';

  @override
  String get suspendedWrite => 'راسلنا';

  @override
  String get reportPerson => 'بلّغ عن هذا الشخص';

  @override
  String get reportPersonBody => 'قل لنا وش المشكلة. الشخص ما بيعرف من بلّغ.';

  @override
  String get itemNotAllowed =>
      'هذا ممنوع في بالمرّة. عدّل النص، أو شوف قائمة الأغراض الممنوعة.';

  @override
  String get identityTitle => 'أكّد هويتك (المستوى 2)';

  @override
  String get identityTestNote =>
      'نسخة تجريبية: ما نطلب أي وثيقة وما فيه تحقق فعلي.';

  @override
  String get identityAsk => 'اطلب التحقق';

  @override
  String get identityPending => 'طلب التحقق ينتظر فريقنا.';

  @override
  String identityRejected(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'unclear': 'ما انقبل التحقق: المعلومات غير واضحة.',
      'no_match': 'ما انقبل التحقق: البيانات ما تطابقت.',
      'other': 'ما انقبل التحقق.',
    });
    return '$_temp0';
  }

  @override
  String get identityRevoked => 'انشال المستوى 2. تقدر تطلب مرة ثانية.';

  @override
  String get identitySent => 'تم الإرسال. بنخبرك بالنتيجة.';

  @override
  String get faqWhatQ => 'وش هو تطبيق بالمرّة؟';

  @override
  String get faqWhatA =>
      'ناس رايحين مشوار أصلاً يقدرون يجيبون لك غرض معهم، وتتفقون على أجرة بسيطة.';

  @override
  String get faqAskQ => 'كيف أطلب غرض؟';

  @override
  String get faqAskA =>
      'دوّر على رحلة وافتحها واضغط زر الطلب. اكتب الغرض وميزانيتك والأجرة اللي تعرضها. المسافر يقدر يقبل أو يرفض أو يقترح أجرة ثانية.';

  @override
  String get faqTripQ => 'كيف أجيب أغراض للناس؟';

  @override
  String get faqTripA =>
      'انشر رحلتك: وين ومتى وكم طلب تقدر تاخذ. لازم يكون في حسابك رقم جوال. بعدها توصلك الطلبات.';

  @override
  String get faqPayQ => 'كيف ندفع؟';

  @override
  String get faqPayA =>
      'مو عن طريق التطبيق. تتفقون بينكم على السعر وطريقة الدفع. المبالغ في التطبيق للعلم فقط.';

  @override
  String get faqCodeQ => 'وش رمز التسليم؟';

  @override
  String get faqCodeA =>
      'وقت اللقاء، صاحب الطلب يشيّك على الغرض ويعرض رمز من 6 أرقام، والمسافر يكتبه في التطبيق. لا ترسل الرمز قبل ما تستلم الغرض.';

  @override
  String get faqCancelQ => 'أقدر ألغي الطلب؟';

  @override
  String get faqCancelA =>
      'نعم، قبل ما يشتري المسافر الغرض. بعدها بلّغ عن مشكلة من صفحة الطلب.';

  @override
  String get faqProblemQ => 'فيه مشكلة في طلبي';

  @override
  String get faqProblemA =>
      'افتح الطلب وبلّغ عن مشكلة. بعد التسليم عندك 24 ساعة. الطلب يتعلّق لين يراجع فريقنا كلام الطرفين.';

  @override
  String get faqItemsQ => 'وش الأغراض الممنوعة؟';

  @override
  String get faqItemsA =>
      'مثل المخدرات والأسلحة والكحول والتبغ والفيب والأدوية بوصفة والبضاعة المقلدة. القائمة الكاملة في صفحة الأغراض الممنوعة.';

  @override
  String get faqPhoneQ => 'هل يشوف الناس رقمي؟';

  @override
  String get faqPhoneA =>
      'لا. ما يشوفه الطرف الثاني إلا إذا ضغطت على مشاركة رقمك في محادثة الطلب. وتقدر توقف المشاركة.';

  @override
  String get faqReportQ => 'كيف أحظر أو أبلّغ عن شخص؟';

  @override
  String get faqReportA =>
      'افتح المحادثة عشان تحظر أو تبلّغ. وتقدر كذلك تبلّغ عن رحلة أو تقييم أو ملف شخصي. الشخص ما يعرف من بلّغ.';

  @override
  String get faqLevelsQ => 'وش معنى المستويات والشارة؟';

  @override
  String get faqLevelsA =>
      'المستوى 1: الإيميل ورقم الجوال مؤكدين. \"مسافر مجرّب\": سلّم لـ 5 أشخاص مختلفين على الأقل وتقييماته زينة.';

  @override
  String get faqDeleteQ => 'كيف أحذف حسابي؟';

  @override
  String get faqDeleteA =>
      'حسابي، بعدها الحساب والأمان، بعدها حذف الحساب. ينحذف ملفك ورحلاتك ورسائلك.';

  @override
  String get helpSeeItems => 'شوف الأغراض الممنوعة';

  @override
  String get detailsTimesOnlyRounded => 'الأوقات مقرّبة لأقرب ساعة.';

  @override
  String get profileContactNotAllowed =>
      'بدون أرقام جوال أو إيميلات أو روابط أو حسابات تواصل في الاسم أو النبذة.';

  @override
  String get helpConfirmFirst =>
      'أكّد إيميلك أو رقم جوالك أول، عشان نقدر نرد عليك.';
}
