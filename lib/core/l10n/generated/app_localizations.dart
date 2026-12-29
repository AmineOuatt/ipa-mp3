import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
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
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'MP360'**
  String get appTitle;

  /// No description provided for @audioLibrary.
  ///
  /// In en, this message translates to:
  /// **'Audio Library'**
  String get audioLibrary;

  /// No description provided for @quranRecitations.
  ///
  /// In en, this message translates to:
  /// **'Quran Recitations'**
  String get quranRecitations;

  /// No description provided for @noAudioLoaded.
  ///
  /// In en, this message translates to:
  /// **'No Audio Loaded'**
  String get noAudioLoaded;

  /// No description provided for @tapToLoadAudio.
  ///
  /// In en, this message translates to:
  /// **'Tap to choose or import audio'**
  String get tapToLoadAudio;

  /// No description provided for @segments.
  ///
  /// In en, this message translates to:
  /// **'Segments'**
  String get segments;

  /// No description provided for @addSegment.
  ///
  /// In en, this message translates to:
  /// **'Add Segment'**
  String get addSegment;

  /// No description provided for @loopStart.
  ///
  /// In en, this message translates to:
  /// **'Loop Start'**
  String get loopStart;

  /// No description provided for @loopEnd.
  ///
  /// In en, this message translates to:
  /// **'Loop End'**
  String get loopEnd;

  /// No description provided for @play.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get play;

  /// No description provided for @pause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// No description provided for @playing.
  ///
  /// In en, this message translates to:
  /// **'Playing'**
  String get playing;

  /// No description provided for @paused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get paused;

  /// No description provided for @speed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get speed;

  /// No description provided for @repeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get repeat;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @arabic.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get arabic;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @rename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get rename;

  /// No description provided for @move.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get move;

  /// No description provided for @source.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get source;

  /// No description provided for @createNewGroup.
  ///
  /// In en, this message translates to:
  /// **'Create New Group'**
  String get createNewGroup;

  /// No description provided for @groupName.
  ///
  /// In en, this message translates to:
  /// **'Group name'**
  String get groupName;

  /// No description provided for @searchAudio.
  ///
  /// In en, this message translates to:
  /// **'Search audio...'**
  String get searchAudio;

  /// No description provided for @noAudioFound.
  ///
  /// In en, this message translates to:
  /// **'No audio found'**
  String get noAudioFound;

  /// No description provided for @editAudioName.
  ///
  /// In en, this message translates to:
  /// **'Edit Audio Name'**
  String get editAudioName;

  /// No description provided for @moveToGroup.
  ///
  /// In en, this message translates to:
  /// **'Move to Group'**
  String get moveToGroup;

  /// No description provided for @noGroup.
  ///
  /// In en, this message translates to:
  /// **'No Group'**
  String get noGroup;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @renameGroup.
  ///
  /// In en, this message translates to:
  /// **'Rename Group'**
  String get renameGroup;

  /// No description provided for @deleteGroup.
  ///
  /// In en, this message translates to:
  /// **'Delete Group'**
  String get deleteGroup;

  /// No description provided for @openSource.
  ///
  /// In en, this message translates to:
  /// **'Open source (Imam/Surah)'**
  String get openSource;

  /// No description provided for @aboutTitle.
  ///
  /// In en, this message translates to:
  /// **'About MP360'**
  String get aboutTitle;

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get version;

  /// No description provided for @aboutDescription.
  ///
  /// In en, this message translates to:
  /// **'MP360 is an advanced audio player designed for Quran recitations and lectures with precise A-B segment looper, reciter browser, and YouTube audio download.'**
  String get aboutDescription;

  /// No description provided for @developer.
  ///
  /// In en, this message translates to:
  /// **'Developer'**
  String get developer;

  /// No description provided for @developerName.
  ///
  /// In en, this message translates to:
  /// **'Amine & DeepMind Assistant'**
  String get developerName;

  /// No description provided for @contact.
  ///
  /// In en, this message translates to:
  /// **'Contact & Feedback'**
  String get contact;

  /// No description provided for @sourceCode.
  ///
  /// In en, this message translates to:
  /// **'Source Code'**
  String get sourceCode;

  /// No description provided for @batteryOptimization.
  ///
  /// In en, this message translates to:
  /// **'Battery Optimization'**
  String get batteryOptimization;

  /// No description provided for @batteryOptimizationDesc.
  ///
  /// In en, this message translates to:
  /// **'Ensure continuous background playback by disabling battery optimization for MP360.'**
  String get batteryOptimizationDesc;

  /// No description provided for @openBatterySettings.
  ///
  /// In en, this message translates to:
  /// **'Open Battery Settings'**
  String get openBatterySettings;

  /// No description provided for @youtubeDownload.
  ///
  /// In en, this message translates to:
  /// **'YouTube Audio Download'**
  String get youtubeDownload;

  /// No description provided for @downloadPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Download Playlist'**
  String get downloadPlaylist;

  /// No description provided for @savedSegments.
  ///
  /// In en, this message translates to:
  /// **'Saved Segments'**
  String get savedSegments;

  /// No description provided for @searchSegments.
  ///
  /// In en, this message translates to:
  /// **'Search segments...'**
  String get searchSegments;

  /// No description provided for @noSegments.
  ///
  /// In en, this message translates to:
  /// **'No segments saved yet.'**
  String get noSegments;

  /// No description provided for @noMatchingSegments.
  ///
  /// In en, this message translates to:
  /// **'No matching segments.'**
  String get noMatchingSegments;

  /// No description provided for @split.
  ///
  /// In en, this message translates to:
  /// **'Split'**
  String get split;

  /// No description provided for @splitTitle.
  ///
  /// In en, this message translates to:
  /// **'Split this audio by'**
  String get splitTitle;

  /// No description provided for @splitSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose one or more. It works offline.'**
  String get splitSubtitle;

  /// No description provided for @reading.
  ///
  /// In en, this message translates to:
  /// **'Reading'**
  String get reading;

  /// No description provided for @readingHint.
  ///
  /// In en, this message translates to:
  /// **'The mushaf to follow'**
  String get readingHint;

  /// No description provided for @hafs.
  ///
  /// In en, this message translates to:
  /// **'Hafs'**
  String get hafs;

  /// No description provided for @warsh.
  ///
  /// In en, this message translates to:
  /// **'Warsh'**
  String get warsh;

  /// No description provided for @page.
  ///
  /// In en, this message translates to:
  /// **'Page'**
  String get page;

  /// No description provided for @rub.
  ///
  /// In en, this message translates to:
  /// **'Rub\''**
  String get rub;

  /// No description provided for @nisf.
  ///
  /// In en, this message translates to:
  /// **'Nisf'**
  String get nisf;

  /// No description provided for @hizb.
  ///
  /// In en, this message translates to:
  /// **'Hizb'**
  String get hizb;

  /// No description provided for @juz.
  ///
  /// In en, this message translates to:
  /// **'Juz'**
  String get juz;

  /// No description provided for @pageHint.
  ///
  /// In en, this message translates to:
  /// **'Each page of the Madani mushaf'**
  String get pageHint;

  /// No description provided for @rubHint.
  ///
  /// In en, this message translates to:
  /// **'Each quarter of a hizb'**
  String get rubHint;

  /// No description provided for @nisfHint.
  ///
  /// In en, this message translates to:
  /// **'Each half of a hizb'**
  String get nisfHint;

  /// No description provided for @hizbHint.
  ///
  /// In en, this message translates to:
  /// **'Each full hizb'**
  String get hizbHint;

  /// No description provided for @juzHint.
  ///
  /// In en, this message translates to:
  /// **'Each full juz, two hizb'**
  String get juzHint;

  /// No description provided for @pageName.
  ///
  /// In en, this message translates to:
  /// **'Page {number}'**
  String pageName(int number);

  /// No description provided for @rubName.
  ///
  /// In en, this message translates to:
  /// **'Hizb {hizb}, rub\' {part}'**
  String rubName(int hizb, int part);

  /// No description provided for @nisfName.
  ///
  /// In en, this message translates to:
  /// **'Hizb {hizb}, nisf {part}'**
  String nisfName(int hizb, int part);

  /// No description provided for @hizbName.
  ///
  /// In en, this message translates to:
  /// **'Hizb {number}'**
  String hizbName(int number);

  /// No description provided for @juzName.
  ///
  /// In en, this message translates to:
  /// **'Juz {number}'**
  String juzName(int number);

  /// No description provided for @segmentCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 segment} other{{count} segments}}'**
  String segmentCount(int count);

  /// No description provided for @alreadySaved.
  ///
  /// In en, this message translates to:
  /// **'Already saved, {count, plural, =1{1 segment} other{{count} segments}}'**
  String alreadySaved(int count);

  /// No description provided for @start.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get start;

  /// No description provided for @findingAyahs.
  ///
  /// In en, this message translates to:
  /// **'Finding the ayahs, {percent}%'**
  String findingAyahs(int percent);

  /// No description provided for @keepListening.
  ///
  /// In en, this message translates to:
  /// **'You can keep listening'**
  String get keepListening;

  /// No description provided for @found.
  ///
  /// In en, this message translates to:
  /// **'{what} found'**
  String found(String what);

  /// No description provided for @hizbRange.
  ///
  /// In en, this message translates to:
  /// **'Hizb {first} to {last}'**
  String hizbRange(int first, int last);

  /// No description provided for @foundSurahs.
  ///
  /// In en, this message translates to:
  /// **'{first} to {last}, {count} surahs, in {reading}.'**
  String foundSurahs(String first, String last, int count, String reading);

  /// No description provided for @foundAyahs.
  ///
  /// In en, this message translates to:
  /// **'Ayahs {first} to {last}, in {reading}.'**
  String foundAyahs(String first, String last, String reading);

  /// No description provided for @hardToHearOne.
  ///
  /// In en, this message translates to:
  /// **'One ayah on page {page} was hard to hear.'**
  String hardToHearOne(int page);

  /// No description provided for @hardToHearOnPage.
  ///
  /// In en, this message translates to:
  /// **'{count} ayahs were hard to hear, on page {page}.'**
  String hardToHearOnPage(int count, int page);

  /// No description provided for @hardToHearOnPages.
  ///
  /// In en, this message translates to:
  /// **'{count} ayahs were hard to hear, on pages {pages}.'**
  String hardToHearOnPages(int count, String pages);

  /// No description provided for @hardToHearMany.
  ///
  /// In en, this message translates to:
  /// **'{count} ayahs were hard to hear. Some cuts may be a little off.'**
  String hardToHearMany(int count);

  /// No description provided for @saveSegments.
  ///
  /// In en, this message translates to:
  /// **'Save {count, plural, =1{1 segment} other{{count} segments}}'**
  String saveSegments(int count);

  /// No description provided for @discard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discard;

  /// No description provided for @replaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Replace the saved segments?'**
  String get replaceTitle;

  /// No description provided for @replaceText.
  ///
  /// In en, this message translates to:
  /// **'This audio is already split by: {kinds}. These segments will be replaced. All the others stay.'**
  String replaceText(String kinds);

  /// No description provided for @replace.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get replace;

  /// No description provided for @ayahRange.
  ///
  /// In en, this message translates to:
  /// **'{first} to {last}'**
  String ayahRange(String first, String last);

  /// No description provided for @show.
  ///
  /// In en, this message translates to:
  /// **'Show:'**
  String get show;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @filterMine.
  ///
  /// In en, this message translates to:
  /// **'Mine'**
  String get filterMine;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search...'**
  String get search;

  /// No description provided for @splitOnline.
  ///
  /// In en, this message translates to:
  /// **'This audio plays from the internet. Download it first, then split it.'**
  String get splitOnline;

  /// No description provided for @downloadNow.
  ///
  /// In en, this message translates to:
  /// **'Download now'**
  String get downloadNow;

  /// No description provided for @downloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading'**
  String get downloading;

  /// No description provided for @downloadStarted.
  ///
  /// In en, this message translates to:
  /// **'Downloading: {name}'**
  String downloadStarted(String name);

  /// No description provided for @stillDownloading.
  ///
  /// In en, this message translates to:
  /// **'This audio is still downloading'**
  String get stillDownloading;

  /// No description provided for @downloadReady.
  ///
  /// In en, this message translates to:
  /// **'Downloaded. You can split it now.'**
  String get downloadReady;

  /// No description provided for @downloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not download. Check your internet.'**
  String get downloadFailed;

  /// No description provided for @splitNotRecognised.
  ///
  /// In en, this message translates to:
  /// **'No ayahs were recognised in this audio. The sound may not be clear enough.'**
  String get splitNotRecognised;

  /// No description provided for @splitFailed.
  ///
  /// In en, this message translates to:
  /// **'This audio could not be split. Please try again.'**
  String get splitFailed;

  /// No description provided for @mushafUnknown.
  ///
  /// In en, this message translates to:
  /// **'Split this audio first to see the mushaf'**
  String get mushafUnknown;

  /// No description provided for @wholeAudio.
  ///
  /// In en, this message translates to:
  /// **'WHOLE AUDIO'**
  String get wholeAudio;

  /// No description provided for @showCover.
  ///
  /// In en, this message translates to:
  /// **'Normal view'**
  String get showCover;

  /// No description provided for @showMushaf.
  ///
  /// In en, this message translates to:
  /// **'Mushaf'**
  String get showMushaf;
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
