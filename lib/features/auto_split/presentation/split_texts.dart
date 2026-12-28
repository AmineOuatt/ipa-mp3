import '../../../core/constants/surah_names.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../models/models.dart';
import '../../../services/auto_segments.dart';
import '../auto_split_controller.dart';

/// The order in which the user sees the divisions: the smallest one first.
const shownKinds = [
  SegmentKind.page,
  SegmentKind.rub,
  SegmentKind.nisf,
  SegmentKind.hizb,
  SegmentKind.juz,
];

/// The names of the divisions and of what was found, in the language of the
/// app.
extension SplitTexts on AppLocalizations {
  String readingLabel(Reading reading) => switch (reading) {
    Reading.hafs => hafs,
    Reading.warsh => warsh,
  };

  String kindLabel(SegmentKind kind) => switch (kind) {
    SegmentKind.page => page,
    SegmentKind.rub => rub,
    SegmentKind.nisf => nisf,
    SegmentKind.hizb => hizb,
    SegmentKind.juz => juz,
  };

  String kindHint(SegmentKind kind) => switch (kind) {
    SegmentKind.page => pageHint,
    SegmentKind.rub => rubHint,
    SegmentKind.nisf => nisfHint,
    SegmentKind.hizb => hizbHint,
    SegmentKind.juz => juzHint,
  };

  /// The name of a segment, for example `Hizb 57, rub' 1` for rub' 225.
  String segmentName(SegmentKind kind, int number) => switch (kind) {
    SegmentKind.page => pageName(number),
    SegmentKind.rub => rubName((number + 3) ~/ 4, (number - 1) % 4 + 1),
    SegmentKind.nisf => nisfName((number + 1) ~/ 2, (number - 1) % 2 + 1),
    SegmentKind.hizb => hizbName(number),
    SegmentKind.juz => juzName(number),
  };

  /// For example `67:1 to 67:30`, or null if no ayah is known.
  String? ayahsOf(LoopBookmark segment, AudioAyahs? ayahs) {
    final reading = segment.reading;
    if (reading == null || ayahs == null) return null;
    final limits = limitsOf(ayahs.between(reading, segment.start, segment.end));
    if (limits == null) return null;
    final (first, last) = limits;
    return first.reference == last.reference
        ? first.reference
        : ayahRange(first.reference, last.reference);
  }

  /// For example `Hizb 57 found`, or the surah when there is only one.
  String foundTitle(SplitResult result) {
    final surahs = _surahsOf(result);
    if (surahs.length == 1) return found(surahName(surahs.first, localeName));

    final hizbs = _numbersOf(result, SegmentKind.hizb);
    return found(
      hizbs.first == hizbs.last
          ? hizbName(hizbs.first)
          : hizbRange(hizbs.first, hizbs.last),
    );
  }

  /// For example `Al-Mulk to Nuh, 5 surahs, in Hafs.`
  String foundSummary(SplitResult result) {
    final reading = readingLabel(result.quran.reading);
    final surahs = _surahsOf(result);
    if (surahs.length == 1) {
      final (first, last) = limitsOf(result.ayahs)!;
      return foundAyahs(first.reference, last.reference, reading);
    }
    return foundSurahs(
      surahName(surahs.first, localeName),
      surahName(surahs.last, localeName),
      surahs.length,
      reading,
    );
  }

  /// The warning about the ayahs that were not heard well, or null.
  String? hardToHear(SplitResult result) {
    final ayahs = result.ayahs.where((ayah) => ayah.isUncertain).toList();
    if (ayahs.isEmpty) return null;

    final quran = result.quran;
    final pages = {
      for (final ayah in ayahs)
        quran.ayahs[quran.indexOf(ayah.surah, ayah.number)].page,
    }.toList()..sort();
    if (ayahs.length == 1) return hardToHearOne(pages.single);
    if (pages.length == 1) return hardToHearOnPage(ayahs.length, pages.single);
    return pages.length <= 5
        ? hardToHearOnPages(ayahs.length, pages.join(', '))
        : hardToHearMany(ayahs.length);
  }

  static List<int> _surahsOf(SplitResult result) =>
      {for (final ayah in result.ayahs) ayah.surah}.toList()..sort();

  static List<int> _numbersOf(SplitResult result, SegmentKind kind) => {
    for (final ayah in result.ayahs)
      kind.numberOf(
        result.quran.ayahs[result.quran.indexOf(ayah.surah, ayah.number)],
      ),
  }.toList()..sort();
}
