// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get settingsTitle => 'الإعدادات';

  @override
  String get languageSetting => 'اللغة';

  @override
  String get homePrivacyLine => 'مستنداتك تبقى على هذا الهاتف';

  @override
  String get themeSetting => 'المظهر';

  @override
  String get themeSystem => 'حسب النظام';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeDark => 'داكن';

  @override
  String get homeGreetingMorning => 'صباح الخير';

  @override
  String get homeGreetingAfternoon => 'مساء الخير';

  @override
  String get homeGreetingEvening => 'مساء الخير';

  @override
  String get homeScanTitle => 'مسح مستند';

  @override
  String get homeScanSubtitle => 'تُكتشف الحواف تلقائياً';

  @override
  String get homePdfToolsTitle => 'أدوات PDF';

  @override
  String get homeAllTools => 'كل الأدوات';

  @override
  String get homeRecentTitle => 'الأخيرة';

  @override
  String get homeSeeAll => 'عرض الكل';

  @override
  String get toolMerge => 'دمج';

  @override
  String get toolSplit => 'تقسيم';

  @override
  String get toolCompress => 'ضغط';

  @override
  String get toolImagesToPdf => 'صور إلى PDF';

  @override
  String get notAvailableYet => 'هذه الميزة غير متاحة بعد';

  @override
  String get dateToday => 'اليوم';

  @override
  String get dateYesterday => 'أمس';

  @override
  String pagesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count صفحة',
      many: '$count صفحة',
      few: '$count صفحات',
      two: 'صفحتان',
      one: 'صفحة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get navDesk => 'المكتب';

  @override
  String get navFiles => 'الملفات';

  @override
  String get navTools => 'الأدوات';

  @override
  String get filesSearchHint => 'ابحث في الأسماء ومحتوى المستندات';

  @override
  String get filesSearchClear => 'مسح البحث';

  @override
  String get filesViewAsGrid => 'عرض كشبكة';

  @override
  String get filesViewAsList => 'عرض كقائمة';

  @override
  String get filesEmptyTitle => 'لا توجد مستندات بعد';

  @override
  String get filesEmptyMessage => 'تظهر هنا المستندات التي تمسحها أو تستوردها';

  @override
  String get filesNoResultsTitle => 'لا توجد نتائج';

  @override
  String get filesNoResultsMessage => 'لا توجد مستندات للبحث فيها بعد';

  @override
  String get toolsSoonNote => 'ستصل هذه الأدوات في تحديث لاحق.';

  @override
  String get toolsGroupOrganize => 'تنظيم';

  @override
  String get toolsGroupConvert => 'تحويل';

  @override
  String get toolsGroupOptimize => 'تحسين';

  @override
  String get toolsGroupRecognize => 'التعرّف على النص';

  @override
  String get toolsRowMerge => 'دمج ملفات PDF';

  @override
  String get toolsRowSplit => 'تقسيم PDF';

  @override
  String get toolsRowExtract => 'استخراج الصفحات أو حذفها';

  @override
  String get toolsRowImagesToPdf => 'صور إلى PDF';

  @override
  String get toolsRowPdfToImages => 'PDF إلى صور';

  @override
  String get toolsRowCompress => 'ضغط PDF';

  @override
  String get toolsRowExtractText => 'استخراج النص';

  @override
  String get toolsRowSearchable => 'PDF قابل للبحث';

  @override
  String get filesImport => 'استيراد';

  @override
  String get filesSortTitle => 'الترتيب حسب';

  @override
  String get filesSortNewest => 'الأحدث أولاً';

  @override
  String get filesSortOldest => 'الأقدم أولاً';

  @override
  String get filesSortNameAsc => 'الاسم، من أ إلى ي';

  @override
  String get filesSortNameDesc => 'الاسم، من ي إلى أ';

  @override
  String get filesSortLargest => 'الأكبر حجماً أولاً';

  @override
  String get filesSortSmallest => 'الأصغر حجماً أولاً';

  @override
  String get filesFilterAll => 'الكل';

  @override
  String get filesCategoryPdf => 'PDF';

  @override
  String get filesCategoryImages => 'صور';

  @override
  String get filesCategoryWord => 'Word';

  @override
  String get filesCategorySpreadsheets => 'جداول';

  @override
  String get filesCategoryPresentations => 'عروض';

  @override
  String get filesCategoryText => 'نصوص';

  @override
  String get filesMoreOptions => 'خيارات أخرى';

  @override
  String get filesActionShare => 'مشاركة';

  @override
  String get filesActionRename => 'إعادة تسمية';

  @override
  String get filesActionDelete => 'حذف';

  @override
  String get filesSelectAll => 'تحديد الكل';

  @override
  String get filesCancelSelection => 'إلغاء التحديد';

  @override
  String get actionCancel => 'إلغاء';

  @override
  String get actionSave => 'حفظ';

  @override
  String get filesRenameTitle => 'إعادة تسمية المستند';

  @override
  String get filesRenameLabel => 'الاسم';

  @override
  String get filesRenameBlank => 'أدخل اسماً';

  @override
  String filesRenameTooLong(int max) {
    return 'استخدم $max حرفاً كحد أقصى';
  }

  @override
  String get filesUndo => 'تراجع';

  @override
  String get filesActionFailed => 'تعذّر تنفيذ ذلك. حاول مرة أخرى.';

  @override
  String get filesPreviewNotAvailable => 'فتح المستندات غير متاح بعد';

  @override
  String get filesLoadingLabel => 'جارٍ تحميل المستندات';

  @override
  String get filesErrorTitle => 'تعذّر تحميل مستنداتك';

  @override
  String get filesErrorMessage =>
      'حدث خطأ أثناء قراءة المكتبة. مستنداتك ما زالت على هذا الهاتف.';

  @override
  String get filesRetry => 'حاول مرة أخرى';

  @override
  String get filesNoMatchMessage =>
      'لا يوجد مستند مطابق. جرّب كلمة أو فئة أخرى.';

  @override
  String get filesClearFilters => 'مسح عوامل التصفية';

  @override
  String get filesEmptyImportMessage =>
      'استورد ملفات PDF والصور وOffice والنصوص من هذا الهاتف. تبقى عليه.';

  @override
  String filesImporting(int current, int total) {
    return 'استيراد $current من $total';
  }

  @override
  String filesImportedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم استيراد $count مستند',
      many: 'تم استيراد $count مستنداً',
      few: 'تم استيراد $count مستندات',
      two: 'تم استيراد مستندين',
      one: 'تم استيراد مستند واحد',
    );
    return '$_temp0';
  }

  @override
  String filesImportDuplicates(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ملف موجود في المكتبة مسبقاً',
      many: '$count ملفاً موجوداً في المكتبة مسبقاً',
      few: '$count ملفات موجودة في المكتبة مسبقاً',
      two: 'ملفان موجودان في المكتبة مسبقاً',
      one: 'ملف واحد موجود في المكتبة مسبقاً',
    );
    return '$_temp0';
  }

  @override
  String filesImportFailures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تعذّر استيراد $count ملف',
      many: 'تعذّر استيراد $count ملفاً',
      few: 'تعذّر استيراد $count ملفات',
      two: 'تعذّر استيراد ملفين',
      one: 'تعذّر استيراد ملف واحد',
    );
    return '$_temp0';
  }

  @override
  String get filesImportUnsupported => 'نوع هذا الملف غير مدعوم';

  @override
  String get filesImportDamaged =>
      'الملف تالف أو ليس من النوع الذي يدل عليه اسمه';

  @override
  String get filesImportUnreadable => 'تعذّرت قراءة الملف';

  @override
  String get filesImportNotSaved => 'تعذّر حفظ الملف على هذا الهاتف';

  @override
  String filesDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم حذف $count مستند',
      many: 'تم حذف $count مستنداً',
      few: 'تم حذف $count مستندات',
      two: 'تم حذف المستندين',
      one: 'تم حذف المستند',
    );
    return '$_temp0';
  }

  @override
  String filesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مستند',
      many: '$count مستنداً',
      few: '$count مستندات',
      two: 'مستندان',
      one: 'مستند واحد',
    );
    return '$_temp0';
  }

  @override
  String filesSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'محدد $count مستند',
      many: 'محدد $count مستنداً',
      few: 'محددة $count مستندات',
      two: 'محدد مستندان',
      one: 'محدد مستند واحد',
    );
    return '$_temp0';
  }

  @override
  String fileSizeBytes(String value) {
    return '‎$value B‎';
  }

  @override
  String fileSizeKilobytes(String value) {
    return '‎$value KB‎';
  }

  @override
  String fileSizeMegabytes(String value) {
    return '‎$value MB‎';
  }

  @override
  String fileSizeGigabytes(String value) {
    return '‎$value GB‎';
  }

  @override
  String get scannerClose => 'إغلاق الماسح';

  @override
  String get scannerFlashOff => 'الفلاش: متوقف';

  @override
  String get scannerFlashAuto => 'الفلاش: تلقائي';

  @override
  String get scannerFlashTorch => 'الضوء: مفعّل';

  @override
  String get scannerShutter => 'التقاط صورة للصفحة';

  @override
  String get scannerHintSearching => 'وجّه الكاميرا نحو صفحة';

  @override
  String get scannerHintFound => 'تم العثور على الصفحة';

  @override
  String get scannerAutoCaptureOn => 'الالتقاط التلقائي: مفعّل';

  @override
  String get scannerAutoCaptureOff => 'الالتقاط التلقائي: متوقف';

  @override
  String get scannerHintHold => 'ثبّت الهاتف';

  @override
  String get scannerDone => 'تم';

  @override
  String scannerSaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم حفظ $count صفحة',
      many: 'تم حفظ $count صفحة',
      few: 'تم حفظ $count صفحات',
      two: 'تم حفظ صفحتين',
      one: 'تم حفظ صفحة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get scannerSaveFailed =>
      'تعذّر حفظ الصفحة. تحقّق من المساحة الفارغة في هاتفك ثم حاول مرة أخرى.';

  @override
  String scannerDocumentTitle(DateTime date, DateTime time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.jm(localeName);
    final String timeString = timeDateFormat.format(time);

    return 'مسح $dateString، $timeString';
  }

  @override
  String get scannerView => 'عرض';

  @override
  String scanViewPageOf(int current, int total) {
    return 'الصفحة $current من $total';
  }

  @override
  String scanViewPageNumber(int number) {
    return 'الصفحة $number';
  }

  @override
  String get scanViewPictureMissing => 'صورة هذه الصفحة غير موجودة.';

  @override
  String get scanViewEmpty => 'لا توجد صفحات في هذا المسح.';

  @override
  String get scanViewOpenFailed => 'تعذّر فتح الصفحات.';

  @override
  String get editorTitle => 'تعديل المسح';

  @override
  String get editorClose => 'إغلاق المحرر';

  @override
  String get editorCrop => 'اقتصاص';

  @override
  String get editorRotate => 'تدوير';

  @override
  String get editorApply => 'تطبيق';

  @override
  String get editorAutoDetect => 'اكتشاف تلقائي';

  @override
  String get editorFullPage => 'الصفحة كاملة';

  @override
  String get editorResetCrop => 'إعادة ضبط الاقتصاص';

  @override
  String get editorDetecting => 'جارٍ البحث عن الصفحة';

  @override
  String get editorNoPageFound =>
      'لم يتم العثور على صفحة. تم تحديد الصورة كاملة.';

  @override
  String get editorSaveFailed => 'تعذّر حفظ التعديل. حاول مرة أخرى.';

  @override
  String get editorPictureFailed => 'تعذّر عرض هذه الصفحة.';

  @override
  String get editorPreviewLabel => 'معاينة الصفحة بعد التقويم';

  @override
  String get editorCropHint => 'اسحب الزوايا لتطابق الصفحة';

  @override
  String get editorFilter => 'فلتر';

  @override
  String get editorAdjust => 'ضبط';

  @override
  String get editorFilterOriginal => 'الأصل';

  @override
  String get editorFilterAuto => 'تلقائي';

  @override
  String get editorFilterGrayscale => 'تدرّج رمادي';

  @override
  String get editorFilterBlackWhite => 'أبيض وأسود';

  @override
  String get editorFilterMagic => 'لون سحري';

  @override
  String get editorRemoveShadows => 'إزالة الظلال';

  @override
  String get editorBrightness => 'السطوع';

  @override
  String get editorContrast => 'التباين';

  @override
  String get editorSharpness => 'الحدّة';

  @override
  String get editorResetAdjustments => 'إعادة ضبط التعديلات';

  @override
  String get pagesTitle => 'الصفحات';

  @override
  String get pagesAdd => 'إضافة صفحة';

  @override
  String get pagesPreview => 'معاينة بالترتيب';

  @override
  String get pagesPreviewTitle => 'الترتيب النهائي';

  @override
  String get pagesOriginals => 'الصور الأصلية';

  @override
  String pagesTileOptions(int number) {
    return 'خيارات الصفحة $number';
  }

  @override
  String get pagesMoveEarlier => 'نقل للأمام';

  @override
  String get pagesMoveLater => 'نقل للخلف';

  @override
  String get pagesMoveFirst => 'نقل إلى البداية';

  @override
  String get pagesMoveLast => 'نقل إلى النهاية';

  @override
  String get pagesReplace => 'إعادة تصوير هذه الصفحة';

  @override
  String get pagesDeletePage => 'حذف الصفحة';

  @override
  String get pagesDeleted => 'تم حذف الصفحة';

  @override
  String get pagesScanDeleted => 'تم حذف المسح';

  @override
  String get pagesReplaced => 'تم استبدال الصفحة';

  @override
  String pagesMoved(int position) {
    return 'تم نقل الصفحة إلى الموضع $position';
  }

  @override
  String get pagesDragHint => 'اضغط مطولًا على صفحة واسحبها لإعادة الترتيب';

  @override
  String scannerRetake(int number) {
    return 'إعادة تصوير الصفحة $number';
  }

  @override
  String get scannerStarting => 'جارٍ فتح الكاميرا';

  @override
  String get scannerStartingNote =>
      'تُستخدم الكاميرا لمسح صفحاتك فقط. لا تغادر الصور هاتفك.';

  @override
  String get scannerDeniedTitle => 'الوصول إلى الكاميرا متوقف';

  @override
  String get scannerDeniedMessage =>
      'لمسح صفحة، اسمح لهذا التطبيق باستخدام الكاميرا. لا شيء يغادر هاتفك.';

  @override
  String get scannerAllowCamera => 'السماح بالكاميرا';

  @override
  String get scannerBlockedTitle => 'الوصول إلى الكاميرا محظور';

  @override
  String get scannerBlockedMessage =>
      'افتح إعدادات هاتفك، ثم التطبيقات، ثم هذا التطبيق، ثم الأذونات، واسمح بالكاميرا. ثم عد وحاول مرة أخرى.';

  @override
  String get scannerTryAgain => 'حاول مرة أخرى';

  @override
  String get scannerNoCameraTitle => 'لا توجد كاميرا متاحة';

  @override
  String get scannerNoCameraMessage =>
      'لا توجد في هذا الجهاز كاميرا يمكن للتطبيق استخدامها.';

  @override
  String get scannerFailedTitle => 'تعذّر تشغيل الكاميرا';

  @override
  String get scannerFailedMessage =>
      'أغلق أي تطبيق آخر يستخدم الكاميرا، ثم حاول مرة أخرى.';

  @override
  String get scannerCaptureFailed => 'تعذّر التقاط الصورة. حاول مرة أخرى.';

  @override
  String scannerTakenCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم التقاط $count صورة',
      many: 'تم التقاط $count صورة',
      few: 'تم التقاط $count صور',
      two: 'تم التقاط صورتين',
      one: 'تم التقاط صورة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get editorDone => 'تم';

  @override
  String get exportTitle => 'إنهاء المستند';

  @override
  String get exportQuestion => 'هل أنت راضٍ عن المستند؟';

  @override
  String get exportNote =>
      'لا يُحفظ شيء ولا يُرسل شيء حتى تختار إجراءً أدناه. يبقى مسحك وتعديلاتك محفوظة.';

  @override
  String get exportPagesHeading => 'الصفحات';

  @override
  String get exportChoosePages => 'اختيار الصفحات';

  @override
  String get exportChoosePagesDone => 'إنهاء الاختيار';

  @override
  String exportSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم اختيار $count صفحة',
      many: 'تم اختيار $count صفحة',
      few: 'تم اختيار $count صفحات',
      two: 'تم اختيار صفحتين',
      one: 'تم اختيار صفحة واحدة',
    );
    return '$_temp0';
  }

  @override
  String exportPageChosen(int number) {
    return 'الصفحة $number، مختارة';
  }

  @override
  String exportPageNotChosen(int number) {
    return 'الصفحة $number، غير مختارة';
  }

  @override
  String get exportPreview => 'معاينة المستند كاملًا';

  @override
  String get exportNameLabel => 'اسم الملف';

  @override
  String get exportNameHint => 'يُستخدم لملف PDF والصور واسم المستند';

  @override
  String get exportNameEmpty => 'أدخل اسمًا';

  @override
  String get exportNameTooLong => 'استخدم 100 حرف أو أقل';

  @override
  String get exportNameBadCharacters =>
      'احذف هذه الأحرف والنقطة الأخيرة: \\ / : * ? \" < > |';

  @override
  String get exportQualityLabel => 'الجودة';

  @override
  String get exportQualityHigh => 'عالية (200 نقطة في البوصة)';

  @override
  String get exportQualityStandard => 'قياسية (150 نقطة في البوصة)';

  @override
  String get exportQualityHighNote => 'الأفضل للطباعة والقراءة. حجم ملف أكبر.';

  @override
  String get exportQualityStandardNote =>
      'حجم ملف أصغر وذاكرة أقل. مناسبة للمشاركة.';

  @override
  String get exportPaperLabel => 'حجم الصفحة';

  @override
  String get exportPaperFit => 'ملاءمة الصفحة';

  @override
  String get exportPaperA4 => 'A4';

  @override
  String get exportPaperLetter => 'Letter';

  @override
  String get exportPaperFitNote => 'تحتفظ كل صفحة بشكل مسحك دون هوامش.';

  @override
  String get exportPaperA4Note => 'صفحات A4 بهامش 10 مم.';

  @override
  String get exportPaperLetterNote => 'صفحات Letter بهامش 10 مم.';

  @override
  String get exportSavePdf => 'حفظ بصيغة PDF';

  @override
  String get exportSharePdf => 'مشاركة PDF';

  @override
  String get exportImages => 'تصدير كصور';

  @override
  String exportImagesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تصدير $count صورة',
      many: 'تصدير $count صورة',
      few: 'تصدير $count صور',
      two: 'تصدير صورتين',
      one: 'تصدير صورة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get exportContinueEditing => 'متابعة التحرير';

  @override
  String exportPreparingPage(int current, int total) {
    return 'جارٍ تجهيز الصفحة $current من $total';
  }

  @override
  String get exportWritingPdf => 'جارٍ كتابة PDF…';

  @override
  String get exportPreparingImages => 'جارٍ تجهيز الصور…';

  @override
  String get exportCancelled => 'أُلغي التصدير. لم يُحفظ شيء.';

  @override
  String get exportBackBlocked => 'ألغِ التصدير أولًا.';

  @override
  String get exportSavedTitle => 'تم حفظ PDF';

  @override
  String exportSavedDetail(String name, String size) {
    return '$name.pdf، $size';
  }

  @override
  String get exportSavedNote => 'إنه في الملفات ويمكنك مواصلة تعديل مسحك.';

  @override
  String get exportSharedTitle => 'تمت مشاركة PDF';

  @override
  String exportSharedNote(String name) {
    return 'استلمت قائمة المشاركة $name.pdf.';
  }

  @override
  String get exportImagesTitle => 'تمت مشاركة الصور';

  @override
  String exportImagesNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'أُرسلت $count صورة',
      many: 'أُرسلت $count صورة',
      few: 'أُرسلت $count صور',
      two: 'أُرسلت صورتان',
      one: 'أُرسلت صورة واحدة',
    );
    return '$_temp0 إلى قائمة المشاركة.';
  }

  @override
  String get exportShare => 'مشاركة';

  @override
  String get exportSaveCopy => 'حفظ نسخة على الهاتف';

  @override
  String get exportCopySaved => 'تم حفظ النسخة على هاتفك.';

  @override
  String get exportCopyFailed => 'تعذّر حفظ النسخة.';

  @override
  String exportReturn(String app) {
    return 'العودة إلى $app';
  }

  @override
  String get exportAnother => 'العودة إلى الخيارات';

  @override
  String get exportErrorTitle => 'لم يكتمل التصدير';

  @override
  String get exportErrorNoSpace =>
      'امتلأت مساحة التخزين في هاتفك. أخلِ بعض المساحة وحاول مجددًا.';

  @override
  String get exportErrorPage =>
      'تعذّر تجهيز إحدى الصفحات. حاول مجددًا؛ لم يتغير مسحك.';

  @override
  String get exportErrorWrite => 'تعذّرت كتابة الملف. حاول مجددًا.';

  @override
  String get exportErrorShare => 'تعذّر فتح قائمة المشاركة. حاول مجددًا.';

  @override
  String get exportErrorNoPages => 'لا توجد صفحات للتصدير.';

  @override
  String get exportErrorUnknown => 'حدث خطأ ما. حاول مجددًا.';

  @override
  String get exportRetry => 'إعادة المحاولة';

  @override
  String get exportDismiss => 'إغلاق';

  @override
  String get exportPagesAll => 'كل الصفحات';

  @override
  String get viewerOpening => 'جارٍ الفتح…';

  @override
  String get viewerGoToPage => 'الانتقال إلى صفحة';

  @override
  String get viewerPageNumberLabel => 'رقم الصفحة';

  @override
  String viewerPageNumberInvalid(int total) {
    return 'أدخل صفحة من 1 إلى $total';
  }

  @override
  String get viewerGo => 'انتقال';

  @override
  String get viewerPasswordTitle => 'هذا الملف محمي';

  @override
  String viewerPasswordNote(String title) {
    return 'أدخل كلمة المرور لفتح $title. تُستخدم فقط لفتح الملف ولا تُحفظ.';
  }

  @override
  String get viewerPasswordLabel => 'كلمة المرور';

  @override
  String get viewerPasswordWrong => 'لم تنجح كلمة المرور هذه. حاول مجددًا.';

  @override
  String get viewerPasswordOpen => 'فتح';

  @override
  String get viewerFailedTitle => 'تعذّر فتح هذا الملف';

  @override
  String get viewerFailedDamaged => 'الملف تالف أو ليس بصيغة PDF.';

  @override
  String get viewerFailedUnreadable => 'تعذّرت قراءة الملف. ربما نُقل أو حُذف.';

  @override
  String get viewerRetry => 'إعادة المحاولة';

  @override
  String get filesActionViewPdf => 'عرض PDF';

  @override
  String get exportOpenFile => 'فتح الملف';

  @override
  String get mergeTitle => 'دمج ملفات PDF';

  @override
  String get mergeEmptyTitle => 'اختر ملفات PDF للدمج';

  @override
  String get mergeEmptyBody =>
      'اختر ملفَّي PDF أو أكثر. تُدمج بالترتيب الذي تحدده، ولا تتغير الملفات الأصلية.';

  @override
  String get mergeAdd => 'إضافة ملفات PDF';

  @override
  String mergeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ملف',
      many: '$count ملفًا',
      few: '$count ملفات',
      two: 'ملفان',
      one: 'ملف واحد',
    );
    return '$_temp0';
  }

  @override
  String mergeSummary(String files, String size) {
    return '$files · نحو $size';
  }

  @override
  String get mergeNameLabel => 'اسم ملف PDF المدمج';

  @override
  String get mergeAction => 'دمج';

  @override
  String get mergeNeedTwo => 'أضف ملفَّي PDF على الأقل للدمج.';

  @override
  String mergeLimit(int count) {
    return 'يمكنك دمج $count ملفًا كحد أقصى في المرة الواحدة.';
  }

  @override
  String mergeMoveUp(String name) {
    return 'نقل $name لأعلى';
  }

  @override
  String mergeMoveDown(String name) {
    return 'نقل $name لأسفل';
  }

  @override
  String mergeRemove(String name) {
    return 'إزالة $name من القائمة';
  }

  @override
  String mergeDragHandle(String name) {
    return 'اسحب لنقل $name';
  }

  @override
  String mergePosition(int position, int total) {
    return 'الترتيب $position من $total';
  }

  @override
  String get mergePickerTitle => 'اختيار ملفات PDF';

  @override
  String mergePickerAdd(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'إضافة $count ملف',
      many: 'إضافة $count ملفًا',
      few: 'إضافة $count ملفات',
      two: 'إضافة ملفين',
      one: 'إضافة ملف واحد',
    );
    return '$_temp0';
  }

  @override
  String get mergePickerEmpty => 'لا توجد ملفات PDF أخرى في مكتبتك لإضافتها.';

  @override
  String mergePickerRoom(int count) {
    return 'المتاح للإضافة: $count.';
  }

  @override
  String mergeOpening(int done, int total) {
    return 'فتح الملف $done من $total';
  }

  @override
  String get mergeAssembling => 'جارٍ تجميع الصفحات…';

  @override
  String get mergeWriting => 'جارٍ كتابة ملف PDF المدمج';

  @override
  String get mergeDoneTitle => 'تم دمج الملفات';

  @override
  String mergeDoneDetail(int pages, String files, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      pages,
      locale: localeName,
      other: '$pages صفحة',
      many: '$pages صفحة',
      few: '$pages صفحات',
      two: 'صفحتان',
      one: 'صفحة واحدة',
    );
    return '$_temp0 من $files، $size';
  }

  @override
  String get mergeDoneNote =>
      'لم تتغير الملفات الأصلية. ملف PDF المدمج في «الملفات».';

  @override
  String get mergeOpenFile => 'فتح الملف';

  @override
  String get mergeDone => 'تم';

  @override
  String get mergeErrorTitle => 'تعذّر الدمج';

  @override
  String mergeErrorCount(int max) {
    return 'اختر من 2 إلى $max ملف PDF.';
  }

  @override
  String mergeErrorMissing(String name) {
    return 'الملف $name لم يعد في مكتبتك.';
  }

  @override
  String get mergeErrorMissingGeneric => 'أحد الملفات لم يعد في مكتبتك.';

  @override
  String mergeErrorUnreadable(String name) {
    return 'تعذّرت قراءة $name. قد يكون تالفًا.';
  }

  @override
  String get mergeErrorUnreadableGeneric =>
      'تعذّرت قراءة أحد الملفات. قد يكون تالفًا.';

  @override
  String get mergeErrorKind => 'يمكن دمج ملفات PDF فقط.';

  @override
  String get mergeErrorPassword => 'الملف المحمي يحتاج إلى كلمة المرور.';

  @override
  String get mergeErrorChanged =>
      'تغيّر أحد الملفات أثناء الدمج. حاول مرة أخرى.';

  @override
  String get mergeErrorInvalid =>
      'لم ينجح الملف المدمج في الفحص، لذلك لم يُحفظ شيء.';

  @override
  String get mergeErrorNoSpace => 'امتلأت مساحة الهاتف. لم يُحفظ شيء.';

  @override
  String mergeErrorSpace(String needed, String available) {
    return 'المساحة الحرة لا تكفي: يلزم نحو $needed والمتاح $available. حرّر مساحة أو اختر ملفات أقل.';
  }

  @override
  String mergeErrorMemory(String needed, String available) {
    return 'الذاكرة لا تكفي لهذه الملفات: يلزم نحو $needed والمتاح $available. أغلق تطبيقات أخرى أو اختر ملفات أقل أو أصغر.';
  }

  @override
  String get mergeErrorResources =>
      'تعذّر فحص المساحة الحرة والذاكرة في الهاتف، لذلك لم يبدأ الدمج.';

  @override
  String get mergeErrorUnknown => 'فشل الدمج. لم يُحفظ شيء.';

  @override
  String get mergeCancelled => 'أُلغي الدمج. لم يُحفظ شيء.';

  @override
  String get mergeUnprotectedTitle => 'الملف المدمج لن يكون محميًا';

  @override
  String get mergeUnprotectedBody =>
      'أحد هذه الملفات على الأقل محمي بكلمة مرور. سيُحفظ الملف المدمج بلا كلمة مرور. تبقى الملفات الأصلية محمية.';

  @override
  String get mergeUnprotectedContinue => 'دمج بلا حماية';

  @override
  String get mergeFilesAction => 'دمج';

  @override
  String get mergeChecking => 'جارٍ فحص الملف المدمج';

  @override
  String get mergeBackBlocked => 'ألغِ الدمج أولًا.';

  @override
  String get splitTitle => 'تقسيم ملف PDF';

  @override
  String get splitPickerTitle => 'اختر ملف PDF للتقسيم';

  @override
  String splitSourcePages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count صفحة',
      many: '$count صفحة',
      few: '$count صفحات',
      two: 'صفحتان',
      one: 'صفحة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get splitSourceProtected => 'محمي: تُحصى الصفحات عند فتح الملف.';

  @override
  String get splitLoading => 'جارٍ عدّ الصفحات…';

  @override
  String get splitLoadFailed => 'تعذّرت قراءة هذا الملف. قد يكون تالفًا.';

  @override
  String get splitModeRanges => 'نطاقات';

  @override
  String get splitModeEvery => 'كل صفحة';

  @override
  String get splitRangesLabel => 'صفحات كل ملف';

  @override
  String get splitRangesHint => 'مثلًا 1-3، 5، 8-12';

  @override
  String get splitRangesHelp => 'كل نطاق يصبح ملف PDF مستقلًا.';

  @override
  String get splitEveryHelp => 'كل صفحة تصبح ملف PDF مستقلًا.';

  @override
  String splitCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ستُنشأ $count ملف',
      many: 'ستُنشأ $count ملفًا',
      few: 'ستُنشأ $count ملفات',
      two: 'سيُنشأ ملفان',
      one: 'سيُنشأ ملف واحد',
    );
    return '$_temp0';
  }

  @override
  String get splitCountUnknown => 'يُعرف عدد الملفات عند فتح الملف.';

  @override
  String get splitNameLabel => 'اسم الملفات الجديدة';

  @override
  String get splitAction => 'تقسيم';

  @override
  String get splitNeedRanges => 'اكتب صفحات كل ملف.';

  @override
  String get splitProblemEmptyItem => 'يوجد نطاق فارغ. احذف الفاصلة الزائدة.';

  @override
  String splitProblemInvalid(String text) {
    return '\"$text\" ليست صفحة ولا نطاق صفحات.';
  }

  @override
  String splitProblemZero(String text) {
    return '\"$text\": أول صفحة هي 1.';
  }

  @override
  String splitProblemReversed(String text) {
    return '\"$text\" مكتوب بالعكس. اكتبه من الصفحة الأصغر إلى الأكبر.';
  }

  @override
  String splitProblemOutOfRange(String text, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count صفحة فقط',
      many: '$count صفحة فقط',
      few: '$count صفحات فقط',
      two: 'صفحتان فقط',
      one: 'صفحة واحدة فقط',
    );
    return '\"$text\": الملف فيه $_temp0.';
  }

  @override
  String splitProblemDuplicate(String first) {
    return '$first مكتوب مرتين.';
  }

  @override
  String splitProblemOverlap(String first, String second) {
    return '$first و$second يشتركان في صفحات. لا يجوز تداخل النطاقات.';
  }

  @override
  String splitTooManyRanges(int count, int max) {
    return 'سيُنتج ذلك $count ملفًا؛ والحد الأقصى $max ملف في المرة الواحدة.';
  }

  @override
  String splitTooManyPages(int count, int max) {
    return 'في هذا الملف $count صفحة. وضع كل صفحة ينتج $max ملف كحد أقصى؛ استخدم النطاقات بدلًا منه.';
  }

  @override
  String splitErrorSpace(String needed, String available) {
    return 'المساحة الحرة لا تكفي: يلزم نحو $needed والمتاح $available. حرّر مساحة وحاول مرة أخرى.';
  }

  @override
  String splitErrorMemory(String needed, String available) {
    return 'الذاكرة لا تكفي لهذا الملف: يلزم نحو $needed والمتاح $available. أغلق تطبيقات أخرى وحاول مرة أخرى.';
  }

  @override
  String get splitErrorResources =>
      'تعذّر فحص المساحة الحرة والذاكرة في الهاتف، لذلك لم يبدأ التقسيم.';

  @override
  String get splitOpening => 'جارٍ فتح الملف';

  @override
  String splitMaking(int done, int total) {
    return 'إنشاء الملف $done من $total';
  }

  @override
  String get splitSaving => 'جارٍ حفظ الملفات الجديدة';

  @override
  String get splitDoneTitle => 'تم تقسيم الملف';

  @override
  String splitDoneDetail(String files, String size) {
    return '$files، $size';
  }

  @override
  String get splitDoneNote =>
      'لم يتغير الملف الأصلي. الملفات الجديدة في «الملفات».';

  @override
  String splitDeleteAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'حذف الملفات الجديدة ($count)',
      many: 'حذف الملفات الجديدة ($count)',
      few: 'حذف الملفات الجديدة ($count)',
      two: 'حذف الملفين الجديدين',
      one: 'حذف الملف الجديد',
    );
    return '$_temp0';
  }

  @override
  String splitDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'نُقلت $count ملف جديد إلى سلة المحذوفات.',
      many: 'نُقلت $count ملفًا جديدًا إلى سلة المحذوفات.',
      few: 'نُقلت $count ملفات جديدة إلى سلة المحذوفات.',
      two: 'نُقل الملفان الجديدان إلى سلة المحذوفات.',
      one: 'نُقل الملف الجديد إلى سلة المحذوفات.',
    );
    return '$_temp0';
  }

  @override
  String get splitUndo => 'تراجع';

  @override
  String get splitErrorTitle => 'تعذّر التقسيم';

  @override
  String splitErrorUnreadable(String name) {
    return 'تعذّرت قراءة $name. قد يكون تالفًا.';
  }

  @override
  String get splitErrorUnreadableGeneric =>
      'تعذّرت قراءة الملف. قد يكون تالفًا.';

  @override
  String get splitErrorMissing => 'الملف لم يعد في مكتبتك.';

  @override
  String get splitErrorPassword => 'الملف المحمي يحتاج إلى كلمة المرور.';

  @override
  String get splitErrorChanged => 'تغيّر الملف أثناء التقسيم. حاول مرة أخرى.';

  @override
  String get splitErrorInvalid =>
      'لم ينجح أحد الملفات الجديدة في الفحص، لذلك لم يُحفظ شيء.';

  @override
  String get splitErrorNoSpace => 'امتلأت مساحة الهاتف. لم يُحفظ شيء.';

  @override
  String splitErrorPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count صفحة فقط',
      many: '$count صفحة فقط',
      few: '$count صفحات فقط',
      two: 'صفحتان فقط',
      one: 'صفحة واحدة فقط',
    );
    return 'في الملف $_temp0. راجع النطاقات.';
  }

  @override
  String splitErrorTooMany(int needed, int available) {
    return 'سيُنتج ذلك $needed ملفًا؛ والحد الأقصى في المرة الواحدة $available.';
  }

  @override
  String get splitErrorUnknown => 'فشل التقسيم. لم يُحفظ شيء.';

  @override
  String get splitCancelled => 'أُلغي التقسيم. لم يُحفظ شيء.';

  @override
  String get splitBackBlocked => 'ألغِ التقسيم أولًا.';

  @override
  String get splitUnprotectedTitle => 'الملفات الجديدة لن تكون محمية';

  @override
  String get splitUnprotectedBody =>
      'هذا الملف محمي بكلمة مرور. ستُحفظ الملفات الجديدة بلا كلمة مرور. يبقى الملف الأصلي محمياً.';

  @override
  String get splitUnprotectedContinue => 'تقسيم بلا حماية';

  @override
  String get splitLargeTitle => 'الملفات الجديدة ستكون أكبر بكثير';

  @override
  String splitLargeBody(String size, String source) {
    return 'تشترك الصفحات في أجزاء كبيرة من الملف، وكل ملف جديد يحمل نسخته الخاصة. ستشغل الملفات الجديدة نحو $size معًا مقابل $source للأصل. هل تتابع؟';
  }

  @override
  String get splitLargeContinue => 'متابعة';

  @override
  String get splitFilesAction => 'تقسيم';

  @override
  String get splitChange => 'تغيير الملف';

  @override
  String get splitChoose => 'اختيار ملف PDF';

  @override
  String get splitEmptyBody =>
      'اختر ملف PDF، ثم حدّد أي الصفحات تصبح ملفات منفصلة.';

  @override
  String splitFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ملف',
      many: '$count ملفًا',
      few: '$count ملفات',
      two: 'ملفان',
      one: 'ملف واحد',
    );
    return '$_temp0';
  }

  @override
  String get rotateTitle => 'تدوير الصفحات';

  @override
  String get rotatePickerTitle => 'اختر ملف PDF للتدوير';

  @override
  String get rotateEmptyBody => 'اختر ملف PDF، ثم أدِر الصفحات المقلوبة.';

  @override
  String get rotateChoose => 'اختيار ملف PDF';

  @override
  String get rotateChange => 'تغيير الملف';

  @override
  String get rotateOpening => 'جارٍ فتح الملف…';

  @override
  String get rotateOpenFailed => 'تعذّر فتح هذا الملف. قد يكون تالفًا.';

  @override
  String get rotatePasswordNeeded =>
      'الملف المحمي يحتاج إلى كلمة المرور قبل عرض صفحاته.';

  @override
  String get rotateEnterPassword => 'أدخل كلمة المرور';

  @override
  String rotateSourceDetail(String pages, String size) {
    return '$pages، $size';
  }

  @override
  String rotatePageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count صفحة',
      many: '$count صفحة',
      few: '$count صفحات',
      two: 'صفحتان',
      one: 'صفحة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get rotateHint =>
      'المس الصفحات لتحديدها ثم أدِرها. لا يتغيّر شيء حتى تضغط «تدوير».';

  @override
  String rotateSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count صفحة محددة',
      many: '$count صفحة محددة',
      few: '$count صفحات محددة',
      two: 'صفحتان محددتان',
      one: 'صفحة واحدة محددة',
      zero: 'لا توجد صفحة محددة',
    );
    return '$_temp0';
  }

  @override
  String get rotateSelectAll => 'تحديد الكل';

  @override
  String get rotateClearSelection => 'إلغاء التحديد';

  @override
  String get rotateLeft => 'تدوير لليسار';

  @override
  String get rotateRight => 'تدوير لليمين';

  @override
  String get rotateUndo => 'تراجع';

  @override
  String get rotateRedo => 'إعادة';

  @override
  String get rotateReset => 'إعادة الضبط';

  @override
  String rotatePageTile(int number) {
    return 'الصفحة $number';
  }

  @override
  String rotatePageTurned(int number, int value) {
    return 'الصفحة $number، مدوّرة $value درجة مع عقارب الساعة';
  }

  @override
  String rotateTurnPage(int number) {
    return 'تدوير الصفحة $number لليمين';
  }

  @override
  String rotateChangedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ستُدار $count صفحة',
      many: 'ستُدار $count صفحة',
      few: 'ستُدار $count صفحات',
      two: 'ستُدار صفحتان',
      one: 'ستُدار صفحة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get rotateNoChange => 'أدِر صفحة واحدة على الأقل.';

  @override
  String get rotateChecking => 'جارٍ فحص الملف…';

  @override
  String get rotateNameLabel => 'اسم الملف الجديد';

  @override
  String get rotateAction => 'تدوير';

  @override
  String get rotateSignedNote =>
      'هذا الملف موقّع رقميًا. لن يكون الملف الجديد هو المستند الموقّع.';

  @override
  String get rotateSignedTitle => 'هذا الملف موقّع رقميًا';

  @override
  String get rotateSignedBody =>
      'تدوير الصفحات يغيّر المستند. الملف الجديد ليس المستند الموقّع، ولا يجوز الاعتماد على توقيعه بوصفه صالحًا. الملف الأصلي لا يتغيّر ويحتفظ بتوقيعه.';

  @override
  String get rotateSignedContinue => 'إنشاء نسخة جديدة';

  @override
  String get rotateTurning => 'جارٍ تدوير الصفحات…';

  @override
  String get rotateWriting => 'جارٍ كتابة الملف الجديد';

  @override
  String get rotateCheckingResult => 'جارٍ فحص الملف الجديد';

  @override
  String get rotateSaving => 'جارٍ حفظ الملف الجديد';

  @override
  String get rotateDoneTitle => 'تم تدوير الصفحات';

  @override
  String rotateDoneDetail(int current, int total) {
    return 'الصفحات المدوَّرة: $current من $total';
  }

  @override
  String get rotateDoneNote =>
      'لم يتغير الملف الأصلي. الملف الجديد في «الملفات».';

  @override
  String get rotateDoneSigned =>
      'يحتفظ الملف الأصلي بتوقيعه. ولا ينطبق هذا التوقيع على الملف الجديد.';

  @override
  String get rotateDeleteNew => 'حذف الملف الجديد';

  @override
  String get rotateDeleted => 'نُقل الملف الجديد إلى سلة المحذوفات.';

  @override
  String get rotateErrorTitle => 'تعذّر التدوير';

  @override
  String rotateErrorSpace(String needed, String available) {
    return 'المساحة الحرة لا تكفي: يلزم نحو $needed والمتاح $available. حرّر مساحة وحاول مرة أخرى.';
  }

  @override
  String rotateErrorMemory(String needed, String available) {
    return 'الذاكرة لا تكفي لهذا الملف: يلزم نحو $needed والمتاح $available. أغلق تطبيقات أخرى وحاول مرة أخرى.';
  }

  @override
  String get rotateErrorResources =>
      'تعذّر فحص المساحة الحرة والذاكرة في الهاتف، لذلك لم يبدأ التدوير.';

  @override
  String rotateErrorUnreadable(String name) {
    return 'تعذّرت قراءة $name. قد يكون تالفًا.';
  }

  @override
  String get rotateErrorUnreadableGeneric =>
      'تعذّرت قراءة الملف. قد يكون تالفًا.';

  @override
  String get rotateErrorMissing => 'الملف لم يعد في مكتبتك.';

  @override
  String get rotateErrorPassword => 'الملف المحمي يحتاج إلى كلمة المرور.';

  @override
  String get rotateErrorChanged =>
      'الملف ليس الذي عُرض (تغيّر أو صفحاته مختلفة). افتحه من جديد.';

  @override
  String get rotateErrorInvalid =>
      'لم ينجح الملف الجديد في الفحص (صفحاته أو إشاراته المرجعية أو حمايته ليست كما يجب)، لذلك لم يُحفظ شيء.';

  @override
  String get rotateErrorNoSpace => 'امتلأت مساحة الهاتف. لم يُحفظ شيء.';

  @override
  String get rotateErrorUnknown => 'فشل التدوير. لم يُحفظ شيء.';

  @override
  String get rotateCancelled => 'أُلغي التدوير. لم يُحفظ شيء.';

  @override
  String get rotateBackBlocked => 'ألغِ التدوير أولًا.';

  @override
  String get rotateFilesAction => 'تدوير الصفحات';

  @override
  String get toolsRowRotate => 'تدوير الصفحات';

  @override
  String get reorderTitle => 'ترتيب الصفحات';

  @override
  String get reorderPickerTitle => 'اختر ملف PDF لترتيب صفحاته';

  @override
  String get reorderHint =>
      'اسحب الصفحة من مقبضها أو استخدم الأسهم لنقلها. لا يتغير شيء حتى تضغط حفظ الترتيب.';

  @override
  String get reorderAction => 'حفظ الترتيب';

  @override
  String reorderDragHandle(int number) {
    return 'اسحب الصفحة $number';
  }

  @override
  String reorderMoveUp(int number) {
    return 'انقل الصفحة $number إلى الأعلى';
  }

  @override
  String reorderMoveDown(int number) {
    return 'انقل الصفحة $number إلى الأسفل';
  }

  @override
  String reorderPosition(int current, int total) {
    return 'المكان $current من $total';
  }

  @override
  String reorderChangedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'انتقلت $count صفحة من أماكنها',
      many: 'انتقلت $count صفحة من أماكنها',
      few: 'انتقلت $count صفحات من أماكنها',
      two: 'انتقلت صفحتان من مكانهما',
      one: 'انتقلت صفحة واحدة من مكانها',
    );
    return '$_temp0';
  }

  @override
  String get reorderNoChange => 'انقل صفحة واحدة على الأقل.';

  @override
  String get reorderSignedBody =>
      'تغيير ترتيب الصفحات يغيّر المستند. الملف الجديد ليس المستند الموقّع، ولا يجوز الاعتماد على توقيعه بوصفه صالحًا. الملف الأصلي لا يتغير ويحتفظ بتوقيعه.';

  @override
  String get reorderMoving => 'جارٍ ترتيب الصفحات…';

  @override
  String get reorderDoneTitle => 'تم ترتيب الصفحات';

  @override
  String reorderDoneDetail(int current, int total) {
    return 'الصفحات التي تغيّر مكانها: $current من $total';
  }

  @override
  String get reorderErrorTitle => 'تعذّر الترتيب';

  @override
  String get reorderErrorResources =>
      'تعذّر فحص المساحة الحرة والذاكرة في الهاتف، فلم يبدأ الترتيب.';

  @override
  String get reorderErrorInvalid =>
      'لم ينجح الملف الجديد في الفحص (صفحاته أو ترتيبها أو إشاراته المرجعية أو حمايته ليست كما يجب)، فلم يُحفظ شيء.';

  @override
  String get reorderErrorUnknown => 'فشل الترتيب. لم يُحفظ شيء.';

  @override
  String get reorderCancelled => 'أُلغي الترتيب. لم يُحفظ شيء.';

  @override
  String get reorderBackBlocked => 'ألغِ الترتيب أولًا.';

  @override
  String get reorderFilesAction => 'ترتيب الصفحات';

  @override
  String get toolsRowReorder => 'ترتيب الصفحات';

  @override
  String get reorderProtected =>
      'هذا الملف محمي. لا يستطيع الملف الجديد الاحتفاظ بحماية كلمة المرور، ولا يزيلها التطبيق دون إعلامك، لذلك لا يمكن ترتيب صفحاته.';

  @override
  String get reorderLosesNote =>
      'يحتفظ الملف الجديد بالصفحات ومحتواها، ولا يحتفظ بالإشارات المرجعية وعناوين الصفحات وحقول النماذج في الأصل.';

  @override
  String get extractTitle => 'استخراج الصفحات أو حذفها';

  @override
  String get extractPickerTitle => 'اختر ملف PDF';

  @override
  String get extractModeExtract => 'استخراج';

  @override
  String get extractModeDelete => 'حذف';

  @override
  String get extractHintExtract =>
      'المس الصفحات التي تريدها في الملف الجديد. لا يتغير شيء حتى تضغط إنشاء ملف جديد.';

  @override
  String get extractHintDelete =>
      'المس الصفحات التي تريد حذفها من الملف الجديد. لا يتغير شيء حتى تضغط إنشاء ملف جديد.';

  @override
  String extractSummary(int current, int total) {
    return 'سيكون في الملف الجديد $current من $total صفحة';
  }

  @override
  String get extractNeedExtract => 'اختر صفحة واحدة على الأقل لاستخراجها.';

  @override
  String get extractNeedDelete => 'اختر صفحة واحدة على الأقل لحذفها.';

  @override
  String get extractAllExtract =>
      'جميع الصفحات محددة. استخراجها كلها يعني نسخ الملف فقط.';

  @override
  String get extractAllDelete =>
      'جميع الصفحات محددة. يجب أن يبقى في الملف صفحة واحدة على الأقل.';

  @override
  String get extractAction => 'إنشاء ملف جديد';

  @override
  String get extractLosesNote =>
      'يحتفظ الملف الجديد بالصفحات ومحتواها وروابط الويب والملاحظات. لا يحتفظ بالإشارات المرجعية، ولا بالروابط إلى الصفحات، ولا بعناوين الصفحات، ولا بحقول النماذج، ولا بالعنوان والمؤلف، ولا بوسوم إمكانية الوصول في الأصل.';

  @override
  String get extractSignedBody =>
      'صنع ملف جديد من بعض الصفحات يغيّر المستند. الملف الجديد ليس المستند الموقّع، ولا يجوز الاعتماد على توقيعه بوصفه صالحًا. الملف الأصلي لا يتغير ويحتفظ بتوقيعه.';

  @override
  String get extractProtected =>
      'هذا الملف محمي. لا يستطيع الملف الجديد الاحتفاظ بحماية كلمة المرور، ولا يزيلها التطبيق دون إعلامك، لذلك لا يمكن استخراج صفحاته ولا حذفها.';

  @override
  String get extractWorking => 'جارٍ إنشاء الملف الجديد…';

  @override
  String get extractDoneTitle => 'تم إنشاء الملف الجديد';

  @override
  String extractDoneDetail(int current, int total) {
    return 'الصفحات في الملف الجديد: $current من $total';
  }

  @override
  String get extractErrorTitle => 'تعذّر إنشاء الملف الجديد';

  @override
  String get extractErrorResources =>
      'تعذّر فحص المساحة الحرة والذاكرة في الهاتف، فلم يُنشأ شيء.';

  @override
  String get extractErrorInvalid =>
      'لم ينجح الملف الجديد في الفحص (صفحاته أو ترتيبها أو حجمها أو نصها ليست كما يجب)، فلم يُحفظ شيء.';

  @override
  String get extractErrorUnknown => 'تعذّر إنشاء الملف الجديد. لم يُحفظ شيء.';

  @override
  String get extractCancelled => 'أُلغي الإجراء. لم يُحفظ شيء.';

  @override
  String get extractBackBlocked => 'ألغِ إنشاء الملف الجديد أولًا.';

  @override
  String get extractFilesAction => 'استخراج الصفحات أو حذفها';

  @override
  String get compressPickerTitle => 'اختر ملف PDF لضغطه';

  @override
  String get compressHint =>
      'اختر مقدار تصغير الصور في الملف. الملف الجديد نسخة، وهذا الملف لا يتغير.';

  @override
  String get compressLevelLight => 'خفيف';

  @override
  String get compressLevelBalanced => 'متوازن';

  @override
  String get compressLevelStrong => 'قوي';

  @override
  String compressLevelDetail(int value, int number) {
    return 'الصور حتى $value نقطة في البوصة، وجودة الصورة $number';
  }

  @override
  String get compressAction => 'ضغط';

  @override
  String get compressNote =>
      'تصغَّر الصور فقط. يبقى النص والرسومات والإشارات المرجعية والروابط وعناوين الصفحات والنماذج وبيانات الملف كما هي. يصغر الملف الممسوح كثيرًا، أما الملف الذي لا فيه صور كبيرة فقد لا يصغر، وعندها لا يُنشأ ملف جديد.';

  @override
  String get compressSignedBody =>
      'يعيد الضغط كتابة الملف كله. الملف الجديد ليس المستند الموقّع، ولا يجوز الاعتماد على توقيعه بوصفه صالحًا. الملف الأصلي لا يتغير ويحتفظ بتوقيعه.';

  @override
  String get compressProtected =>
      'هذا الملف محمي. لم يُجرَّب الضغط على الملفات المحمية، ولا يزيل التطبيق الحماية دون إعلامك، لذلك لا يمكن ضغطه.';

  @override
  String get compressWorking => 'جارٍ تصغير الصور…';

  @override
  String get compressDoneTitle => 'تم ضغط الملف';

  @override
  String compressDoneSizes(String first, String second) {
    return 'قبل: $first · بعد: $second';
  }

  @override
  String compressDoneSaved(int value) {
    return 'تم توفير $value%';
  }

  @override
  String get compressErrorTitle => 'تعذّر الضغط';

  @override
  String compressErrorTooLarge(String needed, String available) {
    return 'حجم هذا الملف ($needed) أكبر من أكبر ملف تقبله هذه الأداة على هذا الهاتف ($available).';
  }

  @override
  String get compressErrorNothing =>
      'تعذّر تصغير هذا الملف تصغيرًا ملحوظًا (لا فيه صور كبيرة أو أن صوره صغيرة أصلًا)، فلم يُنشأ ملف جديد.';

  @override
  String get compressErrorInvalid =>
      'لم ينجح الملف الجديد في الفحص (صفحاته أو نصه أو حجمه أو إشاراته المرجعية ليست كما يجب)، فلم يُحفظ شيء.';

  @override
  String get compressErrorResources =>
      'تعذّر فحص المساحة الحرة والذاكرة في الهاتف، فلم يبدأ الضغط.';

  @override
  String get compressErrorUnknown => 'فشل الضغط. لم يُحفظ شيء.';

  @override
  String get compressCancelled => 'أُلغي الضغط. لم يُحفظ شيء.';

  @override
  String get compressBackBlocked => 'ألغِ الضغط أولًا.';

  @override
  String get ocrActionExtractText => 'استخراج النص';

  @override
  String get ocrSetupMessage =>
      'يقرأ النص الموجود في صفحات هذا المستند. كل شيء يتم على هذا الهاتف ولا يُرسل أي شيء إلى أي مكان.';

  @override
  String get ocrLanguagesLabel => 'لغات المستند';

  @override
  String get ocrArabicBeta =>
      'قراءة العربية تجريبية. تحقق من الأرقام والأسماء والتواريخ قبل الاعتماد عليها.';

  @override
  String get ocrReadButton => 'قراءة النص';

  @override
  String get ocrReadAgain => 'إعادة القراءة';

  @override
  String ocrReadingPage(int current, int total) {
    return 'قراءة الصفحة $current من $total';
  }

  @override
  String get ocrPreparing => 'جارٍ التحضير…';

  @override
  String get ocrStopping => 'جارٍ الإيقاف…';

  @override
  String get ocrKeepOpenNote =>
      'أبقِ التطبيق مفتوحًا أثناء القراءة. تبقى الشاشة مضاءة. عند الإيقاف لا يُحفظ شيء.';

  @override
  String ocrPageOfTotal(int position, int total) {
    return 'الصفحة $position من $total';
  }

  @override
  String ocrPage(int number) {
    return 'الصفحة $number';
  }

  @override
  String get ocrPreviousPage => 'الصفحة السابقة';

  @override
  String get ocrNextPage => 'الصفحة التالية';

  @override
  String get ocrNoTextOnPage => 'لم يُعثر على نص في هذه الصفحة.';

  @override
  String get ocrFindHint => 'بحث في النص';

  @override
  String get ocrFindClear => 'مسح';

  @override
  String ocrFindCount(int position, int count) {
    return '$position من $count';
  }

  @override
  String get ocrFindNone => 'لا توجد نتائج';

  @override
  String get ocrFindNext => 'النتيجة التالية';

  @override
  String get ocrFindPrevious => 'النتيجة السابقة';

  @override
  String get ocrCopyPage => 'نسخ هذه الصفحة';

  @override
  String get ocrCopyAll => 'نسخ كل النص';

  @override
  String get ocrCopied => 'تم نسخ النص';

  @override
  String get ocrShareText => 'مشاركة كملف نصي';

  @override
  String get ocrOpenDocument => 'فتح المستند';

  @override
  String get ocrErrorEngine => 'تعذّرت قراءة النص. حاول مرة أخرى.';

  @override
  String get ocrErrorUnsupported =>
      'لا يمكن قراءة النص من هذا النوع من المستندات.';

  @override
  String get ocrErrorPassword =>
      'ملف PDF هذا محمي بكلمة مرور، لذلك لا يمكن قراءة نصه.';

  @override
  String get ocrErrorUnreadable => 'تعذّر فتح الملف.';

  @override
  String get ocrErrorFiles => 'تعذّر فتح النص.';

  @override
  String get filesOpenTrash => 'المحذوفات';

  @override
  String get trashTitle => 'المحذوفات';

  @override
  String trashNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم',
      many: '$count يوماً',
      few: '$count أيام',
      two: 'يومين',
      one: 'يوماً واحداً',
    );
    return 'تبقى المستندات المحذوفة هنا $_temp0 ثم تُحذف نهائياً.';
  }

  @override
  String get trashEmptyTitle => 'المحذوفات فارغة';

  @override
  String trashEmptyMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم',
      many: '$count يوماً',
      few: '$count أيام',
      two: 'يومين',
      one: 'يوماً واحداً',
    );
    return 'تنتظر المستندات التي تحذفها هنا $_temp0 قبل حذفها نهائياً.';
  }

  @override
  String get trashRestore => 'استعادة';

  @override
  String get trashDeleteForever => 'حذف نهائي';

  @override
  String get trashEmptyAction => 'إفراغ المحذوفات';

  @override
  String get trashDeleteTitle => 'حذف نهائي؟';

  @override
  String trashDeleteMessage(String name) {
    return 'سيُحذف «$name» وملفاته نهائياً. لا يمكن التراجع عن هذا.';
  }

  @override
  String get trashEmptyConfirmTitle => 'إفراغ المحذوفات؟';

  @override
  String trashEmptyConfirmMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مستند',
      many: '$count مستنداً',
      few: '$count مستندات',
      two: 'مستندان',
      one: 'مستند واحد',
    );
    return 'سيُحذف $_temp0 نهائياً. لا يمكن التراجع عن هذا.';
  }

  @override
  String trashRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تمت استعادة $count مستند',
      many: 'تمت استعادة $count مستنداً',
      few: 'تمت استعادة $count مستندات',
      two: 'تمت استعادة المستندين',
      one: 'تمت استعادة المستند',
    );
    return '$_temp0';
  }

  @override
  String trashDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'حُذف $count مستند نهائياً',
      many: 'حُذف $count مستنداً نهائياً',
      few: 'حُذفت $count مستندات نهائياً',
      two: 'حُذف مستندان نهائياً',
      one: 'حُذف نهائياً',
      zero: 'لم يُحذف شيء',
    );
    return '$_temp0';
  }

  @override
  String get trashPartial => 'تعذّر حذف بعض المستندات، وما زالت في المحذوفات.';

  @override
  String trashDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'بقي $count يوم',
      many: 'بقي $count يوماً',
      few: 'بقيت $count أيام',
      two: 'بقي يومان',
      one: 'بقي يوم واحد',
      zero: 'يُحذف اليوم',
    );
    return '$_temp0';
  }

  @override
  String get ocrPickerTitle => 'اختر مستنداً لقراءة نصه';

  @override
  String get ocrPickerEmpty =>
      'لا توجد مستندات لقراءة نصها بعد. استورد ملف PDF أو صورة، أو امسح صفحة.';

  @override
  String get toolsGroupAssistant => 'المساعد';

  @override
  String get toolsRowAssistant => 'مساعد المستندات';

  @override
  String get assistantTitle => 'مساعد المستندات';

  @override
  String get assistantStartTitle => 'اسأل عن مستند';

  @override
  String get assistantStartMessage =>
      'اختر ملف PDF أو مستنداً ممسوحاً ضوئياً من مكتبتك. يقرأ المساعد المستند ويلخّصه ويجيب عن أسئلتك بالاعتماد على ما كُتب فيه فقط.';

  @override
  String get assistantChooseDocument => 'اختيار مستند';

  @override
  String get assistantOnlineNote =>
      'يحتاج المساعد إلى اتصال بالإنترنت. أما بقية التطبيق فيعمل بدونه.';

  @override
  String get assistantPickerTitle => 'أي مستند؟';

  @override
  String get assistantPickerEmpty =>
      'لا يوجد مستند للسؤال عنه بعد. استورد ملف PDF أو امسحه ضوئياً أولاً.';

  @override
  String get assistantConsentTitle => 'إرسال هذا المستند؟';

  @override
  String assistantConsentMessage(String title, String name, String value) {
    return 'سيُرسَل نص المستند «$title» عبر الإنترنت إلى خدمة $name من خلال الخادم $value لكتابة الملخص والإجابة عن أسئلتك. لا يُحفَظ شيء هناك. وبقية التطبيق تبقى على هاتفك.';
  }

  @override
  String get assistantSend => 'إرسال';

  @override
  String get assistantWritingSummary => 'جارٍ كتابة الملخص…';

  @override
  String get assistantSummaryTitle => 'الملخص';

  @override
  String assistantTruncated(int pages) {
    String _temp0 = intl.Intl.pluralLogic(
      pages,
      locale: localeName,
      other: 'أول $pages صفحة منه',
      many: 'أول $pages صفحة منه',
      few: 'أول $pages صفحات منه',
      two: 'أول صفحتين منه',
      one: 'صفحته الأولى',
    );
    return 'المستند طويل، لذلك استُخدمت $_temp0 فقط.';
  }

  @override
  String get assistantComposerHint => 'اسأل عن المستند';

  @override
  String get assistantThinking => 'جارٍ التفكير…';

  @override
  String get assistantMenuNewChat => 'محادثة جديدة';

  @override
  String get assistantMenuChangeDocument => 'تغيير المستند';

  @override
  String get assistantMenuServer => 'عنوان الخادم';

  @override
  String get assistantServerLabel => 'عنوان خادم المساعد';

  @override
  String get assistantServerInvalid =>
      'أدخل العنوان الآمن للخادم، ويبدأ بـ HTTPS.';

  @override
  String get assistantServerOk => 'متصل بخادم المساعد.';

  @override
  String get assistantServerDown =>
      'تعذّر الوصول إلى خادم المساعد. تحقق من الإنترنت ومن عنوان الخادم.';

  @override
  String assistantServerNoKey(String name) {
    return 'ليس لدى خادم المساعد مفتاح $name بعد.';
  }

  @override
  String get assistantErrorPassword =>
      'ملف PDF هذا محمي بكلمة مرور، لذلك لا يمكن قراءته هنا.';

  @override
  String get assistantErrorUnreadable => 'تعذّر فتح هذا المستند.';

  @override
  String get assistantErrorNoText => 'لم يُعثر على نص في هذا المستند.';

  @override
  String get assistantErrorReading => 'تعذّرت قراءة المستند. حاول مرة أخرى.';

  @override
  String get assistantErrorBadAddress =>
      'عنوان الخادم مفقود أو غير صالح. اضبطه من القائمة.';

  @override
  String get assistantErrorNoConnection =>
      'لا يوجد اتصال بالمساعد. تحقق من الإنترنت ومن عنوان الخادم ثم حاول مرة أخرى.';

  @override
  String get assistantErrorTimeout =>
      'تأخّر المساعد في الرد كثيراً. حاول مرة أخرى.';

  @override
  String assistantErrorNotConfigured(String name) {
    return 'ليس لدى خادم المساعد مفتاح $name بعد.';
  }

  @override
  String get assistantErrorBusy =>
      'الخدمة مشغولة الآن. انتظر قليلاً ثم حاول مرة أخرى.';

  @override
  String get assistantErrorTooLarge => 'هذا المستند كبير جداً على المساعد.';

  @override
  String get assistantErrorBlocked => 'رفضت الخدمة الإجابة عن هذا المحتوى.';

  @override
  String get assistantErrorEmpty => 'لم يُرجع المساعد أي إجابة. حاول مرة أخرى.';

  @override
  String get assistantErrorServer => 'حدث خطأ في الخادم. حاول مرة أخرى.';

  @override
  String get assistantReadyTitle => 'مستندك جاهز';

  @override
  String get assistantReadyHint =>
      'المس الروبوت أو الزر لقراءة الملخص وطرح أسئلتك.';

  @override
  String get assistantOpenChat => 'فتح المحادثة';

  @override
  String get assistantRobotLabel => 'روبوت المساعد';

  @override
  String get assistantRobotHintChat => 'يفتح المحادثة';

  @override
  String get assistantRobotHintChoose => 'يختار مستنداً';

  @override
  String get assistantStatusReady => 'جاهز لأسئلتك';

  @override
  String get assistantStatusAnswering => 'جارٍ الإجابة…';

  @override
  String get homeAssistantSubtitle => 'لخّص مستنداً واسأله ما تريد';

  @override
  String get assistantErrorUnauthorized =>
      'رمز الوصول مفقود أو خاطئ. أدخله في «عنوان الخادم» من القائمة.';

  @override
  String get assistantServerCodeLabel => 'رمز الوصول';

  @override
  String assistantServerUsed(String value) {
    return 'الخادم: $value';
  }

  @override
  String get assistantServerWaking => 'الخادم يستيقظ. قد يستغرق ذلك حتى دقيقة…';

  @override
  String get assistantUploadHint => 'ملف PDF أو صفحات ممسوحة من مكتبتك';

  @override
  String get assistantStepRead => 'قراءة';

  @override
  String get assistantStepAnalyze => 'تحليل';

  @override
  String get assistantStepReady => 'جاهز';

  @override
  String get assistantProblemNetwork => 'انقطع الاتصال';

  @override
  String get assistantProblemService => 'مشكلة في الخادم';

  @override
  String get assistantProblemAccess => 'الوصول مطلوب';

  @override
  String get assistantProblemDocument => 'لا يمكن استخدام هذا المستند';

  @override
  String get assistantActionCopy => 'نسخ';

  @override
  String get assistantActionCopied => 'تم النسخ';

  @override
  String get assistantTypingLabel => 'المساعد يكتب';

  @override
  String get assistantEmptyTitle => 'اسأل أي شيء عن هذا المستند';

  @override
  String get assistantEmptyHint => 'اضغط على فكرة، أو اكتب سؤالك بالأسفل.';

  @override
  String get assistantExample1 => 'ما أهم النقاط؟';

  @override
  String get assistantExample2 => 'هل توجد تواريخ أو مواعيد نهائية؟';

  @override
  String get assistantExample3 => 'من هم المذكورون فيه؟';

  @override
  String get ocrViewLabel => 'طريقة عرض النص';

  @override
  String get ocrViewOrganised => 'منظّم';

  @override
  String get ocrViewOriginal => 'الأصلي';

  @override
  String get ocrEditPage => 'تعديل النص';

  @override
  String ocrEditTitle(int number) {
    return 'تعديل الصفحة $number';
  }

  @override
  String get ocrEditHint => 'نص الصفحة';

  @override
  String get ocrEditNote =>
      'يُحفظ النص كما قرأه المحرك، ويمكنك رؤيته من «الأصلي».';

  @override
  String get ocrEditSaved => 'تم حفظ التعديل';

  @override
  String get ocrEditRestored => 'تمت استعادة النص المنظّم';

  @override
  String get ocrEditReset => 'استعادة النص المنظّم';

  @override
  String get ocrReadAgainEditedTitle => 'هل تريد استبدال تصحيحاتك؟';

  @override
  String get ocrReadAgainEditedMessage =>
      'ستُقرأ الصفحات التي صحّحتها من جديد، وستُفقد تصحيحاتك.';

  @override
  String get ocrEdited => 'معدَّل منك';

  @override
  String get ocrShareOriginal => 'مشاركة النص الأصلي';

  @override
  String get ocrNoLayoutNote =>
      'قُرئت هذه الصفحة قبل توفّر العرض المنظّم، لذلك تظهر فقرات عادية. أعد قراءة المستند لتنظيمها.';

  @override
  String get ocrHeaderLabel => 'رأس الصفحة';

  @override
  String get ocrFooterLabel => 'تذييل الصفحة';

  @override
  String get ocrPageNumberLabel => 'رقم الصفحة';

  @override
  String get ocrTableLabel => 'جدول';
}
