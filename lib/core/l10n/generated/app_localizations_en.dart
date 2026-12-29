// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'MP360';

  @override
  String get audioLibrary => 'Audio Library';

  @override
  String get quranRecitations => 'Quran Recitations';

  @override
  String get noAudioLoaded => 'No Audio Loaded';

  @override
  String get tapToLoadAudio => 'Tap to choose or import audio';

  @override
  String get segments => 'Segments';

  @override
  String get addSegment => 'Add Segment';

  @override
  String get loopStart => 'Loop Start';

  @override
  String get loopEnd => 'Loop End';

  @override
  String get play => 'Play';

  @override
  String get pause => 'Pause';

  @override
  String get playing => 'Playing';

  @override
  String get paused => 'Paused';

  @override
  String get speed => 'Speed';

  @override
  String get repeat => 'Repeat';

  @override
  String get settings => 'Settings';

  @override
  String get about => 'About';

  @override
  String get language => 'Language';

  @override
  String get english => 'English';

  @override
  String get arabic => 'العربية';

  @override
  String get close => 'Close';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get rename => 'Rename';

  @override
  String get move => 'Move';

  @override
  String get source => 'Source';

  @override
  String get createNewGroup => 'Create New Group';

  @override
  String get groupName => 'Group name';

  @override
  String get searchAudio => 'Search audio...';

  @override
  String get noAudioFound => 'No audio found';

  @override
  String get editAudioName => 'Edit Audio Name';

  @override
  String get moveToGroup => 'Move to Group';

  @override
  String get noGroup => 'No Group';

  @override
  String get add => 'Add';

  @override
  String get create => 'Create';

  @override
  String get renameGroup => 'Rename Group';

  @override
  String get deleteGroup => 'Delete Group';

  @override
  String get openSource => 'Open source (Imam/Surah)';

  @override
  String get aboutTitle => 'About MP360';

  @override
  String get version => 'Version';

  @override
  String get aboutDescription =>
      'MP360 is an advanced audio player designed for Quran recitations and lectures with precise A-B segment looper, reciter browser, and YouTube audio download.';

  @override
  String get developer => 'Developer';

  @override
  String get developerName => 'Amine & DeepMind Assistant';

  @override
  String get contact => 'Contact & Feedback';

  @override
  String get sourceCode => 'Source Code';

  @override
  String get batteryOptimization => 'Battery Optimization';

  @override
  String get batteryOptimizationDesc =>
      'Ensure continuous background playback by disabling battery optimization for MP360.';

  @override
  String get openBatterySettings => 'Open Battery Settings';

  @override
  String get youtubeDownload => 'YouTube Audio Download';

  @override
  String get downloadPlaylist => 'Download Playlist';

  @override
  String get savedSegments => 'Saved Segments';

  @override
  String get searchSegments => 'Search segments...';

  @override
  String get noSegments => 'No segments saved yet.';

  @override
  String get noMatchingSegments => 'No matching segments.';

  @override
  String get split => 'Split';

  @override
  String get splitTitle => 'Split this audio by';

  @override
  String get splitSubtitle => 'Choose one or more. It works offline.';

  @override
  String get reading => 'Reading';

  @override
  String get readingHint => 'The mushaf to follow';

  @override
  String get hafs => 'Hafs';

  @override
  String get warsh => 'Warsh';

  @override
  String get page => 'Page';

  @override
  String get rub => 'Rub\'';

  @override
  String get nisf => 'Nisf';

  @override
  String get hizb => 'Hizb';

  @override
  String get juz => 'Juz';

  @override
  String get pageHint => 'Each page of the Madani mushaf';

  @override
  String get rubHint => 'Each quarter of a hizb';

  @override
  String get nisfHint => 'Each half of a hizb';

  @override
  String get hizbHint => 'Each full hizb';

  @override
  String get juzHint => 'Each full juz, two hizb';

  @override
  String pageName(int number) {
    return 'Page $number';
  }

  @override
  String rubName(int hizb, int part) {
    return 'Hizb $hizb, rub\' $part';
  }

  @override
  String nisfName(int hizb, int part) {
    return 'Hizb $hizb, nisf $part';
  }

  @override
  String hizbName(int number) {
    return 'Hizb $number';
  }

  @override
  String juzName(int number) {
    return 'Juz $number';
  }

  @override
  String segmentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count segments',
      one: '1 segment',
    );
    return '$_temp0';
  }

  @override
  String alreadySaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count segments',
      one: '1 segment',
    );
    return 'Already saved, $_temp0';
  }

  @override
  String get start => 'Start';

  @override
  String findingAyahs(int percent) {
    return 'Finding the ayahs, $percent%';
  }

  @override
  String get keepListening => 'You can keep listening';

  @override
  String found(String what) {
    return '$what found';
  }

  @override
  String hizbRange(int first, int last) {
    return 'Hizb $first to $last';
  }

  @override
  String foundSurahs(String first, String last, int count, String reading) {
    return '$first to $last, $count surahs, in $reading.';
  }

  @override
  String foundAyahs(String first, String last, String reading) {
    return 'Ayahs $first to $last, in $reading.';
  }

  @override
  String hardToHearOne(int page) {
    return 'One ayah on page $page was hard to hear.';
  }

  @override
  String hardToHearOnPage(int count, int page) {
    return '$count ayahs were hard to hear, on page $page.';
  }

  @override
  String hardToHearOnPages(int count, String pages) {
    return '$count ayahs were hard to hear, on pages $pages.';
  }

  @override
  String hardToHearMany(int count) {
    return '$count ayahs were hard to hear. Some cuts may be a little off.';
  }

  @override
  String saveSegments(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count segments',
      one: '1 segment',
    );
    return 'Save $_temp0';
  }

  @override
  String get discard => 'Discard';

  @override
  String get replaceTitle => 'Replace the saved segments?';

  @override
  String replaceText(String kinds) {
    return 'This audio is already split by: $kinds. These segments will be replaced. All the others stay.';
  }

  @override
  String get replace => 'Replace';

  @override
  String ayahRange(String first, String last) {
    return '$first to $last';
  }

  @override
  String get show => 'Show:';

  @override
  String get filterAll => 'All';

  @override
  String get filterMine => 'Mine';

  @override
  String get search => 'Search...';

  @override
  String get splitOnline =>
      'This audio plays from the internet. Download it first, then split it.';

  @override
  String get downloadNow => 'Download now';

  @override
  String get downloading => 'Downloading';

  @override
  String downloadStarted(String name) {
    return 'Downloading: $name';
  }

  @override
  String get stillDownloading => 'This audio is still downloading';

  @override
  String get downloadReady => 'Downloaded. You can split it now.';

  @override
  String get downloadFailed => 'Could not download. Check your internet.';

  @override
  String get splitNotRecognised =>
      'No ayahs were recognised in this audio. The sound may not be clear enough.';

  @override
  String get splitFailed => 'This audio could not be split. Please try again.';

  @override
  String get mushafUnknown => 'Split this audio first to see the mushaf';

  @override
  String get wholeAudio => 'WHOLE AUDIO';

  @override
  String get showCover => 'Normal view';

  @override
  String get showMushaf => 'Mushaf';
}
