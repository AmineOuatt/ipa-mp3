import 'package:flutter_test/flutter_test.dart';

import 'package:mp3/models/models.dart';
import 'package:mp3/services/quran_text.dart';

import 'support/quran_files.dart';

/// The ayahs that [has] is true for, as `first to last`.
String range(Reading reading, bool Function(Ayah ayah) has) {
  final ayahs = quranFiles[reading]!.ayahs.where(has).toList();
  return '${ayahs.first.reference} to ${ayahs.last.reference}';
}

String start(Reading reading, bool Function(Ayah ayah) has) =>
    quranFiles[reading]!.ayahs.firstWhere(has).reference;

void main() {
  test('both readings are complete', () {
    final counts = {Reading.hafs: 6236, Reading.warsh: 6214};
    for (final reading in Reading.values) {
      final ayahs = quranFiles[reading]!.ayahs;
      expect(ayahs.length, counts[reading]);
      expect(
        {for (final a in ayahs) a.surah},
        {for (var i = 1; i <= 114; i++) i},
      );
      expect(
        {for (final a in ayahs) a.page},
        {for (var i = 1; i <= 604; i++) i},
      );
      expect(
        {for (final a in ayahs) a.rub},
        {for (var i = 1; i <= 240; i++) i},
      );
      expect({for (final a in ayahs) a.nisf}.length, 120);
      expect({for (final a in ayahs) a.hizb}.length, 60);
      expect({for (final a in ayahs) a.juz}.length, 30);
    }
  });

  test('the ayahs of a surah are numbered 1, 2, 3 without a gap', () {
    for (final data in quranFiles.values) {
      for (var i = 0; i < data.ayahs.length; i++) {
        final ayah = data.ayahs[i];
        final before = i == 0 ? null : data.ayahs[i - 1];
        if (before?.surah == ayah.surah) {
          expect(ayah.number, before!.number + 1);
        } else {
          expect(ayah.number, 1);
          expect(ayah.surah, (before?.surah ?? 0) + 1);
        }
      }
    }
  });

  test('pages start and end at the right ayah', () {
    expect(range(Reading.hafs, (a) => a.page == 2), '2:1 to 2:5');
    expect(range(Reading.hafs, (a) => a.page == 3), '2:6 to 2:16');
    expect(range(Reading.hafs, (a) => a.page == 562), '67:1 to 67:12');
    expect(range(Reading.warsh, (a) => a.page == 2), '2:1 to 2:4');
    expect(range(Reading.warsh, (a) => a.page == 3), '2:5 to 2:15');
    expect(range(Reading.warsh, (a) => a.page == 562), '67:1 to 67:13');
  });

  test('the rub\' of hizb 57 start at the right ayah', () {
    List<String> starts(Reading reading) => [
      for (var rub = 225; rub <= 228; rub++)
        start(reading, (a) => a.rub == rub),
    ];
    expect(starts(Reading.hafs), ['67:1', '68:1', '69:1', '70:19']);
    expect(starts(Reading.warsh), ['67:1', '68:19', '69:18', '70:40']);
  });

  test('each juz starts at the right ayah', () {
    List<String> starts(Reading reading) => [
      for (final juz in [2, 29, 30]) start(reading, (a) => a.juz == juz),
    ];
    expect(starts(Reading.hafs), ['2:142', '67:1', '78:1']);
    expect(starts(Reading.warsh), ['2:141', '67:1', '78:1']);
  });

  test('pages and rub\' never go down, and no text is empty', () {
    for (final data in quranFiles.values) {
      for (var i = 0; i < data.ayahs.length; i++) {
        final ayah = data.ayahs[i];
        expect(ayah.text.trim(), isNotEmpty);
        expect(cleanWords(ayah.text), isNotEmpty, reason: ayah.reference);
        if (i == 0) continue;
        expect(ayah.page, greaterThanOrEqualTo(data.ayahs[i - 1].page));
        expect(ayah.rub, greaterThanOrEqualTo(data.ayahs[i - 1].rub));
      }
    }
  });

  test('the text becomes the letters that the model writes', () {
    String cleaned(Reading reading, String reference) => cleanWords(
      quranFiles[reading]!.ayahs
          .firstWhere((a) => a.reference == reference)
          .text,
    ).join(' ');

    expect(cleaned(Reading.hafs, '1:1'), 'بسم الله الرحمن الرحيم');
    expect(cleaned(Reading.hafs, '1:2'), 'الحمد لله رب العلمين');
    expect(cleaned(Reading.warsh, '1:1'), 'الحمد لله رب العلمين');
    expect(cleaned(Reading.hafs, '112:1'), 'قل هو الله احد');
    expect(cleaned(Reading.warsh, '112:1'), 'قل هو الله احد');
    expect(cleaned(Reading.hafs, '67:1'), startsWith('تبرك الذي بيده الملك'));

    expect(cleanWords('هُدࣰ ى لِّلنَّاسِ ۞ '), ['هدي', 'للناس']);
    expect(cleanWords('۩ ۞ 12'), isEmpty);
  });

  test('both readings have almost the same words', () {
    final hafs = _allWords(Reading.hafs);
    final warsh = _allWords(Reading.warsh);
    expect(hafs.length, closeTo(77430, 5));
    expect(warsh.length, closeTo(77430, 5));

    final different = hafs.toSet().difference(warsh.toSet());
    expect(different.length / hafs.toSet().length, lessThan(0.05));
  });
}

List<String> _allWords(Reading reading) => [
  for (final ayah in quranFiles[reading]!.ayahs) ...cleanWords(ayah.text),
];
