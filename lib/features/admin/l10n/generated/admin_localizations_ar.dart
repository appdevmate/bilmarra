// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'admin_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AdminLocalizationsAr extends AdminLocalizations {
  AdminLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'لوحة بالمرّة';

  @override
  String get signInTitle => 'الدخول إلى اللوحة';

  @override
  String get signInBody => 'لفريق بالمرّة فقط.';

  @override
  String get email => 'الإيميل';

  @override
  String get password => 'كلمة المرور';

  @override
  String get signIn => 'دخول';

  @override
  String get signOut => 'خروج';

  @override
  String get fieldRequired => 'مطلوب';

  @override
  String get signInWrong => 'الإيميل أو كلمة المرور غلط.';

  @override
  String get signInTooMany => 'محاولات كثيرة. انتظر وحاول مرة ثانية.';

  @override
  String get noAccess => 'هذا الحساب ما يقدر يستخدم اللوحة.';

  @override
  String get sessionEnded => 'سجّل دخولك مرة ثانية لو سمحت.';

  @override
  String get testBanner =>
      'سيرفرات تجريبية: ما فيه ناس حقيقيين ولا بيانات حقيقية.';

  @override
  String get menu => 'القائمة';

  @override
  String get language => 'English';

  @override
  String get themeDark => 'الوضع الداكن';

  @override
  String get themeLight => 'الوضع الفاتح';

  @override
  String get navOverview => 'نظرة عامة';

  @override
  String get navReports => 'البلاغات';

  @override
  String get navProblems => 'المشاكل';

  @override
  String get navSignals => 'للمراجعة';

  @override
  String signalText(String kind, int count, int total) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'reported': 'عدد اللي بلّغوا عن هذا الشخص خلال 30 يوم: $count',
      'blocked': 'عدد اللي حظروا هذا الشخص خلال 30 يوم: $count',
      'problems': 'عدد اللي فتحوا مشكلة ضد هذا الشخص خلال 30 يوم: $count',
      'cancelled': 'ألغى $count من $total من طلباته المنتهية خلال 30 يوم',
      'same_person':
          '$count من $total من الطلبات المكتملة خلال 30 يوم كانت مع نفس الشخص',
      'refused_texts':
          'نصوص مرفوضة فيها معلومات تواصل أو كلمات ممنوعة خلال 7 أيام: $count',
      'wrong_codes': 'رموز تسليم غلط خلال 7 أيام: $count',
      'other': 'شي يحتاج مراجعة: $count',
    });
    return '$_temp0';
  }

  @override
  String get signalsHelp =>
      'هذي معلومات مو إثبات. البلاغات والحظر والمشاكل نحسبها بس من ناس رقمهم مؤكد. ما يصير شي لأي شخص هنا إلا بقرارك. القائمة تتحدث مرة كل يوم.';

  @override
  String signalsSince(String date) {
    return 'محسوبة من آخر مراجعة: $date';
  }

  @override
  String signalLookedOn(String date) {
    return 'تمت المراجعة: $date';
  }

  @override
  String get signalLooked => 'تمت المراجعة';

  @override
  String get signalLookedHelp =>
      'الشخص يطلع من صفحة \"للمراجعة\". ويرجع لها فقط إذا صارت أشياء جديدة كافية.';

  @override
  String get reportLate => 'مفتوح من أكثر من 90 يوم';

  @override
  String get navUsers => 'المستخدمين';

  @override
  String get navTrips => 'الرحلات';

  @override
  String get navRequests => 'الطلبات';

  @override
  String get navSupport => 'الدعم';

  @override
  String get navIdentity => 'التحقق من الهوية';

  @override
  String get navSettings => 'الإعدادات';

  @override
  String get navLog => 'سجل النشاط';

  @override
  String get refresh => 'تحديث';

  @override
  String get loadMore => 'عرض المزيد';

  @override
  String get empty => 'ما فيه شي هنا';

  @override
  String get allStatuses => 'الكل';

  @override
  String get dates => 'التواريخ';

  @override
  String get clearDates => 'امسح التواريخ';

  @override
  String dateRange(String from, String to) {
    return '$from إلى $to';
  }

  @override
  String onlyPerson(String name) {
    return 'فقط بخصوص: $name';
  }

  @override
  String get removeFilter => 'شيل الفلتر';

  @override
  String days(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم',
      few: '$count أيام',
    );
    return '$_temp0';
  }

  @override
  String get waitingTitle => 'ينتظرك';

  @override
  String get waitingNone => 'ما فيه شي ينتظر';

  @override
  String waitingOldest(String time) {
    return 'الأقدم: $time';
  }

  @override
  String get numbersTitle => 'الأرقام';

  @override
  String get numberUsers => 'المستخدمين المسجلين';

  @override
  String get numberTravelers => 'المسافرين النشطين';

  @override
  String get numberTravelersHelp => 'نشروا رحلة خلال آخر 30 يوم';

  @override
  String get numberOpenTrips => 'رحلات مفتوحة الحين';

  @override
  String get numberNewTrips => 'رحلات جديدة';

  @override
  String get numberOrders => 'طلبات مكتملة';

  @override
  String get numberInvited => 'انضموا بدعوة';

  @override
  String get numberNow => 'الحين';

  @override
  String numberInRange(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'خلال آخر $count يوم',
      few: 'خلال آخر $count أيام',
    );
    return '$_temp0';
  }

  @override
  String get newUsersDaily => 'مستخدمين جدد كل يوم';

  @override
  String get newUsersWeekly => 'مستخدمين جدد كل أسبوع';

  @override
  String newUsersTotal(int count) {
    return 'المجموع $count';
  }

  @override
  String chartPoint(String date, int count) {
    return '$date: $count';
  }

  @override
  String get showTable => 'اعرض كجدول';

  @override
  String get showChart => 'اعرض كرسم';

  @override
  String get sampleLeftOut =>
      'البيانات التجريبية غير محسوبة. الأيام بتوقيت قطر.';

  @override
  String get unnamed => 'بدون اسم';

  @override
  String get deletedPerson => 'حساب محذوف';

  @override
  String targetName(String type) {
    String _temp0 = intl.Intl.selectLogic(type, {
      'trip': 'رحلة',
      'conversation': 'محادثة',
      'review': 'تقييم',
      'user': 'شخص',
      'request': 'طلب',
      'other': 'شي ثاني',
    });
    return '$_temp0';
  }

  @override
  String statusName(String status) {
    String _temp0 = intl.Intl.selectLogic(status, {
      'looked': 'تمت المراجعة',
      'open': 'ينتظر',
      'resolved': 'تم الحل',
      'dismissed': 'مرفوض',
      'waiting': 'ينتظر ردنا',
      'answered': 'تم الرد',
      'closed': 'مقفل',
      'pending': 'ينتظر',
      'approved': 'مقبول',
      'rejected': 'غير مقبول',
      'revoked': 'مسحوب',
      'published': 'منشور',
      'active': 'نشط',
      'completed': 'مكتمل',
      'cancelled': 'ملغي',
      'expired': 'منتهي',
      'submitted': 'مرسل',
      'reviewing': 'تمت المشاهدة',
      'negotiating': 'نقاش الأجرة',
      'quote_accepted': 'تم الاتفاق على الأجرة',
      'traveler_accepted': 'مؤكد',
      'shopping': 'قيد الشراء',
      'item_purchased': 'تم الشراء',
      'ready_for_handover': 'جاهز للتسليم',
      'delivered': 'تم التسليم',
      'customer_confirmed': 'أكّد العميل',
      'disputed': 'معلّق',
      'hidden': 'مخفي',
      'suspended': 'موقوف',
      'accepted': 'مقبول',
      'replaced': 'مستبدل',
      'declined': 'مرفوض',
      'countered': 'رد بأجرة ثانية',
      'admin_completed': 'القرار: مكتمل',
      'admin_cancelled': 'القرار: ملغي',
      'withdrawn': 'سحبه الشخص',
      'other': 'غير معروف',
    });
    return '$_temp0';
  }

  @override
  String reasonName(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'prohibited_item': 'غرض ممنوع',
      'prohibited_items': 'أغراض ممنوعة',
      'scam': 'احتيال',
      'contact_info': 'معلومات تواصل',
      'offensive': 'مسيء',
      'fake_account': 'حساب وهمي',
      'false_review': 'تقييم كاذب',
      'mistake': 'كان بالغلط',
      'unclear': 'غير واضح',
      'no_match': 'البيانات ما تطابق',
      'not_received': 'ما وصل',
      'wrong_item': 'غرض غلط',
      'damaged': 'تالف',
      'no_show': 'ما حضر',
      'payment': 'الدفع',
      'no_answer': 'ما فيه رد',
      'account_deleted': 'الحساب محذوف',
      'blocked': 'محظور',
      'closed': 'قفله النظام',
      'by_customer': 'ألغاه العميل',
      'by_traveler': 'ألغاه المسافر',
      'order_expired': 'انتهت المهلة',
      'admin_decision': 'قرار الفريق',
      'late': 'انتهت المهلة',
      'on_hold': 'علّقه النظام',
      'trip_full': 'الرحلة ممتلئة',
      'trip_cancelled': 'الرحلة انلغت',
      'trip_closed': 'الرحلة انتهت',
      'offer_expired': 'انتهت مهلة العرض',
      'declined': 'رفضه الطرف الثاني',
      'other': 'شي ثاني',
    });
    return '$_temp0';
  }

  @override
  String actionName(String action) {
    String _temp0 = intl.Intl.selectLogic(action, {
      'looked_at_signal': 'مراجعة شخص',
      'suspend': 'إيقاف',
      'lift_suspension': 'رفع الإيقاف',
      'suspended': 'إيقاف',
      'lifted': 'رفع الإيقاف',
      'clear_photo': 'حذف صورة',
      'clear_bio': 'حذف نبذة',
      'cancel_trip': 'حذف رحلة',
      'cancel_request': 'إلغاء طلب',
      'decide_report': 'قرار بلاغ',
      'resolve_dispute': 'قرار مشكلة',
      'hide_review': 'إخفاء تقييم',
      'show_review': 'إظهار تقييم',
      'identity_approve': 'قبول هوية',
      'identity_reject': 'رفض هوية',
      'identity_revoke': 'سحب المستوى 2',
      'answer_support': 'رد دعم',
      'close_support': 'قفل سؤال',
      'update_words': 'تغيير الكلمات الممنوعة',
      'update_settings': 'تغيير الإعدادات',
      'view_photo': 'مشاهدة صورة',
      'view_contact': 'مشاهدة معلومات تواصل',
      'view_report': 'مشاهدة بلاغ',
      'view_problem': 'مشاهدة مشكلة',
      'view_request': 'مشاهدة طلب',
      'view_support': 'مشاهدة سؤال',
      'view_identity': 'مشاهدة تحقق هوية',
      'search_by_phone': 'بحث برقم الجوال',
      'search_by_email': 'بحث بالإيميل',
      'make_admin': 'إعطاء صلاحية',
      'remove_admin': 'سحب صلاحية',
      'remove_rejoin_block': 'شيل منع رقم أو إيميل',
      'other': 'شي ثاني',
    });
    return '$_temp0';
  }

  @override
  String topicName(String topic) {
    String _temp0 = intl.Intl.selectLogic(topic, {
      'account': 'الحساب',
      'order': 'الطلب',
      'trip': 'الرحلة',
      'safety': 'السلامة',
      'suspension': 'حساب موقوف',
      'other': 'شي ثاني',
    });
    return '$_temp0';
  }

  @override
  String logTarget(String target) {
    return 'على: $target';
  }

  @override
  String get loadMoreFailed => 'ما قدرنا نعرض المزيد. حاول مرة ثانية.';

  @override
  String get fieldLevel => 'مستوى الحساب';

  @override
  String accountFrom(String date) {
    return 'الحساب من $date';
  }

  @override
  String get pageMissing => 'هذه الصفحة غير موجودة.';

  @override
  String get startFailed =>
      'ما قدرت اللوحة تشتغل. تأكد إن المحاكيات شغالة على هذا الكمبيوتر، وبعدها أعد التحميل.';

  @override
  String get notInRelease => 'هذه اللوحة تشتغل على سيرفرات تجريبية فقط حالياً.';

  @override
  String roleName(String role) {
    String _temp0 = intl.Intl.selectLogic(role, {
      'customer': 'العميل',
      'traveler': 'المسافر',
      'system': 'النظام',
      'admin': 'المشرف',
      'other': 'غير معروف',
    });
    return '$_temp0';
  }

  @override
  String get customer => 'العميل';

  @override
  String get traveler => 'المسافر';

  @override
  String get reporter => 'المبلّغ';

  @override
  String get reported => 'الشخص المبلّغ عنه';

  @override
  String get bySystem => 'لقته قائمة الكلمات';

  @override
  String wordsFound(String words) {
    return 'الكلمات: $words';
  }

  @override
  String get reportTitle => 'بلاغ';

  @override
  String get problemTitle => 'مشكلة';

  @override
  String get requestTitle => 'طلب';

  @override
  String get tripTitle => 'رحلة';

  @override
  String get userTitle => 'مستخدم';

  @override
  String get supportTitle => 'سؤال';

  @override
  String get identityTitle => 'تحقق من الهوية';

  @override
  String get theirNote => 'ملاحظته';

  @override
  String differentReporters(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count شخص مختلف بلّغوا عنه',
      few: '$count أشخاص مختلفين بلّغوا عنه',
      two: 'شخصين مختلفين بلّغوا عنه',
      one: 'شخص واحد بلّغ عنه',
      zero: 'ما بلّغ عنه أحد',
    );
    return '$_temp0';
  }

  @override
  String reporterAccounts(String dates) {
    return 'حساباتهم من تاريخ: $dates';
  }

  @override
  String get evidenceTitle => 'نسخة من وقت البلاغ';

  @override
  String get evidenceNone => 'ما فيه نص منسوخ';

  @override
  String get evidenceAtDeletion => 'المحادثة وقت حذف الحساب';

  @override
  String get evidenceChat => 'آخر رسائل المحادثة';

  @override
  String get photoMessage => 'صورة';

  @override
  String get phoneMessage => 'شارك رقم جوال (غير منسوخ)';

  @override
  String get showPhoto => 'اعرض الصورة';

  @override
  String get showPhotoNote => 'كل مشاهدة تنكتب في السجل';

  @override
  String get photoGone => 'الصورة ما عادت موجودة';

  @override
  String get openTarget => 'افتح المحتوى المبلّغ عنه';

  @override
  String reviewState(String state) {
    return 'التقييم الحين: $state';
  }

  @override
  String get hideReview => 'أخفِ التقييم';

  @override
  String get showReview => 'أظهر التقييم';

  @override
  String get decideTitle => 'القرار';

  @override
  String get decideResolved => 'تم الحل';

  @override
  String get decideDismissed => 'ارفض البلاغ';

  @override
  String get decideHelp =>
      'هذا يقفل البلاغ فقط. إذا لزم، أوقف الشخص أو احذف المحتوى أول.';

  @override
  String get problemCompleted => 'أنهِ الطلب كمكتمل';

  @override
  String get problemCancelled => 'ألغِ الطلب';

  @override
  String get problemClose => 'اقفل المشكلة';

  @override
  String get problemHelp =>
      'الطرفين يوصلهم إن فيه جديد. ملاحظتك تبقى في السجل فقط. ما تقدر تغيّر القرار بعدين.';

  @override
  String get problemEnded => 'هذا الطلب منتهي. أنت تقفل المشكلة فقط.';

  @override
  String get customerSide => 'كلام العميل';

  @override
  String get travelerSide => 'كلام المسافر';

  @override
  String get noSide => 'ما كتب شي للحين';

  @override
  String get agreedFee => 'الأجرة المتفق عليها (للعلم فقط)';

  @override
  String get beforeProblem => 'قبل المشكلة';

  @override
  String get itemTitle => 'الغرض';

  @override
  String get itemQuantity => 'الكمية';

  @override
  String get itemBrand => 'الماركة';

  @override
  String get itemPrice => 'السعر المتوقع';

  @override
  String get itemBudget => 'أعلى ميزانية';

  @override
  String get itemLink => 'رابط (ما ينفتح من هنا)';

  @override
  String get itemInstructions => 'تعليمات';

  @override
  String get itemDescription => 'الوصف';

  @override
  String get historyTitle => 'التسلسل';

  @override
  String get offersTitle => 'عروض الأجرة';

  @override
  String historyLine(String status, String role) {
    return '$status ($role)';
  }

  @override
  String get meetingTitle => 'مكان اللقاء';

  @override
  String get statusLabel => 'الحالة';

  @override
  String get createdLabel => 'تاريخ الإنشاء';

  @override
  String get closedLabel => 'تاريخ الإقفال';

  @override
  String get deadlineLabel => 'المهلة';

  @override
  String get openProblem => 'افتح المشكلة';

  @override
  String get openTrip => 'افتح الرحلة';

  @override
  String get openRequest => 'افتح الطلب';

  @override
  String get cancelRequest => 'ألغِ هذا الطلب';

  @override
  String get cancelRequestHelp =>
      'ممكن قبل شراء الغرض. الطرفين يشوفون \"مقفل\" فقط.';

  @override
  String get tripDeparture => 'المغادرة';

  @override
  String get tripReturn => 'الرجوع';

  @override
  String get tripArea => 'تبدأ من';

  @override
  String get tripPlaces => 'الأماكن المحجوزة';

  @override
  String tripPlacesValue(int taken, int max) {
    return '$taken من $max';
  }

  @override
  String get tripMinFee => 'أقل أجرة';

  @override
  String get tripNotes => 'ملاحظات';

  @override
  String get tripRequests => 'طلبات هذه الرحلة';

  @override
  String get removeTrip => 'احذف هذه الرحلة';

  @override
  String get removeTripHelp =>
      'يوصل المسافر إن رحلته انحذفت. العملاء يشوفون \"مقفل\" فقط. غير ممكن إذا تم شراء غرض.';

  @override
  String get cancelledByUs => 'حذفها الفريق أو النظام';

  @override
  String get sample => 'بيانات تجريبية';

  @override
  String get searchLabel => 'إيميل أو جوال أو رقم تعريف أو بداية الاسم';

  @override
  String get search => 'بحث';

  @override
  String get clearSearch => 'امسح';

  @override
  String get onlySuspended => 'الموقوفين فقط';

  @override
  String level(int level) {
    return 'المستوى $level';
  }

  @override
  String get trusted => 'مسافر مجرّب';

  @override
  String get ratingTraveler => 'التقييم كمسافر';

  @override
  String get ratingCustomer => 'التقييم كعميل';

  @override
  String ratingValue(String avg, int count) {
    return '$avg ($count)';
  }

  @override
  String get ratingNone => 'ما فيه';

  @override
  String get bio => 'نبذة';

  @override
  String get joined => 'انضم في';

  @override
  String get city => 'المدينة';

  @override
  String get factsTitle => 'معلومات';

  @override
  String get factsHelp => 'أرقام فقط. ما يصير شي تلقائياً.';

  @override
  String get factTrips => 'الرحلات';

  @override
  String get factAsCustomer => 'طلبات أرسلها';

  @override
  String get factAsTraveler => 'طلبات استلمها';

  @override
  String get factCompleted => 'طلبات مكتملة';

  @override
  String get factCancelled => 'طلبات ملغية';

  @override
  String get factProblemsBy => 'مشاكل فتحها';

  @override
  String get factProblemsAgainst => 'مشاكل فتحها غيره';

  @override
  String get factReports => 'بلاغات عنه';

  @override
  String get factReporters => 'مبلّغين مختلفين';

  @override
  String get factBlocked => 'حظره غيره';

  @override
  String get factSamePerson => 'أكثر طلبات مكتملة مع نفس الشخص';

  @override
  String get contactTitle => 'معلومات التواصل';

  @override
  String get contactShow => 'اعرض الإيميل والجوال';

  @override
  String get contactHelp => 'مخفية لين تحتاجها. كل مشاهدة تنكتب في السجل.';

  @override
  String get phone => 'رقم الجوال';

  @override
  String get notSet => 'غير مضاف';

  @override
  String get accountActive => 'نشط';

  @override
  String suspendedSince(String reason) {
    return 'موقوف: $reason';
  }

  @override
  String get cleanupDone => 'الرحلات والطلبات المفتوحة انقفلت';

  @override
  String get cleanupRunning =>
      'جاري قفل الرحلات والطلبات المفتوحة. حدّث بعد لحظات.';

  @override
  String get suspend => 'أوقف الحساب';

  @override
  String get suspendHelp =>
      'تنقفل الرحلات والطلبات المفتوحة، والطلبات المشتراة تتعلّق. الشخص يشوف السبب، مو ملاحظتك.';

  @override
  String get lift => 'ارفع الإيقاف';

  @override
  String get liftHelp =>
      'يقدر الشخص يستخدم التطبيق. الرحلات والطلبات المقفلة ما ترجع.';

  @override
  String get clearPhoto => 'احذف الصورة';

  @override
  String get clearBio => 'احذف النبذة';

  @override
  String get clearHelp => 'ينحذف من الملف. ما تقدر ترجعه.';

  @override
  String get revokeLevel => 'اسحب المستوى 2';

  @override
  String get sanctionsTitle => 'الإيقافات السابقة';

  @override
  String get sanctionsNone => 'ما فيه';

  @override
  String get seeReports => 'البلاغات عنه';

  @override
  String get seeTrips => 'رحلاته';

  @override
  String get seeAsCustomer => 'كعميل';

  @override
  String get seeAsTraveler => 'كمسافر';

  @override
  String get seeLog => 'السجل';

  @override
  String get answer => 'ردك';

  @override
  String get answerHelp => 'الشخص يشوف \"دعم بالمرّة\"، مو اسمك.';

  @override
  String get send => 'أرسل';

  @override
  String get closeQuestion => 'اقفل السؤال';

  @override
  String get closeQuestionHelp => 'الشخص يقدر يقراه بس ما يقدر يكتب.';

  @override
  String get team => 'دعم بالمرّة';

  @override
  String get identityTest =>
      'نسخة تجريبية: ما صار تحقق فعلي. ما اخترنا مزوّد للحين.';

  @override
  String get approve => 'اقبل';

  @override
  String get approveHelp => 'الشخص يحصل على المستوى 2.';

  @override
  String get reject => 'لا تقبل';

  @override
  String get rejectHelp => 'الشخص يشوف السبب ويقدر يطلب مرة ثانية.';

  @override
  String get revokeHelp => 'يرجع الشخص لمستوى حسابه.';

  @override
  String get reason => 'السبب';

  @override
  String get note => 'ملاحظة';

  @override
  String get noteRequired => 'ملاحظة (مطلوبة، من 5 إلى 500 حرف)';

  @override
  String get noteOptional => 'ملاحظة (اختيارية)';

  @override
  String get noteWarning =>
      'للفريق فقط وتبقى في السجل. لا تكتب أسماء أو أرقام أو إيميلات أو رسائل.';

  @override
  String get noteInvalid => 'اكتب من 5 إلى 500 حرف.';

  @override
  String get chooseReason => 'اختر السبب.';

  @override
  String get cancel => 'رجوع';

  @override
  String get done => 'تم. وانكتب في السجل.';

  @override
  String get saved => 'تم الحفظ';

  @override
  String get save => 'احفظ';

  @override
  String get inviteSwitch => 'رموز الدعوة';

  @override
  String get inviteSwitchHelp =>
      'إذا كان مقفل، ما أحد يقدر يشوف الرمز أو يستخدمه.';

  @override
  String get wordsTitle => 'الكلمات الممنوعة';

  @override
  String get wordsHelp =>
      'كلمة أو عبارة قصيرة في كل سطر. عربي وإنجليزي. هذا فلتر أولي مو استشارة قانونية: ممكن تفوته كلمات أو يصيد غرض عادي.';

  @override
  String get wordsRefuse => 'رفض: الطلب أو الرحلة أو الاسم أو النبذة تتوقف';

  @override
  String get wordsCheck => 'مراجعة: يمر ويوصلك بلاغ';

  @override
  String wordsBadLine(int line) {
    return 'السطر $line: اكتب من 2 إلى 40 حرف، وفيه حرف أبجدي واحد على الأقل.';
  }

  @override
  String get wordsTooMany => 'بحد أقصى 500 سطر.';

  @override
  String tripStatusName(String status) {
    String _temp0 = intl.Intl.selectLogic(status, {
      'published': 'منشورة',
      'active': 'نشطة',
      'completed': 'مكتملة',
      'cancelled': 'ملغية',
      'expired': 'منتهية',
      'other': 'غير معروفة',
    });
    return '$_temp0';
  }

  @override
  String logWord(String word) {
    String _temp0 = intl.Intl.selectLogic(word, {
      'on': 'مفتوح',
      'off': 'مقفل',
      'set': 'موجودة',
      'empty': 'فاضية',
      'refuse': 'قائمة الرفض',
      'check': 'قائمة المراجعة',
      'level': 'مستوى',
      'admin': 'مشرف',
      'none': 'بدون',
      'other': 'غير معروف',
    });
    return '$_temp0';
  }

  @override
  String policyName(String policy) {
    String _temp0 = intl.Intl.selectLogic(policy, {
      'terms': 'شروط الاستخدام',
      'privacy': 'سياسة الخصوصية',
      'guidelines': 'إرشادات المجتمع',
      'other': 'سياسة',
    });
    return '$_temp0';
  }

  @override
  String get goBack => 'رجوع';

  @override
  String get ownRow => 'يخص حسابك. ما تقدر تفتحه.';

  @override
  String get rejoinTitle => 'أشخاص موقوفين يرجعون';

  @override
  String get rejoinHelp =>
      'إذا شخص موقوف حذف حسابه، ما ينفع نفس رقم الجوال أو الإيميل يفتح حساب جديد لمدة 12 شهر. رقم الجوال ممكن يصير لشخص ثاني. إذا راسلك هذا الشخص، شيل المنع من هنا.';

  @override
  String get rejoinContact => 'رقم الجوال أو الإيميل';

  @override
  String get rejoinInvalid => 'اكتب رقم جوال، مثلاً 5512 3456، أو إيميل.';

  @override
  String get rejoinRemove => 'شيل المنع';

  @override
  String get rejoinRemoveHelp =>
      'بعدها أي شخص عنده هذا الرقم أو الإيميل يقدر يفتح حساب. الرقم أو الإيميل ما ينحفظ في السجل.';

  @override
  String get rejoinRemoveAllHelp =>
      'بعدها يقدر الشخص يرجع برقمه أو إيميله أو حساب Google أو Apple اللي كان عنده. الرقم أو الإيميل ما ينحفظ في السجل.';

  @override
  String get rejoinAll =>
      'الإيقاف كان بالغلط: شيل المنع عن باقي طرق دخول هذا الشخص بعد';

  @override
  String get rejoinAllHelp => 'خله مقفول إذا الرقم أو الإيميل صار لشخص ثاني.';

  @override
  String get rejoinNone => 'ما فيه منع على هذا الرقم أو الإيميل.';

  @override
  String get rejoinAccountExists =>
      'الحساب الموقوف ما زال موجود. ارفع الإيقاف من صفحة الشخص.';

  @override
  String get supportNoProfile =>
      'هذا الشخص ما عنده ملف. الحساب انحذف، أو ما كمّله. عشان تشيل المنع عن رقم أو إيميل، افتح الإعدادات.';

  @override
  String get offTitle => 'مقفلة لين يراجعها محامي';

  @override
  String get offInternational => 'الرحلات الدولية';

  @override
  String get offRestricted => 'الفئات المقيّدة';

  @override
  String get offValue => 'مقفل';

  @override
  String get policiesTitle => 'إصدارات السياسات';

  @override
  String logBefore(String before, String after) {
    return '$before ← $after';
  }

  @override
  String get errorOwn => 'هذا يخص حسابك. ما تقدر تقرر فيه أو تشوفه.';

  @override
  String get errorDecided => 'تم القرار فيه من قبل. حدّث الصفحة.';

  @override
  String get errorChanged => 'تغيّر هذا قبل شوي. حدّث الصفحة.';

  @override
  String get errorPurchased =>
      'فيه غرض تم شراؤه في هذه الرحلة. قرر في كل مشكلة، أو أوقف الشخص.';

  @override
  String get errorNotAllowed => 'هذا غير ممكن في هذه المرحلة.';

  @override
  String get errorAdminTarget => 'ما تقدر توقف حساب مشرف.';

  @override
  String get errorRate => 'عمليات كثيرة اليوم. حاول بعدين.';

  @override
  String get errorGone => 'هذا ما عاد موجود.';

  @override
  String get errorNetwork => 'ما فيه اتصال بالسيرفرات.';

  @override
  String get errorUnknown => 'صار خطأ. حاول مرة ثانية.';

  @override
  String get tryAgain => 'حاول مرة ثانية';

  @override
  String get mapNote => 'عنوان اللقاء خاص. استخدمه لهذه المشكلة فقط.';
}
