// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'الدحيح';

  @override
  String get foundationTitle => 'أساس المشروع';

  @override
  String get foundationDescription =>
      'واجهة التطبيق متصلة بواجهة التطوير المحلية.';

  @override
  String get backendStatus => 'حالة الخادم';

  @override
  String get checkingStatus => 'جارٍ التحقق من الواجهة المحلية…';

  @override
  String get connectedStatus => 'متصل';

  @override
  String get unavailableStatus => 'غير متاح';

  @override
  String serviceVersion(String service, String version) {
    return '$service، الإصدار $version';
  }

  @override
  String get apiEndpoint => 'عنوان واجهة API';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get cancel => 'إلغاء';

  @override
  String get confirm => 'تأكيد';

  @override
  String get connectionError =>
      'تعذر الوصول إلى الواجهة المحلية. شغّل الخادم ثم أعد المحاولة.';

  @override
  String get restoringSession => 'جارٍ استعادة جلستك الآمنة';

  @override
  String get restoreSessionFailed =>
      'تعذرت استعادة جلستك. تحقق من الاتصال وأعد المحاولة.';

  @override
  String get splashEnglishTitle => 'Student Learning';

  @override
  String get splashProductTitle => 'طالب العلم';

  @override
  String get splashTagline => 'رفيقك الذكي للتفوق الدراسي';

  @override
  String get splashLoading => 'جارٍ التحميل...';

  @override
  String get onboardingSkip => 'تخطي';

  @override
  String get onboardingNext => 'التالي';

  @override
  String get onboardingPrevious => 'السابق';

  @override
  String get onboardingSwitchLanguage => 'EN';

  @override
  String get onboardingLibraryTitle => 'مكتبتك الدراسية في مكان واحد';

  @override
  String get onboardingLibraryDescription =>
      'تصفّح كتبك وملخصاتك بسهولة، ابحث داخل ملفات PDF، وسجّل ملاحظاتك على كل صفحة.';

  @override
  String get onboardingAssistantTitle => 'تعلّم بذكاء مع da7hee7';

  @override
  String get onboardingAssistantDescription =>
      'مساعدك الدراسي لشرح الدروس، التلخيص، وحل المسائل خطوة بخطوة مع المراجع المعتمدة.';

  @override
  String get onboardingPlannerTitle => 'نظّم مذاكرتك وتابع تقدمك';

  @override
  String get onboardingPlannerDescription =>
      'تدرّب على بنك الأسئلة والاختبارات الموقوتة، رتّب جدولك اليومي، واستخدم الحاسبة العلمية في أي وقت.';

  @override
  String get onboardingStart => 'ابدأ رحلتك الآن';

  @override
  String get onboardingAlreadyHaveAccount => 'لديّ حساب بالفعل؟ تسجيل الدخول';

  @override
  String get onboardingPreferenceFailed => 'تعذر حفظ اختيارك. حاول مرة أخرى.';

  @override
  String get authenticationTitle => 'افهمها بطريقتك';

  @override
  String get authenticationDescription =>
      'تعلمك وخططك وتقدمك في مكان واحد آمن.';

  @override
  String get signIn => 'تسجيل الدخول';

  @override
  String get loginAction => 'دخول إلى الدحيح';

  @override
  String get createAccount => 'إنشاء حساب';

  @override
  String get emailLabel => 'البريد الإلكتروني';

  @override
  String get displayNameLabel => 'الاسم الظاهر';

  @override
  String get passwordLabel => 'كلمة المرور';

  @override
  String get confirmPasswordLabel => 'تأكيد كلمة المرور';

  @override
  String get passwordHelp => 'استخدم 12 حرفًا على الأقل.';

  @override
  String get showPassword => 'إظهار كلمة المرور';

  @override
  String get hidePassword => 'إخفاء كلمة المرور';

  @override
  String get requiredField => 'هذا الحقل مطلوب.';

  @override
  String get invalidEmail => 'أدخل عنوان بريد إلكتروني صالحًا.';

  @override
  String get passwordTooShort => 'يجب ألا تقل كلمة المرور عن 12 حرفًا.';

  @override
  String get passwordTooLong => 'يجب ألا تزيد كلمة المرور عن 128 حرفًا.';

  @override
  String get passwordWhitespace => 'يجب ألا تبدأ كلمة المرور أو تنتهي بمسافات.';

  @override
  String get passwordMismatch => 'كلمتا المرور غير متطابقتين.';

  @override
  String get displayNameLength =>
      'يجب أن يتكون الاسم الظاهر من حرفين إلى 120 حرفًا.';

  @override
  String get invalidCredentials =>
      'البريد الإلكتروني أو كلمة المرور غير صحيحة.';

  @override
  String get emailAlreadyRegistered => 'هذا البريد الإلكتروني مسجل بالفعل.';

  @override
  String get authenticationFailed =>
      'تعذر إكمال المصادقة. تحقق من الخادم المحلي ثم أعد المحاولة.';

  @override
  String get forgotPassword => 'نسيت كلمة المرور؟';

  @override
  String get resetPasswordTitle => 'إعادة تعيين كلمة المرور';

  @override
  String get resetPasswordIntro =>
      'أدخل البريد الإلكتروني المرتبط بحسابك لطلب رمز إعادة التعيين.';

  @override
  String get sendResetCode => 'إرسال رمز إعادة التعيين';

  @override
  String get requestAnotherResetCode => 'طلب رمز جديد';

  @override
  String get resetCodeSent =>
      'إذا كان البريد مرتبطًا بحساب نشط، فسيُرسل إليه رمز إعادة التعيين. تحقق من الوارد والبريد غير المرغوب فيه.';

  @override
  String get resetCodeLabel => 'رمز من 10 أرقام';

  @override
  String get resetCodeInvalidFormat =>
      'أدخل الرمز المكوّن من 10 أرقام الموجود في البريد.';

  @override
  String get newPasswordLabel => 'كلمة المرور الجديدة';

  @override
  String get resetPasswordAction => 'تغيير كلمة المرور';

  @override
  String get invalidResetCode =>
      'الرمز غير صحيح أو انتهت صلاحيته. اطلب رمزًا جديدًا ثم حاول مرة أخرى.';

  @override
  String get resetEmailUnavailable =>
      'خدمة إرسال البريد غير مهيأة على الخادم بعد.';

  @override
  String get resetPasswordSuccess =>
      'تم تغيير كلمة المرور. سجّل الدخول بكلمة المرور الجديدة.';

  @override
  String get plannerTitle => 'خطة المذاكرة';

  @override
  String get plannerSubtitle => 'خطوة صغيرة كل يوم تصنع تقدمًا كبيرًا.';

  @override
  String get plannerToday => 'اليوم';

  @override
  String get plannerWeek => 'الأسبوع';

  @override
  String get plannerOverdue => 'متأخرة';

  @override
  String get plannerCompleted => 'مكتملة';

  @override
  String get plannerStudyTime => 'مدة المذاكرة هذا الأسبوع';

  @override
  String get plannerWeeklyProgress => 'تقدم الأسبوع';

  @override
  String plannerTaskCount(int completed, int total) {
    return '$completed من $total مهام';
  }

  @override
  String plannerMinutes(int count) {
    return '$count دقيقة';
  }

  @override
  String get plannerAddTask => 'إضافة مهمة';

  @override
  String get plannerEditTask => 'تعديل المهمة';

  @override
  String get plannerTaskTitle => 'عنوان المهمة';

  @override
  String get plannerTaskNotes => 'ملاحظات (اختياري)';

  @override
  String get plannerSubject => 'المادة (اختياري)';

  @override
  String get plannerChapter => 'الفصل (اختياري)';

  @override
  String get plannerNoSubject => 'بدون مادة';

  @override
  String get plannerNoChapter => 'بدون فصل';

  @override
  String get plannerPriority => 'الأولوية';

  @override
  String get plannerLow => 'منخفضة';

  @override
  String get plannerNormal => 'عادية';

  @override
  String get plannerHigh => 'مرتفعة';

  @override
  String get plannerEstimate => 'المدة التقديرية بالدقائق';

  @override
  String get plannerDueDate => 'موعد المهمة';

  @override
  String get plannerSave => 'حفظ المهمة';

  @override
  String get plannerCancel => 'إلغاء';

  @override
  String get plannerDelete => 'حذف المهمة';

  @override
  String get plannerDeleteConfirm =>
      'حذف هذه المهمة؟ ستبقى مدة المذاكرة المسجلة محفوظة.';

  @override
  String get plannerNoTasks => 'لا توجد مهام هنا بعد.';

  @override
  String get plannerLoadFailed => 'تعذر تحميل خطة المذاكرة. حاول مجددًا.';

  @override
  String get plannerSaveFailed =>
      'تعذر حفظ المهمة. تحقق من البيانات ثم أعد المحاولة.';

  @override
  String get plannerActionFailed => 'تعذر إكمال العملية. حاول مجددًا.';

  @override
  String get plannerStartStudy => 'ابدأ المذاكرة';

  @override
  String get plannerStopStudy => 'إنهاء الجلسة';

  @override
  String get plannerActiveSession => 'جلسة مذاكرة جارية';

  @override
  String get plannerLoadMore => 'تحميل المزيد';

  @override
  String get plannerPrevious => 'التاريخ السابق';

  @override
  String get plannerNext => 'التاريخ التالي';

  @override
  String get plannerSubjectLoadFailed => 'تعذر تحميل المواد.';

  @override
  String get plannerChapterLoadFailed => 'تعذر تحميل الفصول.';

  @override
  String get backToSignIn => 'العودة إلى تسجيل الدخول';

  @override
  String get profileTitle => 'ملفك الشخصي';

  @override
  String get profileSettingsTitle => 'الملف الشخصي والإعدادات';

  @override
  String get editProfile => 'تعديل معلومات الحساب';

  @override
  String get changeProfilePhoto => 'تغيير صورة الملف الشخصي';

  @override
  String get profilePhotoTooLarge => 'اختر صورة ملف شخصي أصغر من 5 ميجابايت.';

  @override
  String get profilePhotoInvalid => 'اختر صورة ملف شخصي بصيغة PNG أو JPEG.';

  @override
  String get profilePhotoUploadFailed =>
      'تعذر رفع صورة الملف الشخصي. أعد المحاولة.';

  @override
  String get languageDirection => 'اللغة والاتجاه';

  @override
  String get appearance => 'المظهر';

  @override
  String get lightMode => 'الوضع الفاتح';

  @override
  String get darkMode => 'الوضع الداكن';

  @override
  String get systemMode => 'حسب إعدادات الجهاز';

  @override
  String get quizReviewLesson => 'مراجعة الدرس';

  @override
  String get quizAdditionalPractice => 'تدريب إضافي';

  @override
  String get accountSecurity => 'الحساب والأمان';

  @override
  String get changePassword => 'تغيير كلمة المرور';

  @override
  String get sessionSecurity => 'إدارة الجلسات';

  @override
  String get currentSessionTitle => 'جلستك الحالية';

  @override
  String get currentSessionBody =>
      'يحفظ هذا الجهاز بيانات تحديث الجلسة داخل التخزين الآمن. يؤدي تسجيل الخروج إلى إلغاء الجلسة النشطة.';

  @override
  String get manageSessionsTitle => 'إدارة الجلسات';

  @override
  String get activeSessions => 'الجلسات النشطة';

  @override
  String get sessionsSecurityNotice =>
      'تابع الأجهزة المتصلة بحسابك لضمان الأمان ومنع التعارض أثناء الاختبارات';

  @override
  String get currentDeviceSection => 'الجهاز الحالي';

  @override
  String otherDevicesCount(int count) {
    return 'الأجهزة الأخرى ($count)';
  }

  @override
  String get currentDeviceActive => 'هذا الجهاز • نشط الآن';

  @override
  String get currentDevice => 'هذا الجهاز';

  @override
  String sessionCount(int count) {
    return '$count نشطة';
  }

  @override
  String get sessionLastActiveNow => 'نشطة الآن';

  @override
  String sessionLastActiveMinutes(int count) {
    return 'نشطة منذ $count دقيقة';
  }

  @override
  String sessionLastActiveHours(int count) {
    return 'نشطة منذ $count ساعة';
  }

  @override
  String sessionLastActiveDays(int count) {
    return 'نشطة منذ $count يوم';
  }

  @override
  String get revokeSession => 'إنهاء الجلسة';

  @override
  String get revokeOtherSessions => 'تسجيل الخروج من جميع الأجهزة الأخرى';

  @override
  String endSessionQuestion(String deviceName) {
    return 'إنهاء جلسة $deviceName؟';
  }

  @override
  String get endOtherSessionsQuestion => 'إنهاء جميع الجلسات الأخرى؟';

  @override
  String get endSessionExplanation =>
      'سيتم تسجيل خروج هذا الجهاز فوراً، ولن يتأثر جهازك الحالي أو سجل الحاسبة المحلي.';

  @override
  String get endOtherSessionsExplanation =>
      'سيتم تسجيل الخروج فوراً من جميع الأجهزة الأخرى المتصلة بحسابك، ولن يتأثر هذا الجهاز أو سجل الحاسبة المحلي.';

  @override
  String get confirmEndSession => 'تأكيد الإنهاء';

  @override
  String confirmRevokeSession(String deviceName) {
    return 'تسجيل خروج $deviceName؟ سيحتاج هذا الجهاز إلى تسجيل الدخول من جديد.';
  }

  @override
  String get confirmRevokeOtherSessions =>
      'تسجيل خروج كل الأجهزة الأخرى؟ ستظل جلستك الحالية نشطة.';

  @override
  String get sessionRevoked => 'تم إنهاء الجلسة بنجاح';

  @override
  String get otherSessionsRevoked => 'تم إنهاء الجلسات الأخرى بنجاح';

  @override
  String get onlyCurrentSession => 'لا توجد أجهزة أخرى متصلة بحسابك حالياً';

  @override
  String get sessionsLoadFailed => 'تعذر تحميل الجلسات النشطة.';

  @override
  String get sessionActionFailed => 'تعذر تحديث الجلسات. حاول مرة أخرى.';

  @override
  String get sessionEndedBySecurity =>
      'تم إنهاء هذه الجلسة من جهاز آخر أو بواسطة المسؤول. سجّل الدخول من جديد للمتابعة.';

  @override
  String welcomeUser(String name) {
    return 'مرحبًا، $name';
  }

  @override
  String get studentRole => 'طالب';

  @override
  String get adminRole => 'مسؤول';

  @override
  String get uiLanguage => 'لغة التطبيق';

  @override
  String get contentLanguage => 'لغة المحتوى التعليمي';

  @override
  String get englishLanguage => 'الإنجليزية';

  @override
  String get arabicLanguage => 'العربية';

  @override
  String get saveProfile => 'حفظ الملف الشخصي';

  @override
  String get profileUpdated => 'تم تحديث الملف الشخصي.';

  @override
  String get profileUpdateFailed => 'تعذر تحديث الملف الشخصي. أعد المحاولة.';

  @override
  String get logout => 'تسجيل الخروج';

  @override
  String get subjectsTitle => 'المواد';

  @override
  String get subjectsHeroSubtitle => 'اختر مادة وواصل رحلتك التعليمية.';

  @override
  String get homeNavigation => 'الرئيسية';

  @override
  String get homeProgressSnapshot => 'لمحة عن التقدم';

  @override
  String get homeTodayTasks => 'مهام اليوم';

  @override
  String get homeNoTasks => 'لا توجد مهام مذاكرة مجدولة اليوم.';

  @override
  String get homeStudyTools => 'أدوات الدراسة';

  @override
  String get homeViewAll => 'عرض الكل';

  @override
  String get exploreTitle => 'استكشاف';

  @override
  String get exploreHeroSubtitle =>
      'اكتشف الكتب والملخصات والدروس المناسبة لأهدافك التعليمية.';

  @override
  String get libraryTitle => 'مكتبتي';

  @override
  String get chaptersTitle => 'الفصول';

  @override
  String get subjectContentTitle => 'المحتوى التعليمي';

  @override
  String get booksTitle => 'الكتب';

  @override
  String get summariesTitle => 'الملخصات';

  @override
  String get lessonsTitle => 'الدروس';

  @override
  String get favoritesTitle => 'المفضلة';

  @override
  String get recentTitle => 'شوهد مؤخرًا';

  @override
  String get documentsTitle => 'المستندات';

  @override
  String get contentDetailsTitle => 'تفاصيل المحتوى';

  @override
  String get searchContent => 'البحث في المحتوى التعليمي';

  @override
  String get searchAction => 'بحث';

  @override
  String get allContent => 'الكل';

  @override
  String get categoryFilter => 'الفئة التعليمية';

  @override
  String get allCategories => 'كل الفئات';

  @override
  String get noSubjects => 'لا توجد مواد منشورة حاليًا.';

  @override
  String get noChapters => 'لا توجد فصول منشورة لهذه المادة.';

  @override
  String get noContent => 'لا يوجد محتوى منشور هنا حاليًا.';

  @override
  String get noLessons => 'لا توجد دروس منشورة في هذا الفصل.';

  @override
  String get noSearchResults => 'لا يوجد محتوى يطابق البحث والفلاتر.';

  @override
  String get emptyLibrary => 'المفضلة وسجل القراءة فارغان.';

  @override
  String get noFavorites => 'لم تضف أي كتب أو ملخصات إلى المفضلة.';

  @override
  String get noRecent => 'لم تفتح أي محتوى تعليمي بعد.';

  @override
  String get loadingContent => 'جارٍ تحميل المحتوى التعليمي';

  @override
  String get contentLoadFailed => 'تعذر تحميل المحتوى التعليمي. أعد المحاولة.';

  @override
  String get addFavorite => 'إضافة إلى المفضلة';

  @override
  String get removeFavorite => 'إزالة من المفضلة';

  @override
  String get bookType => 'كتاب';

  @override
  String get summaryType => 'ملخص';

  @override
  String get lessonType => 'درس';

  @override
  String get textAvailable => 'النص متاح داخل ملف PDF';

  @override
  String get scannedDocument => 'النص غير متاح؛ قد يكون الملف ممسوحًا ضوئيًا';

  @override
  String documentPages(int pageCount, String locale) {
    return '$pageCount صفحة • $locale';
  }

  @override
  String get openDocument => 'فتح ملف PDF';

  @override
  String get loadingDocument => 'جارٍ تحميل ملف PDF بأمان';

  @override
  String get documentLoadFailed =>
      'تعذر فتح ملف PDF. قد يكون تالفًا أو غير متاح أو لا تملك صلاحية الوصول إليه.';

  @override
  String get previousPage => 'الصفحة السابقة';

  @override
  String get nextPage => 'الصفحة التالية';

  @override
  String pageIndicator(int current, int total) {
    return 'الصفحة $current من $total';
  }

  @override
  String practicePositionCompact(int current, int total) {
    return '$current / $total';
  }

  @override
  String get zoomIn => 'تكبير';

  @override
  String get zoomOut => 'تصغير';

  @override
  String get searchDocument => 'البحث داخل ملف PDF';

  @override
  String get searchUnavailable => 'البحث النصي غير متاح لهذا الملف.';

  @override
  String searchMatches(int current, int total) {
    return '$current من $total';
  }

  @override
  String get addPageBookmark => 'إضافة علامة لهذه الصفحة';

  @override
  String get removePageBookmark => 'إزالة علامة هذه الصفحة';

  @override
  String get pageBookmarks => 'علامات الصفحات';

  @override
  String get noPageBookmarks => 'لا توجد صفحات محفوظة حتى الآن.';

  @override
  String readingProgress(int percentage) {
    return 'تقدم القراءة: $percentage%';
  }

  @override
  String readingPercent(int percentage) {
    return '$percentage%';
  }

  @override
  String pageLabel(int page) {
    return 'الصفحة $page';
  }

  @override
  String get readingStateSaveFailed => 'تعذر حفظ حالة القراءة. أعد المحاولة.';

  @override
  String get calculatorTitle => 'الآلة الحاسبة';

  @override
  String get calculatorMode => 'الوضع';

  @override
  String get calculatorShiftKey => 'SHIFT';

  @override
  String get calculatorAlphaKey => 'ALPHA';

  @override
  String get basicMode => 'أساسي';

  @override
  String get scientificMode => 'علمي';

  @override
  String get fractionsMode => 'كسور';

  @override
  String get complexMode => 'أعداد مركبة';

  @override
  String get statisticsMode => 'إحصاء';

  @override
  String get equationsMode => 'معادلات';

  @override
  String get polynomialMode => 'كثيرات الحدود';

  @override
  String get matricesMode => 'مصفوفات';

  @override
  String get vectorsMode => 'متجهات';

  @override
  String get numericalMode => 'حساب عددي';

  @override
  String get expressionLabel => 'التعبير';

  @override
  String get resultLabel => 'النتيجة';

  @override
  String get calculateAction => 'احسب';

  @override
  String get clearAction => 'مسح';

  @override
  String get deleteAction => 'حذف آخر حرف';

  @override
  String get historyTitle => 'سجل العمليات';

  @override
  String get emptyHistory => 'لا توجد عمليات في جلسة التطبيق الحالية.';

  @override
  String get degreesLabel => 'درجات';

  @override
  String get radiansLabel => 'راديان';

  @override
  String get automaticDisplay => 'تلقائي';

  @override
  String get decimalDisplay => 'عشري';

  @override
  String get scientificDisplay => 'علمي';

  @override
  String get improperFraction => 'كسر غير فعلي';

  @override
  String get mixedFraction => 'عدد كسري';

  @override
  String get calculatorInvalidExpression => 'راجع التعبير ثم حاول مرة أخرى.';

  @override
  String get calculatorDivisionByZero => 'القسمة على صفر غير معرّفة.';

  @override
  String get calculatorDomainError => 'القيمة خارج المجال الصحيح لهذه العملية.';

  @override
  String get calculatorOverflow => 'النتيجة كبيرة جدًا أو غير محدودة.';

  @override
  String get calculatorInvalidDimensions =>
      'الأبعاد المدخلة لا تناسب هذه العملية.';

  @override
  String get calculatorSingularMatrix => 'هذه المصفوفة منفردة وليس لها معكوس.';

  @override
  String get calculatorInvalidEquation =>
      'بيانات المعادلة غير صحيحة أو لا يوجد حل محلي وحيد.';

  @override
  String get calculatorConvergenceError => 'لم تصل الطريقة العددية إلى حل.';

  @override
  String get calculatorUnsupported => 'هذه العملية غير مدعومة.';

  @override
  String get calculatorServerFailed =>
      'تعذر على محلل المعادلات الدقيق إكمال الطلب. تحقق من الخادم المحلي والمدخلات.';

  @override
  String get datasetXLabel => 'قيم X';

  @override
  String get datasetYLabel => 'قيم Y (اختيارية للانحدار)';

  @override
  String get datasetHint => 'مثال: 1، 2، 3، 4';

  @override
  String get oneVariableStats => 'إحصاء متغير واحد';

  @override
  String get linearRegressionAction => 'انحدار خطي';

  @override
  String get countLabel => 'العدد';

  @override
  String get sumLabel => 'المجموع';

  @override
  String get meanLabel => 'المتوسط';

  @override
  String get medianLabel => 'الوسيط';

  @override
  String get populationVarianceLabel => 'تباين المجتمع';

  @override
  String get sampleVarianceLabel => 'تباين العينة';

  @override
  String get populationDeviationLabel => 'الانحراف المعياري للمجتمع';

  @override
  String get sampleDeviationLabel => 'الانحراف المعياري للعينة';

  @override
  String get minimumLabel => 'أصغر قيمة';

  @override
  String get maximumLabel => 'أكبر قيمة';

  @override
  String get slopeLabel => 'الميل';

  @override
  String get interceptLabel => 'المقطع';

  @override
  String get correlationLabel => 'الارتباط';

  @override
  String get matrixALabel => 'المصفوفة A';

  @override
  String get matrixBLabel => 'المصفوفة B';

  @override
  String get matrixHint =>
      'افصل الصفوف بفاصلة منقوطة والقيم بفاصلة. مثال: 1,2;3,4';

  @override
  String get operationLabel => 'العملية';

  @override
  String get addOperation => 'جمع';

  @override
  String get subtractOperation => 'طرح';

  @override
  String get multiplyOperation => 'ضرب';

  @override
  String get determinantOperation => 'محدد A';

  @override
  String get inverseOperation => 'معكوس A';

  @override
  String get transposeOperation => 'منقول A';

  @override
  String get vectorALabel => 'المتجه A';

  @override
  String get vectorBLabel => 'المتجه B';

  @override
  String get vectorHint => 'أدخل مركبتين أو ثلاثًا مفصولة بفواصل';

  @override
  String get dotProductOperation => 'الضرب القياسي';

  @override
  String get crossProductOperation => 'الضرب الاتجاهي';

  @override
  String get magnitudeOperation => 'مقدار A';

  @override
  String get polynomialCoefficientsLabel => 'المعاملات';

  @override
  String get polynomialCoefficientsHint =>
      'من أعلى درجة إلى الحد الثابت. مثال: 1, -5, 6';

  @override
  String get variableLabel => 'المتغير';

  @override
  String get exactSolverNotice => 'يحسب الخادم المحلي الموثّق الجذور الدقيقة.';

  @override
  String get equationRowsLabel => 'صفوف المعادلات الموسعة';

  @override
  String get equationRowsHint => 'مثال: 2,1,5;1,-1,1';

  @override
  String get variablesLabel => 'المتغيرات';

  @override
  String get variablesHint => 'مثال: x,y';

  @override
  String get numericalExpressionHint => 'استخدم x كمتغير. مثال: sin(x)';

  @override
  String get derivativeOperation => 'المشتقة عند x';

  @override
  String get integralOperation => 'تكامل سمبسون';

  @override
  String get rootOperation => 'جذر بطريقة التنصيف';

  @override
  String get pointLabel => 'النقطة x';

  @override
  String get lowerBoundLabel => 'الحد الأدنى';

  @override
  String get upperBoundLabel => 'الحد الأعلى';

  @override
  String get sessionHistoryNotice =>
      'يُحفظ السجل خلال جلسة التطبيق المفتوحة فقط.';

  @override
  String get assistantTitle => 'da7hee7';

  @override
  String get assistantWelcome => 'أهلاً بك مع da7hee7';

  @override
  String get assistantWelcomeDescription =>
      'مساعدك الدراسي في الشرح والتلخيص وحل أسئلة الدراسة';

  @override
  String get assistantHistory => 'المحادثات السابقة';

  @override
  String get assistantHistorySearch => 'ابحث في محادثاتك...';

  @override
  String get assistantToday => 'اليوم';

  @override
  String get assistantThisWeek => 'هذا الأسبوع';

  @override
  String get assistantEarlier => 'سابقاً';

  @override
  String get assistantExplainPrompt => 'اشرح لي درساً ببساطة';

  @override
  String get assistantSummarizePrompt => 'لخّص فصلاً في نقاط';

  @override
  String get assistantSolvePrompt => 'حل مسألة خطوة بخطوة';

  @override
  String get assistantReviewPrompt => 'اعمل لي مراجعة سريعة';

  @override
  String get assistantThinking => 'da7hee7 يجهز الشرح...';

  @override
  String get assistantFollowupPractice => 'أعطني سؤال تدريب';

  @override
  String get assistantFollowupSimpler => 'اشرح بمثال أبسط';

  @override
  String get assistantSaveNote => 'حفظ في ملاحظاتي';

  @override
  String get assistantSaveWorkspace => 'حفظ في المساحة الشخصية';

  @override
  String get assistantSaved => 'تم الحفظ في المساحة الشخصية.';

  @override
  String get assistantSourceTitle => 'المصدر التعليمي المرتبط';

  @override
  String assistantOpenPage(int page) {
    return 'فتح صفحة $page في قارئ PDF';
  }

  @override
  String get assistantSourceUnavailable => 'لا يمكن فتح هذا المصدر كملف PDF.';

  @override
  String get assistantMessageHintNew => 'اسأل da7hee7 عن أي درس أو مسألة...';

  @override
  String get assistantDescription =>
      'مساعدك الذكي للمذاكرة. اسأل عن أي فكرة، افهمها خطوة بخطوة، أو اطلب تلخيص ما تدرسه.';

  @override
  String get assistantHistoryTitle => 'سجل المحادثات';

  @override
  String get newConversation => 'محادثة جديدة';

  @override
  String get newConversationTitle => 'بدء محادثة';

  @override
  String get conversationTitleOptional => 'العنوان (اختياري)';

  @override
  String get conversationPurpose => 'هدف التعلّم';

  @override
  String get purposeGeneral => 'طرح سؤال';

  @override
  String get purposeExplainConcept => 'شرح مفهوم';

  @override
  String get purposeSummarizeContent => 'تلخيص محتوى';

  @override
  String get purposePracticeQuestions => 'إنشاء أسئلة تدريبية';

  @override
  String get purposeExplainMistake => 'شرح خطأ';

  @override
  String get purposeMathSteps => 'شرح الرياضيات خطوة بخطوة';

  @override
  String get purposeAnalyzeContent => 'تحليل محتوى تعليمي';

  @override
  String get createAction => 'إنشاء';

  @override
  String get cancelAction => 'إلغاء';

  @override
  String get loadingConversations => 'جارٍ تحميل المحادثات';

  @override
  String get noConversations => 'ابدأ أول محادثة مع da7hee7.';

  @override
  String get conversationHistoryFailed => 'تعذر تحميل سجل المحادثات.';

  @override
  String get conversationLoadFailed => 'تعذر تحميل هذه المحادثة.';

  @override
  String messageCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count رسالة',
      many: '$count رسالة',
      few: '$count رسائل',
      two: 'رسالتان',
      one: 'رسالة واحدة',
      zero: 'لا رسائل',
    );
    return '$_temp0';
  }

  @override
  String get aiProviderUnavailable => 'da7hee7 غير متاح الآن';

  @override
  String get aiProviderUnavailableDetail =>
      'تعذر إنشاء إجابة في الوقت الحالي. سيظل سجل محادثاتك متاحًا. حاول مرة أخرى لاحقًا.';

  @override
  String get noConversationMessages => 'اكتب أول سؤال في هذه المحادثة.';

  @override
  String get aiMessageHint => 'اكتب سؤالك التعليمي';

  @override
  String get sendMessage => 'إرسال الرسالة';

  @override
  String get sendingMessage => 'جارٍ إنشاء الإجابة';

  @override
  String get aiMessageRequired => 'اكتب سؤالًا قبل الإرسال.';

  @override
  String get aiMessageTooLong => 'لا يمكن أن تزيد الرسالة عن 4000 حرف.';

  @override
  String get aiMessageSendFailed => 'تعذر إرسال سؤالك. حاول مرة أخرى بعد قليل.';

  @override
  String get copyResponse => 'نسخ الإجابة';

  @override
  String get responseCopied => 'تم نسخ الإجابة.';

  @override
  String get clearConversation => 'مسح المحادثة';

  @override
  String get clearConversationQuestion =>
      'هل تريد حذف كل رسائل هذه المحادثة؟ ستظل جلسة المحادثة موجودة.';

  @override
  String get keepConversation => 'الاحتفاظ بالرسائل';

  @override
  String get conversationCleared => 'تم مسح المحادثة.';

  @override
  String get conversationClearFailed => 'تعذر مسح المحادثة.';

  @override
  String get addContext => 'إضافة سياق';

  @override
  String get removeContext => 'إزالة السياق';

  @override
  String get contextLabel => 'سياق للسؤال التالي';

  @override
  String get contextHint =>
      'الصق درسًا أو ملاحظة ليشرحها المساعد أو يلخصها أو يحللها';

  @override
  String get contextOneMessageNotice =>
      'يُرسل هذا السياق مع السؤال التالي فقط ولا يُحفظ في سجل المحادثة.';

  @override
  String get studentContextLabel => 'سياق أضافه الطالب';

  @override
  String get assistantDisclaimer =>
      'قد تحتوي إجابات الذكاء الاصطناعي على أخطاء. تحقق من الحقائق والحسابات المهمة.';

  @override
  String get chooseEducationalSources => 'اختيار مصادر تعليمية';

  @override
  String get wholeSubject => 'مادة كاملة';

  @override
  String get selectedContent => 'محتوى محدد';

  @override
  String get useSources => 'استخدام المصادر';

  @override
  String get ragUnavailable =>
      'البحث داخل المصادر التعليمية غير متاح الآن. حاول مرة أخرى لاحقًا.';

  @override
  String get ragScopeLoadFailed => 'تعذر تحميل المصادر التعليمية.';

  @override
  String get ragInsufficientContext =>
      'لا تحتوي المصادر التعليمية المحددة على سياق كافٍ ذي صلة بهذا السؤال.';

  @override
  String get sourceReferences => 'المصادر التعليمية';

  @override
  String sourceReferenceLabel(int order) {
    return 'المصدر $order';
  }

  @override
  String subjectScopeLabel(String name) {
    return 'المادة: $name';
  }

  @override
  String contentScopeLabel(int count) {
    return '$count مصادر محددة';
  }

  @override
  String get askAboutContent => 'اسأل المساعد عن هذا المحتوى';

  @override
  String get assistantConversationStartFailed =>
      'تعذر بدء محادثة مع المساعد لهذا المحتوى.';

  @override
  String get questionBankTitle => 'بنك الأسئلة';

  @override
  String get questionBankSubtitle =>
      'تدرّب حسب مستواك وافهم كل إجابة من خلال شرح واضح.';

  @override
  String get questionBankLoadFailed =>
      'تعذر تحميل الأسئلة. تحقق من الخادم المحلي وحاول مرة أخرى.';

  @override
  String get noQuestionsMatch =>
      'لا توجد أسئلة منشورة تطابق عوامل التصفية حاليًا.';

  @override
  String get allQuestionsLoaded => 'وصلت إلى نهاية هذه الأسئلة.';

  @override
  String get loadMoreQuestions => 'تحميل أسئلة أخرى';

  @override
  String get filterQuestions => 'اختر التدريب المناسب';

  @override
  String get filterBySubject => 'المادة';

  @override
  String get filterByChapter => 'الفصل';

  @override
  String get filterByDifficulty => 'مستوى الصعوبة';

  @override
  String get allDifficulties => 'الكل';

  @override
  String get clearFilters => 'مسح عوامل التصفية';

  @override
  String get difficultyEasy => 'سهل';

  @override
  String get difficultyMedium => 'متوسط';

  @override
  String get difficultyHard => 'صعب';

  @override
  String get questionTypeMultipleChoice => 'اختيار من متعدد';

  @override
  String get questionTypeTrueFalse => 'صح أو خطأ';

  @override
  String get questionTypeNumerical => 'إجابة رقمية';

  @override
  String get questionTypeShortAnswer => 'إجابة قصيرة';

  @override
  String marksLabel(int count) {
    return '$count درجات';
  }

  @override
  String get practiceQuestion => 'حل السؤال';

  @override
  String get trueAnswer => 'صح';

  @override
  String get falseAnswer => 'خطأ';

  @override
  String get numericalAnswer => 'الإجابة الرقمية';

  @override
  String get shortAnswer => 'إجابتك المختصرة';

  @override
  String get answerHint => 'اكتب إجابتك';

  @override
  String get answerRequired => 'اختر أو اكتب إجابة قبل الإرسال.';

  @override
  String get submitAnswer => 'إرسال الإجابة';

  @override
  String get practiceSubmitToCheck => 'تسليم الإجابة للتحقق';

  @override
  String practiceQuestionOf(int current, int total) {
    return 'سؤال $current من $total';
  }

  @override
  String practiceQuestionNumber(int current) {
    return 'سؤال $current';
  }

  @override
  String practiceCharacters(int current, int maximum) {
    return '$current / $maximum حرف';
  }

  @override
  String get practiceYourAnswer => 'إجابتك';

  @override
  String get practiceModelAnswer => 'الإجابة النموذجية';

  @override
  String get practicePartiallyCorrect => 'إجابة صحيحة جزئياً';

  @override
  String get practiceNeedsReview => 'تحتاج مراجعة';

  @override
  String get practiceDetailedExplanation => 'الشرح التفصيلي';

  @override
  String get practiceSolutionSteps => 'خطوات الحل التفصيلية';

  @override
  String get practiceSaveForReview => 'حفظ للمراجعة';

  @override
  String get practiceNextQuestion => 'السؤال التالي';

  @override
  String get practiceCalculator => 'الحاسبة';

  @override
  String get answerSubmissionFailed => 'تعذر تصحيح إجابتك. حاول مرة أخرى.';

  @override
  String get correctAnswerResult => 'إجابة صحيحة';

  @override
  String get incorrectAnswerResult => 'استمر في التعلّم';

  @override
  String get correctAnswerLabel => 'الإجابة الصحيحة';

  @override
  String get explanationLabel => 'الشرح';

  @override
  String get quizzesTitle => 'الاختبارات';

  @override
  String get quizSearchHint => 'ابحث في الاختبارات...';

  @override
  String get quizAllSubjects => 'الكل';

  @override
  String get quizAvailableTab => 'المتاحة الآن';

  @override
  String get quizCompletedTab => 'المكتملة';

  @override
  String get quizUpcomingTab => 'القادمة';

  @override
  String get quizAvailableBadge => 'متاح الآن';

  @override
  String quizCompletedBadge(int percentage) {
    return 'مكتمل • $percentage%';
  }

  @override
  String quizUpcomingBadge(String when) {
    return 'يبدأ $when';
  }

  @override
  String get quizNotStartedYet => 'لم يحِن موعد بدء هذا الاختبار بعد.';

  @override
  String get quizOnlineLabel => 'متصل';

  @override
  String get quizShowInstructions => 'عرض التعليمات والبدء';

  @override
  String get quizReviewResult => 'مراجعة النتيجة';

  @override
  String get quizNoCompleted => 'لم تُكمل أي اختبار بعد.';

  @override
  String get quizNoUpcoming => 'لا توجد اختبارات مجدولة حالياً.';

  @override
  String get quizInstructionsTitle => 'تعليمات الاختبار';

  @override
  String get quizImportantInstructions => 'تعليمات مهمة قبل البدء';

  @override
  String get quizInstructionTimer =>
      'يبدأ المؤقت فور البدء ولا يمكن إيقافه مؤقتاً.';

  @override
  String get quizInstructionOnline =>
      'يتطلب الاختبار اتصالاً مستقراً بالإنترنت.';

  @override
  String get quizInstructionDevice =>
      'يُسمح بفتح الاختبار من جهاز واحد نشط في نفس الوقت.';

  @override
  String get quizInstructionReview =>
      'يمكنك مراجعة الأسئلة قبل إرسال الإجابات.';

  @override
  String get quizInstructionsAgree => 'قرأت التعليمات وأنا مستعد للبدء';

  @override
  String get quizStartNow => 'ابدأ الاختبار الآن';

  @override
  String get quizOfflineAlert =>
      'تعذر الاتصال بالخادم. اتصل بالإنترنت ثم حاول مرة أخرى.';

  @override
  String get quizOpenSessions => 'إدارة الجلسات';

  @override
  String get quizReviewLoadFailed => 'تعذر تحميل النتيجة. حاول مرة أخرى.';

  @override
  String get quizzesSubtitle =>
      'اختبر فهمك في تقييمات مؤقتة وآمنة، وتعلّم من كل نتيجة.';

  @override
  String get browseQuizzes => 'تصفّح الاختبارات';

  @override
  String get quizListLoadFailed =>
      'تعذر تحميل الاختبارات. تحقق من الخادم المحلي وحاول مرة أخرى.';

  @override
  String get noQuizzesAvailable => 'لا توجد اختبارات منشورة حاليًا.';

  @override
  String get allQuizzesLoaded => 'وصلت إلى نهاية الاختبارات.';

  @override
  String get loadMoreQuizzes => 'تحميل اختبارات أخرى';

  @override
  String quizMinutesLabel(int count) {
    return '$count دقيقة';
  }

  @override
  String quizQuestionsLabel(int count) {
    return '$count أسئلة';
  }

  @override
  String quizPassingScoreLabel(int percentage) {
    return 'النجاح من $percentage%';
  }

  @override
  String get quizRandomizedLabel => 'ترتيب عشوائي';

  @override
  String get startQuiz => 'بدء الاختبار';

  @override
  String get resumeQuiz => 'استكمال الاختبار';

  @override
  String get quizStartTitle => 'هل أنت مستعد؟';

  @override
  String get quizStartMessage =>
      'يبدأ المؤقت فورًا. تُحفظ إجاباتك بأمان ولا تُحسب الدرجة إلا على الخادم.';

  @override
  String get quizStartFailed => 'تعذر بدء الاختبار. ربما لم يعد متاحًا.';

  @override
  String get quizActiveOnAnotherSession =>
      'هذا الاختبار المؤقت مفتوح بالفعل على جهاز آخر. أنهِه هناك قبل البدء من هذا الجهاز.';

  @override
  String quizQuestionProgress(int current, int total) {
    return 'السؤال $current من $total';
  }

  @override
  String quizAnsweredProgress(int answered, int total) {
    return 'تمت إجابة $answered من $total';
  }

  @override
  String get quizTimeRemaining => 'الوقت المتبقي';

  @override
  String get quizPreviousQuestion => 'السابق';

  @override
  String get quizNextQuestion => 'التالي';

  @override
  String get quizSaveAnswer => 'حفظ الإجابة';

  @override
  String get quizAnswerSaved => 'تم حفظ الإجابة';

  @override
  String get quizAnswerSaveFailed =>
      'تعذر حفظ الإجابة. تحقق من الاتصال وحاول مرة أخرى.';

  @override
  String get quizNumericalInvalid => 'أدخل رقمًا صحيحًا قبل المتابعة.';

  @override
  String get quizSubmit => 'تسليم الاختبار';

  @override
  String get quizSubmitTitle => 'هل تريد تسليم الاختبار؟';

  @override
  String quizSubmitMessage(int count) {
    return 'ما زال لديك $count أسئلة بلا إجابة. لن تتمكن من تغيير الإجابات بعد التسليم.';
  }

  @override
  String get quizSubmitCompleteMessage =>
      'أجبت عن كل الأسئلة. لن تتمكن من تغيير الإجابات بعد التسليم.';

  @override
  String get keepAnswering => 'متابعة الحل';

  @override
  String get confirmSubmission => 'تسليم الآن';

  @override
  String get quizSubmitting => 'جارٍ التسليم وحساب درجتك';

  @override
  String get quizSubmitFailed => 'تعذر تسليم الاختبار. حاول مرة أخرى.';

  @override
  String get quizTimeExpired => 'انتهى الوقت. جارٍ تسليم إجاباتك المحفوظة.';

  @override
  String get quizResultsTitle => 'نتيجة الاختبار';

  @override
  String get quizPassed => 'أحسنت، لقد نجحت!';

  @override
  String get quizNotPassed => 'استمر في التدريب، أنت تقترب من النجاح.';

  @override
  String get quizScoreLabel => 'الدرجة';

  @override
  String get quizPercentageLabel => 'النسبة';

  @override
  String get quizTimeSpentLabel => 'الوقت المستغرق';

  @override
  String get quizCorrectLabel => 'صحيحة';

  @override
  String get quizWrongLabel => 'خاطئة';

  @override
  String get quizUnansweredLabel => 'بلا إجابة';

  @override
  String get quizWeakTopics => 'موضوعات تحتاج إلى مراجعة';

  @override
  String quizLostMarksLabel(int count) {
    return '$count درجات يمكنك استعادتها';
  }

  @override
  String get quizReviewTitle => 'مراجعة الإجابات';

  @override
  String get quizYourAnswer => 'إجابتك';

  @override
  String get quizNoAnswer => 'لم تُجب';

  @override
  String quizQuestionResultMarks(int awarded, int total) {
    return '$awarded / $total درجات';
  }

  @override
  String quizDurationHoursMinutes(int hours, int minutes) {
    return '$hours ساعة و$minutes دقيقة';
  }

  @override
  String quizDurationMinutesSeconds(int minutes, int seconds) {
    return '$minutes دقيقة و$seconds ثانية';
  }

  @override
  String get workspaceTitle => 'مساحتي الشخصية';

  @override
  String get workspaceSavedContent => 'المحتوى المحفوظ';

  @override
  String get workspaceBooks => 'الكتب';

  @override
  String get workspaceSummaries => 'الملخصات';

  @override
  String get workspaceNotes => 'ملاحظاتي';

  @override
  String get workspaceBookmarks => 'علامات الصفحات';

  @override
  String get workspaceQuestions => 'الأسئلة المحفوظة';

  @override
  String get workspaceCalculations => 'آخر العمليات الحسابية';

  @override
  String get workspaceAddNote => 'إضافة ملاحظة';

  @override
  String get workspaceEditNote => 'تعديل الملاحظة';

  @override
  String get workspaceNoteTitle => 'العنوان';

  @override
  String get workspaceNoteBody => 'الملاحظة';

  @override
  String get workspaceNoteSearch => 'ابحث في ملاحظاتك';

  @override
  String get workspaceQuestionSearch => 'ابحث في الأسئلة المحفوظة';

  @override
  String get workspaceSave => 'حفظ';

  @override
  String get workspaceDelete => 'حذف';

  @override
  String get workspaceDeleteNoteConfirm =>
      'هل تريد حذف هذه الملاحظة؟ لا يمكن التراجع عن ذلك.';

  @override
  String get workspaceCancel => 'إلغاء';

  @override
  String get workspaceSaveQuestion => 'حفظ السؤال';

  @override
  String get workspaceRemoveQuestion => 'إزالة السؤال المحفوظ';

  @override
  String get workspaceSavedQuestion => 'تم حفظ السؤال';

  @override
  String get workspaceEmpty => 'لا يوجد شيء هنا بعد.';

  @override
  String get workspaceLoadMore => 'عرض المزيد';

  @override
  String workspacePage(int page) {
    return 'صفحة $page';
  }

  @override
  String get workspaceAttachedContent => 'مرتبطة بمحتوى تعليمي';

  @override
  String workspaceAttachedPage(int page) {
    return 'مرتبطة بصفحة PDF رقم $page';
  }

  @override
  String get workspaceActionFailed => 'تعذر حفظ التغيير. حاول مرة أخرى.';

  @override
  String get workspaceLocalHistory =>
      'محفوظة بأمان على هذا الجهاز لهذا الحساب. لا تُرسل العمليات إلى الخادم.';

  @override
  String get progressTitle => 'تقدمي الدراسي';

  @override
  String get progressRealData =>
      'إحصاءات مبنية على نشاطك المحفوظ، دون درجات تقديرية.';

  @override
  String get progressOverview => 'نظرة عامة';

  @override
  String get progressWeeklyStudy => 'المذاكرة هذا الأسبوع (بتوقيت UTC)';

  @override
  String get progressWeeklyScale =>
      'الأشرطة تقارن أيام الأسبوع، وليست هدف إنجاز.';

  @override
  String get progressSubjects => 'التقدم حسب المادة';

  @override
  String progressSubjectsCount(int shown, int total) {
    return 'عرض $shown من $total مواد';
  }

  @override
  String get progressLoadMoreSubjects => 'عرض مواد أخرى';

  @override
  String get progressQuizPerformance => 'نتائج الاختبارات الأخيرة';

  @override
  String get progressWeakTopics => 'موضوعات تحتاج مراجعة';

  @override
  String get progressNoSubjects => 'لا توجد مواد منشورة بعد.';

  @override
  String get progressNoQuizzes => 'لم ترسل أي اختبار بعد.';

  @override
  String get progressNoWeakTopics =>
      'لا توجد إجابات كافية لتحديد موضوع ضعيف حتى الآن.';

  @override
  String get progressLoadFailed => 'تعذر تحميل تقدمك الدراسي.';

  @override
  String get progressBooksOpened => 'كتب فُتحت';

  @override
  String get progressReadingDocuments => 'ملفات PDF لها تقدم قراءة';

  @override
  String get progressReadingAverage => 'متوسط تقدم قراءة PDF';

  @override
  String progressReadingAverageLabel(String value) {
    return 'متوسط تقدم قراءة PDF: $value';
  }

  @override
  String get progressCompletedLessons => 'دروس مكتملة';

  @override
  String get progressQuizAttempts => 'اختبارات أُرسلت';

  @override
  String get progressQuizAverage => 'متوسط درجات الاختبارات';

  @override
  String progressQuizAverageLabel(String value) {
    return 'متوسط درجات الاختبارات: $value';
  }

  @override
  String get progressQuestionsSolved => 'أسئلة أُجيب عنها';

  @override
  String get progressCorrectAnswers => 'إجابات صحيحة';

  @override
  String get progressWrongAnswers => 'إجابات خاطئة';

  @override
  String get progressStudySessions => 'جلسات مذاكرة منتهية';

  @override
  String progressSessionsCount(int count) {
    return '$count جلسات';
  }

  @override
  String get progressStudyDuration => 'مدة المذاكرة المسجلة';

  @override
  String get progressAiUsage => 'ردود المساعد الذكي';

  @override
  String get progressCalculatorUsage =>
      'عمليات حسابية منذ التحديث على هذا الجهاز';

  @override
  String get progressUnavailable => 'غير متاح';

  @override
  String get progressNotAvailable => 'غير متاح بعد';

  @override
  String progressDuration(int hours, int minutes, int seconds) {
    return '$hoursس $minutesد $secondsث';
  }

  @override
  String progressLessonsOf(int completed, int available) {
    return 'اكتمل $completed من $available درس منشور';
  }

  @override
  String progressSubjectDetails(int books, int quizzes, int questions) {
    return '$books كتب · $quizzes اختبارات · $questions إجابات';
  }

  @override
  String progressSubjectAccuracy(int correct, int wrong) {
    return '$correct صحيحة · $wrong خاطئة';
  }

  @override
  String progressStudyDurationLabel(String duration) {
    return 'مدة المذاكرة: $duration';
  }

  @override
  String progressWeakEvidence(int solved, int wrong) {
    return '$solved إجابات · $wrong خاطئة';
  }

  @override
  String get progressMarkLessonComplete => 'تحديد الدرس كمكتمل';

  @override
  String get progressLessonCompleted => 'اكتمل الدرس — اضغط للتراجع';

  @override
  String get progressLessonUpdateFailed => 'تعذر تحديث حالة إكمال الدرس.';

  @override
  String get notificationsTitle => 'الإشعارات';

  @override
  String get notificationsSubtitle => 'التذكيرات والإعلانات';

  @override
  String get notificationsLoadFailed => 'تعذر تحميل الإشعارات.';

  @override
  String get notificationsActionFailed => 'تعذر تحديث الإشعار.';

  @override
  String get notificationsEmpty => 'لا توجد إشعارات بعد.';

  @override
  String get notificationsReadAll => 'قراءة الكل';

  @override
  String get notificationsMarkRead => 'تحديد كمقروء';

  @override
  String get notificationsDelete => 'حذف';

  @override
  String get notificationsActions => 'خيارات الإشعار';

  @override
  String get notificationsMore => 'تحميل المزيد';

  @override
  String get moreNavigation => 'المزيد';

  @override
  String get offlineDownloadAction => 'تنزيل للقراءة دون إنترنت';

  @override
  String get offlineRemoveAction => 'حذف النسخة المحلية';

  @override
  String get offlineDownloadedMessage => 'تم حفظ الملف للقراءة دون إنترنت.';

  @override
  String get offlineRemovedMessage => 'تم حذف النسخة المحلية.';

  @override
  String get offlineDownloadFailed => 'تعذر تنزيل ملف PDF للقراءة دون إنترنت.';

  @override
  String get offlineReadingBanner => 'تقرأ النسخة المحفوظة دون إنترنت';

  @override
  String get offlinePendingSyncBanner => 'تعديلات محلية بانتظار المزامنة';

  @override
  String get offlineSyncNow => 'مزامنة الآن';

  @override
  String get offlineSyncSuccess =>
      'تمت مزامنة تقدم القراءة والإشارات المرجعية.';

  @override
  String get offlineSyncFailed =>
      'تعذرت مزامنة التعديلات المحلية. تحقق من الاتصال.';

  @override
  String get workspaceOfflineDownloads => 'التنزيلات الأوفلاين';

  @override
  String get workspaceOfflineEmpty => 'لا توجد ملفات PDF منزّلة بعد.';

  @override
  String get workspaceOfflineSyncAll => 'مزامنة التعديلات المعلّقة';

  @override
  String get workspaceOfflineRemoveConfirm =>
      'حذف نسخة PDF المنزّلة من هذا الجهاز؟';

  @override
  String workspaceOfflineMeta(int pages, String size) {
    return '$pages صفحات · $size';
  }

  @override
  String get deleteAccountAction => 'حذف الحساب نهائياً';

  @override
  String get deleteAccountWarning =>
      'سيؤدي هذا الإجراء إلى حذف حسابك وملاحظاتك والإشارات المرجعية وتقدم القراءة وخطة المذاكرة ومحادثات المساعد الذكي نهائياً. أدخل كلمة المرور الحالية للتأكيد.';

  @override
  String get deleteAccountWrongPassword =>
      'كلمة المرور التي أدخلتها غير صحيحة.';

  @override
  String get deleteAccountFailed => 'تعذر حذف الحساب. حاول مرة أخرى.';
}
