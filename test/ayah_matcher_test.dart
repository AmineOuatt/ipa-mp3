import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:mp3/models/models.dart';
import 'package:mp3/services/ayah_matcher.dart';

import 'support/quran_files.dart';
import 'support/recitation.dart';

final _matchers = {
  for (final reading in Reading.values)
    reading: AyahMatcher(quranFiles[reading]!.ayahs),
};

List<String> references(List<FoundAyah>? ayahs) => [
  for (final ayah in ayahs ?? <FoundAyah>[]) ayah.reference,
];

/// Recites the same thing in both readings, with more and more mistakes. No
/// wrong ayah may come back, and at most 15% may be missing.
void testRecitation(
  String description,
  void Function(Recitation recitation) recite, {
  double missing = 0.15,
}) {
  for (final reading in Reading.values) {
    for (final damage in [0.0, 0.06, 0.15]) {
      test('$description, ${reading.label}, ${damage * 100}% misheard', () {
        final recitation = Recitation(reading);
        recite(recitation);
        final truth = recitation.truth;
        final found = _matchers[reading]!.find(recitation.damaged(damage))!;

        final recited = references(truth).toSet();
        expect(references(found).toSet().difference(recited), isEmpty);
        final lost = recited.difference(references(found).toSet());
        expect(
          lost.length,
          lessThanOrEqualTo((recited.length * missing).ceil()),
        );

        // The sure ones start where they were recited: within 3 words.
        final sure = found.where((ayah) => !ayah.isUncertain).toList();
        final right = sure.where(
          (ayah) => truth.any(
            (real) =>
                real.reference == ayah.reference &&
                (real.start - ayah.start).inSeconds.abs() <= 3,
          ),
        );
        expect(right.length, greaterThanOrEqualTo(sure.length * 0.95));

        for (var i = 1; i < found.length; i++) {
          expect(found[i].start, greaterThanOrEqualTo(found[i - 1].end));
        }
        if (damage == 0) {
          expect(references(found), references(truth));
          expect(found.map((a) => a.start), truth.map((a) => a.start));
          expect(found.map((a) => a.end), truth.map((a) => a.end));
        }
      });
    }
  }
}

