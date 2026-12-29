// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'إم بي ٣٦٠';

  @override
  String get audioLibrary => 'مكتبة الصوتيات';

  @override
  String get quranRecitations => 'تلاوات القرآن الكريم';

  @override
  String get noAudioLoaded => 'لم يتم تحميل أي ملف';

  @override
  String get tapToLoadAudio => 'اضغط لاختيار أو استيراد ملف صوتي';

  @override
  String get segments => 'المقاطع المحفوظة';

  @override
  String get addSegment => 'إضافة مقطع';

  @override
  String get loopStart => 'بداية التكرار';

  @override
  String get loopEnd => 'نهاية التكرار';

  @override
  String get play => 'تشغيل';

  @override
  String get pause => 'إيقاف مؤقت';

  @override
  String get playing => 'قيد التشغيل';

  @override
  String get paused => 'متوقف';

  @override
  String get speed => 'السرعة';

  @override
  String get repeat => 'تكرار';

  @override
  String get settings => 'الإعدادات';

  @override
  String get about => 'حول التطبيق';

  @override
  String get language => 'اللغة';

  @override
  String get english => 'English';

  @override
  String get arabic => 'العربية';

  @override
  String get close => 'إغلاق';

  @override
  String get save => 'حفظ';

  @override
  String get cancel => 'إلغاء';

  @override
  String get delete => 'حذف';

  @override
  String get rename => 'إعادة التسمية';

  @override
  String get move => 'نقل';

  @override
  String get source => 'المصدر';

  @override
  String get createNewGroup => 'إنشاء مجلد جديد';

  @override
  String get groupName => 'اسم المجلد';

  @override
  String get searchAudio => 'البحث في الصوتيات...';

  @override
  String get noAudioFound => 'لا توجد نتائج';

  @override
  String get editAudioName => 'تعديل اسم الملف';

  @override
  String get moveToGroup => 'نقل إلى مجلد';

  @override
  String get noGroup => 'بدون مجلد';

  @override
  String get add => 'إضافة';

  @override
  String get create => 'إنشاء';

  @override
  String get renameGroup => 'تعديل اسم المجلد';

  @override
  String get deleteGroup => 'حذف المجلد';

  @override
  String get openSource => 'فتح المصدر (القارئ / السورة)';

  @override
  String get aboutTitle => 'حول تطبيق إم بي ٣٦٠';

  @override
  String get version => 'الإصدار';

  @override
  String get aboutDescription =>
      'تطبيق متطور لتشغيل وتكرار التلاوات القرآنية والمحاضرات مع ميزة التكرار الدقيق للمقاطع (A-B)، تصفح القراء، وتنزيل الصوتيات من يوتيوب.';

  @override
  String get developer => 'المطور';

  @override
  String get developerName => 'أمين ومساعد ديب مايند';

  @override
  String get contact => 'التواصل والملاحظات';

  @override
  String get sourceCode => 'شفرة المصدر';

  @override
  String get batteryOptimization => 'تحسين طاقة البطارية';

  @override
  String get batteryOptimizationDesc =>
      'لضمان استمرار التشغيل في الخلفية دون انقطاع، قم بتعطيل تحسين البطارية للتطبيق.';

  @override
  String get openBatterySettings => 'فتح إعدادات البطارية';

  @override
  String get youtubeDownload => 'تنزيل صوت من يوتيوب';

  @override
  String get downloadPlaylist => 'تنزيل قائمة تشغيل كاملة';

  @override
  String get savedSegments => 'المقاطع المحفوظة';

  @override
  String get searchSegments => 'البحث في المقاطع...';

  @override
  String get noSegments => 'لا توجد مقاطع محفوظة بعد.';

  @override
  String get noMatchingSegments => 'لا توجد مقاطع مطابقة.';

  @override
  String get split => 'تقسيم';

  @override
  String get splitTitle => 'تقسيم هذا التسجيل حسب';

  @override
  String get splitSubtitle => 'اختر واحدا أو أكثر. يعمل بدون إنترنت.';

  @override
  String get reading => 'الرواية';

  @override
  String get readingHint => 'المصحف المتبع';

  @override
  String get hafs => 'حفص';

  @override
  String get warsh => 'ورش';

  @override
  String get page => 'الصفحة';

  @override
  String get rub => 'الربع';

  @override
  String get nisf => 'النصف';

  @override
  String get hizb => 'الحزب';

  @override
  String get juz => 'الجزء';

  @override
  String get pageHint => 'كل صفحة من مصحف المدينة';

  @override
  String get rubHint => 'كل ربع من الحزب';

  @override
  String get nisfHint => 'كل نصف حزب';

  @override
  String get hizbHint => 'كل حزب كامل';

  @override
  String get juzHint => 'كل جزء كامل، أي حزبان';

  @override
  String pageName(int number) {
    return 'الصفحة $number';
  }

  @override
  String rubName(int hizb, int part) {
    return 'الحزب $hizb، الربع $part';
  }

  @override
  String nisfName(int hizb, int part) {
    return 'الحزب $hizb، النصف $part';
  }

  @override
  String hizbName(int number) {
    return 'الحزب $number';
  }

  @override
  String juzName(int number) {
    return 'الجزء $number';
  }

  @override
  String segmentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مقطع',
      many: '$count مقطعا',
      few: '$count مقاطع',
      two: 'مقطعان',
      one: 'مقطع واحد',
      zero: 'لا مقاطع',
    );
    return '$_temp0';
  }

  @override
  String alreadySaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مقطع',
      many: '$count مقطعا',
      few: '$count مقاطع',
      two: 'مقطعان',
      one: 'مقطع واحد',
    );
    return 'محفوظ من قبل، $_temp0';
  }

  @override
  String get start => 'ابدأ';

  @override
  String findingAyahs(int percent) {
    return 'البحث عن الآيات، $percent%';
  }

  @override
  String get keepListening => 'يمكنك مواصلة الاستماع';

  @override
  String found(String what) {
    return 'تم العثور على $what';
  }

  @override
  String hizbRange(int first, int last) {
    return 'الحزب $first إلى $last';
  }

  @override
  String foundSurahs(String first, String last, int count, String reading) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count سورة',
      many: '$count سورة',
      few: '$count سور',
      two: 'سورتان',
    );
    return 'من $first إلى $last، $_temp0، برواية $reading.';
  }

  @override
  String foundAyahs(String first, String last, String reading) {
    return 'من الآية $first إلى الآية $last، برواية $reading.';
  }

  @override
  String hardToHearOne(int page) {
    return 'آية واحدة في الصفحة $page لم تسمع جيدا.';
  }

  @override
  String hardToHearOnPage(int count, int page) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count آية لم تسمع',
      many: '$count آية لم تسمع',
      few: '$count آيات لم تسمع',
      two: 'آيتان لم تسمعا',
    );
    return '$_temp0 جيدا، في الصفحة $page.';
  }

  @override
  String hardToHearOnPages(int count, String pages) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count آية لم تسمع',
      many: '$count آية لم تسمع',
      few: '$count آيات لم تسمع',
      two: 'آيتان لم تسمعا',
    );
    return '$_temp0 جيدا، في الصفحات $pages.';
  }

  @override
  String hardToHearMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count آية لم تسمع',
      many: '$count آية لم تسمع',
      few: '$count آيات لم تسمع',
    );
    return '$_temp0 جيدا. قد تكون بعض المقاطع غير دقيقة.';
  }

  @override
  String saveSegments(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مقطع',
      many: '$count مقطعا',
      few: '$count مقاطع',
      two: 'مقطعين',
      one: 'مقطع واحد',
      zero: 'المقاطع',
    );
    return 'حفظ $_temp0';
  }

  @override
  String get discard => 'تجاهل';

  @override
  String get replaceTitle => 'استبدال المقاطع المحفوظة؟';

  @override
  String replaceText(String kinds) {
    return 'هذا التسجيل مقسم من قبل حسب: $kinds. سيتم استبدال هذه المقاطع، وتبقى المقاطع الأخرى.';
  }

  @override
  String get replace => 'استبدال';

  @override
  String ayahRange(String first, String last) {
    return '$first إلى $last';
  }

  @override
  String get show => 'عرض:';

  @override
  String get filterAll => 'الكل';

  @override
  String get filterMine => 'مقاطعي';

  @override
  String get search => 'بحث...';

  @override
  String get splitOnline =>
      'هذا التسجيل يعمل من الإنترنت. قم بتنزيله أولا ثم قسمه.';

  @override
  String get downloadNow => 'تنزيل الآن';

  @override
  String get downloading => 'جار التنزيل';

  @override
  String downloadStarted(String name) {
    return 'جار تنزيل: $name';
  }

  @override
  String get stillDownloading => 'ما زال تنزيل هذا التسجيل جاريا';

  @override
  String get downloadReady => 'تم التنزيل. يمكنك تقسيمه الآن.';

  @override
  String get downloadFailed => 'تعذر التنزيل. تحقق من اتصالك بالإنترنت.';

  @override
  String get splitNotRecognised =>
      'لم يتم التعرف على آيات في هذا التسجيل. قد لا يكون الصوت واضحا.';

  @override
  String get splitFailed => 'تعذر تقسيم هذا التسجيل. حاول مرة أخرى.';

  @override
  String get mushafUnknown => 'قسم هذا التسجيل أولا لرؤية المصحف';

  @override
  String get wholeAudio => 'التسجيل كاملا';

  @override
  String get showCover => 'العرض العادي';

  @override
  String get showMushaf => 'المصحف';
}