void main() {
  testRecitation('Al-Mulk, after the isti\'adha and the basmala', (r) {
    r
      ..say(istiadha)
      ..say(basmala)
      ..recite(67);
  });

  testRecitation('a recording that starts inside a surah', (r) {
    r.recite(2, 255, 280);
  });

  testRecitation('Ar-Rahman, where an ayah comes back 31 times', (r) {
    r
      ..say(basmala)
      ..recite(55);
  });

  testRecitation('three short suwar', (r) {
    for (final surah in [112, 113, 114]) {
      r
        ..say(basmala)
        ..recite(surah);
    }
  }, missing: 0.2);

  testRecitation('all of juz 30', (r) {
    for (var surah = 78; surah <= 114; surah++) {
      r
        ..say(basmala)
        ..recite(surah);
    }
  });

  testRecitation('Ya-Sin, then Al-Mulk', (r) {
    r
      ..say(basmala)
      ..recite(36)
      ..say(basmala)
      ..recite(67);
  });

  testRecitation('a surah and one that comes before it', (r) {
    r
      ..recite(67)
      ..recite(36, 1, 40);
  });

  for (final reading in Reading.values) {
    test('Al-Kawthar, the shortest surah, ${reading.label}', () {
      final recitation = Recitation(reading)
        ..say(istiadha)
        ..say(basmala)
        ..recite(108);
      final found = _matchers[reading]!.find(recitation.heard);
      expect(references(found), ['108:1', '108:2', '108:3']);
    });

    test('the reciter goes back and repeats 20 words, ${reading.label}', () {
      for (final damage in [0.0, 0.06, 0.15]) {
        final recitation = Recitation(reading)..recite(67, 1, 10);
        final again = recitation.heard.sublist(recitation.heard.length - 20);
        recitation.say(again.map((word) => word.text).join(' '));
        recitation.recite(67, 11, 30);

        final found = _matchers[reading]!.find(recitation.damaged(damage))!;
        expect(
          references(
            found,
          ).toSet().difference(references(recitation.truth).toSet()),
          isEmpty,
        );
        // Time goes on, also when the ayahs go back.
        for (var i = 1; i < found.length; i++) {
          expect(found[i].start, greaterThanOrEqualTo(found[i - 1].end));
        }
        if (damage == 0) {
          expect(references(found).first, '67:1');
          expect(references(found).last, '67:30');
        }
      }
    });

    test('a surah that is recited twice comes back twice, '
        '${reading.label}', () {
      final recitation = Recitation(reading)
        ..recite(93)
        ..recite(93);
      final found = _matchers[reading]!.find(recitation.heard);
      expect(references(found), references(recitation.truth));
      expect(found!.map((a) => a.start), recitation.truth.map((a) => a.start));
    });

    test('ayahs that were skipped are not added, ${reading.label}', () {
      final recitation = Recitation(reading)
        ..recite(67, 1, 5)
        ..recite(67, 20, 30);
      final found = _matchers[reading]!.find(recitation.heard);
      expect(references(found), references(recitation.truth));
    });

    test('an ayah that was misheard keeps its time, ${reading.label}', () {
      final recitation = Recitation(reading)..recite(67, 1, 10);
      final lost = recitation.truth[4];
      final found = _matchers[reading]!.find([
        for (final word in recitation.heard)
          if (word.start >= lost.start && word.start < lost.end)
            HeardWord('ضضض', word.start, word.end)
          else
            word,
      ])!;
      expect(references(found), references(recitation.truth));
      expect(found.where((ayah) => ayah.isUncertain), [found[4]]);
      expect(found[4].start, lost.start);
      expect(found[4].end, lost.end);
    });

    test('an ayah that was not heard is added between its neighbours, '
        '${reading.label}', () {
      final recitation = Recitation(reading)..recite(67, 1, 10);
      final lost = recitation.truth[4];
      final found = _matchers[reading]!.find([
        for (final word in recitation.heard)
          if (word.start < lost.start || word.start >= lost.end) word,
      ])!;
      expect(references(found), references(recitation.truth));
      expect(found.where((ayah) => ayah.isUncertain), [found[4]]);
      expect(found[4].start, found[3].end);
      expect(found[4].end, found[5].start);
    });

    test('the first and the last ayah are found when they were misheard, '
        '${reading.label}', () {
      final words = Recitation(reading)
        ..say('سبح اسم ربك لعل الذي خلق فسوي والذي قدر فهدي')
        ..say('والذي اخرج المرعي فجعله غثاء احوي');
      final start = references(_matchers[reading]!.find(words.heard));
      expect(start, ['87:1', '87:2', '87:3', '87:4', '87:5']);

      final last = Recitation(reading)..recite(87, 10, 17);
      final count = last.heard.length;
      last
        ..say('انها لا نفي الصحف لاولي')
        ..say('واصحف ابرهيم وموسي صدق الله العظيم');
      final end = _matchers[reading]!.find(last.heard)!;
      expect(references(end), [
        for (var ayah = 10; ayah <= 19; ayah++) '87:$ayah',
      ]);
      expect(end.last.start, last.heard[count + 5].start);
      expect(end.last.end, last.heard[count + 7].end);
    });

    test('ayahs that the model wrote as one word are found, '
        '${reading.label}', () {
      final recitation = Recitation(reading)
        ..recite(113)
        ..say('قل اعوذ برب');
      final joinedStart = recitation.heard.last.end;
      final joinedEnd = joinedStart + const Duration(seconds: 3);
      final rest = Recitation(reading)..recite(114, 3);
      final found = _matchers[reading]!.find([
        ...recitation.heard,
        HeardWord('الناملكالنس', joinedStart, joinedEnd),
        for (final word in rest.heard) word.delayedBy(joinedEnd),
      ])!;
      final nas = found.where((ayah) => ayah.surah == 114).toList();
      expect(references(nas), [
        for (var ayah = 1; ayah <= 6; ayah++) '114:$ayah',
      ]);
      expect(nas[1].isUncertain, isTrue);
      expect(nas[1].start, greaterThan(joinedStart));
      expect(nas[1].end, lessThanOrEqualTo(joinedEnd));
    });

    test('what is not the Quran is not recognised, ${reading.label}', () {
      final random = Random(3);
      const letters = 'ابتثجحخدذرزسشصضطظعغفقكلمنهوي';
      String word() => [
        for (var i = 0; i < 2 + random.nextInt(5); i++)
          letters[random.nextInt(letters.length)],
      ].join();
      final speeches = [
        'السلام عليكم ورحمه الله وبركاته اليوم سوف نتحدث عن كيفيه تحضير '
            'القهوه في البيت من الاول الي الاخر ثم نشرب معا كل ما نريد '
            'ونتكلم عن اخبار العمل والسفر في هذا الصيف ان شاء الله',
        [for (var i = 0; i < 300; i++) word()].join(' '),
        'الله',
        '$istiadha $basmala',
      ];
      for (final speech in speeches) {
        final recitation = Recitation(reading)..say(speech);
        final found = _matchers[reading]!.find(recitation.heard);
        expect(found, isNull, reason: speech);
      }
      expect(_matchers[reading]!.find([]), isNull);
    });

    test('words of the other reading are found at the right place, '
        '${reading.label}', () {
      final other = Reading.values.firstWhere((r) => r != reading);
      for (final (surah, damage) in [(67, 0.06), (36, 0.06), (55, 0.0)]) {
        final recitation = Recitation(other)..recite(surah);
        final found = _matchers[reading]!.find(recitation.damaged(damage))!;
        expect({for (final ayah in found) ayah.surah}, {surah});
        final all = quranFiles[reading]!.ayahs.where((a) => a.surah == surah);
        expect(found.length, greaterThanOrEqualTo(all.length * 0.9));
      }
    });
  }

  test('it works in its own isolate', () async {
    final recitation = Recitation(Reading.hafs)..recite(112);
    final ayahs = quranFiles[Reading.hafs]!.ayahs;
    final found = await findAyahs(recitation.heard, ayahs);
    expect(references(found), ['112:1', '112:2', '112:3', '112:4']);
  });
}
