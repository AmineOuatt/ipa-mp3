import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mp3/models/models.dart';
import 'package:mp3/services/audio_library.dart';
import 'package:mp3/services/auto_segments.dart';

import 'support/quran_files.dart';
import 'support/recitation.dart';
import 'support/samples.dart';

/// The segments of what [recite] recites, one word per second.
({List<LoopBookmark> segments, AudioAyahs ayahs, Duration length}) split(
  Reading reading,
  Set<SegmentKind> kinds,
  void Function(Recitation recitation) recite,
) {
  final recitation = Recitation(reading);
  recite(recitation);
  final length = recitation.heard.last.end;
  return (
    segments: makeSegments(
      found: recitation.truth,
      quran: quranFiles[reading]!,
      kinds: kinds,
      audioLength: length,
      nameOf: (kind, number) => '${kind.name} $number',
      now: DateTime(2026),
    ),
    ayahs: AudioAyahs(reading, {reading: recitation.truth}),
    length: length,
  );
}

extension
    on ({List<LoopBookmark> segments, AudioAyahs ayahs, Duration length}) {
  /// For example `page 562: 67:1 to 67:12`.
  List<String> of(SegmentKind kind) => [
    for (final s in segments.where((s) => s.kind == kind))
      '${s.name}: ${_ayahsOf(s)}',
  ];

  String _ayahsOf(LoopBookmark s) {
    final found = ayahs.between(s.reading!, s.start, s.end);
    final (first, last) = limitsOf(found)!;
    return '${first.reference} to ${last.reference}';
  }
}

void hizb57(Recitation recitation) {
  for (var surah = 67; surah <= 71; surah++) {
    recitation.recite(surah);
  }
}

void suwar(Recitation recitation, int from, int to) {
  for (var surah = from; surah <= to; surah++) {
    recitation
      ..say(basmala)
      ..recite(surah);
  }
}

void main() {
  final all = SegmentKind.values.toSet();

  test('Hizb 57 in Hafs', () {
    final result = split(Reading.hafs, all, hizb57);
    expect(result.of(SegmentKind.juz), ['juz 29: 67:1 to 71:28']);
    expect(result.of(SegmentKind.hizb), ['hizb 57: 67:1 to 71:28']);
    expect(result.of(SegmentKind.nisf), [
      'nisf 113: 67:1 to 68:52',
      'nisf 114: 69:1 to 71:28',
    ]);
    expect(result.of(SegmentKind.rub), [
      'rub 225: 67:1 to 67:30',
      'rub 226: 68:1 to 68:52',
      'rub 227: 69:1 to 70:18',
      'rub 228: 70:19 to 71:28',
    ]);
    final pages = result.of(SegmentKind.page);
    expect(pages.length, 10);
    expect(pages.first, 'page 562: 67:1 to 67:12');
    expect(pages.last, startsWith('page 571:'));
    expect(pages.last, endsWith('to 71:28'));
  });

  test('Hizb 57 in Warsh', () {
    final result = split(Reading.warsh, all, hizb57);
    final last = quranFiles[Reading.warsh]!.ayahs
        .lastWhere((ayah) => ayah.surah == 71)
        .reference;
    expect(result.of(SegmentKind.juz), ['juz 29: 67:1 to $last']);
    expect(result.of(SegmentKind.hizb), ['hizb 57: 67:1 to $last']);
    expect(result.of(SegmentKind.nisf), [
      'nisf 113: 67:1 to 69:17',
      'nisf 114: 69:18 to $last',
    ]);
    expect(result.of(SegmentKind.rub), [
      'rub 225: 67:1 to 68:18',
      'rub 226: 68:19 to 69:17',
      'rub 227: 69:18 to 70:39',
      'rub 228: 70:40 to $last',
    ]);
    final pages = result.of(SegmentKind.page);
    expect(pages.length, 10);
    expect(pages.first, 'page 562: 67:1 to 67:13');
  });

  for (final reading in Reading.values) {
    test('all of juz 30, ${reading.label}', () {
      final result = split(reading, {
        SegmentKind.juz,
        SegmentKind.hizb,
      }, (r) => suwar(r, 78, 114));
      expect(result.of(SegmentKind.juz).length, 1);
      expect(result.of(SegmentKind.hizb).length, 2);
      expect(result.segments.map((s) => s.name), [
        'juz 30',
        'hizb 59',
        'hizb 60',
      ]);
    });

    test('hizb 58 and 59 belong to two juz, ${reading.label}', () {
      final result = split(reading, all, (r) => suwar(r, 72, 86));
      final [juz29, juz30] = result.of(SegmentKind.juz);
      expect(juz29, startsWith('juz 29: 72:1 to 77:'));
      expect(juz30, startsWith('juz 30: 78:1 to 86:'));
      expect(result.of(SegmentKind.hizb).length, 2);
    });

    test('suwar on the same page make one segment, ${reading.label}', () {
      final result = split(reading, {
        SegmentKind.page,
      }, (r) => suwar(r, 112, 114));
      expect(result.of(SegmentKind.page), ['page 604: 112:1 to 114:6']);
    });
  }

  test('a recording that starts inside a rub\' gives a part of it', () {
    final result = split(Reading.hafs, {SegmentKind.rub}, (r) {
      r
        ..recite(67, 20)
        ..recite(68, 1, 10);
    });
    expect(result.of(SegmentKind.rub), [
      'rub 225: 67:20 to 67:30',
      'rub 226: 68:1 to 68:10',
    ]);
  });

  test('a segment ends 200 ms after its last ayah, but not in the next one, '
      'and not after the audio', () {
    FoundAyah ayah(int number, int start, int end) => FoundAyah(
      surah: 67,
      number: number,
      start: Duration(milliseconds: start),
      end: Duration(milliseconds: end),
    );
    // Page 562 ends at 67:12.
    List<int> endsOf(int nextStart, int audioLength) => [
      for (final group in groupAyahs(
        [ayah(11, 0, 900), ayah(12, 1000, 2000), ayah(13, nextStart, 9000)],
        quranFiles[Reading.hafs]!,
        SegmentKind.page,
        audioLength: Duration(milliseconds: audioLength),
      ))
        group.end.inMilliseconds,
    ];
    expect(endsOf(3000, 10000), [2200, 9200]);
    expect(endsOf(2100, 9100), [2100, 9100]);
    expect(endsOf(2000, 9000), [2000, 9000]);
  });

  test('a reciter who goes back to repeat does not make a page twice', () {
    final result = split(Reading.hafs, {SegmentKind.page}, (r) {
      r
        ..recite(67, 1, 13)
        ..recite(67, 12, 26);
    });
    expect(result.of(SegmentKind.page), [
      'page 562: 67:1 to 67:13',
      'page 563: 67:13 to 67:26',
    ]);
    final [first, second] = result.segments;
    expect(second.start, greaterThanOrEqualTo(first.end));

    // But a page that is recited twice from its beginning is there twice.
    final twice = split(Reading.hafs, {SegmentKind.page}, (r) {
      r
        ..recite(67, 1, 26)
        ..recite(67, 1, 26);
    });
    expect(twice.segments.map((s) => s.name), [
      'page 562',
      'page 563',
      'page 562',
      'page 563',
    ]);
  });

  test('the ids hold the kind, and are all different', () {
    final segments = split(Reading.hafs, all, hizb57).segments;
    expect(segments.length, 1 + 1 + 2 + 4 + 10);
    expect(segments.map((s) => s.id).toSet().length, segments.length);
    final time = DateTime(2026).millisecondsSinceEpoch;
    expect(segments.first.id, 'auto-juz-$time-1');
    expect(segments.last.id, 'auto-page-$time-18');

    LoopBookmark own(String id) =>
        LoopBookmark(id: id, name: '', start: second, end: second);
    expect(own('1766900000000').kind, isNull);
    expect(own('auto-other-1-1').kind, isNull);
    expect(own('auto').kind, isNull);
  });

  test('doing it again replaces the same kind only, in either reading', () {
    final mine = LoopBookmark(
      id: '1',
      name: 'mine',
      start: second,
      end: second,
    );
    final pages = split(Reading.hafs, {SegmentKind.page}, hizb57).segments;
    final rub = split(Reading.hafs, {SegmentKind.rub}, hizb57).segments;
    var segments = replaceSegments([mine], pages);
    segments = replaceSegments(segments, rub);
    expect(segments, [mine, ...pages, ...rub]);

    final warsh = split(Reading.warsh, {SegmentKind.page}, hizb57).segments;
    expect(replaceSegments(segments, warsh), [mine, ...rub, ...warsh]);
  });

  test('everything is still there after closing the app', () async {
    SharedPreferences.setMockInitialValues(
      phone([
        audio('Hizb 57', segments: [segment('mine', 1, 2)]),
      ]),
    );
    final library = AudioLibrary();
    await library.load();
    final result = split(Reading.warsh, all, hizb57);
    final path = library.audios.single.path;
    final isSaved = await library.update(path, (audio) {
      audio
        ..segments = replaceSegments(audio.segments, result.segments)
        ..ayahs = result.ayahs;
    });
    expect(isSaved, isTrue);
    expect(await library.update('/gone.mp3', (_) => fail('no')), isFalse);

    final opened = AudioLibrary();
    await opened.load();
    final saved = opened.audios.single;
    expect(saved.segments.first.name, 'mine');
    expect(saved.segments.first.reading, isNull);
    expect(saved.segments.length, 19);
    expect(saved.segments.last.kind, SegmentKind.page);
    expect(saved.segments.last.reading, Reading.warsh);
    expect(saved.ayahs!.reading, Reading.warsh);
    expect(saved.ayahs!.of(Reading.hafs), isEmpty);
    expect(
      saved.ayahs!.of(Reading.warsh).map((ayah) => '$ayah'),
      result.ayahs.of(Reading.warsh).map((ayah) => '$ayah'),
    );
  });

  test('both readings are kept, and ayahs heard badly stay marked', () {
    const sure = FoundAyah(
      surah: 1,
      number: 1,
      start: Duration.zero,
      end: second,
    );
    const unsure = FoundAyah(
      surah: 1,
      number: 2,
      start: second,
      end: Duration(seconds: 2),
      isUncertain: true,
    );
    final saved = AudioAyahs(Reading.hafs, {
      Reading.hafs: [sure, unsure],
    }).adding(Reading.warsh, [sure]);
    final opened = AudioAyahs.fromJson(jsonDecode(jsonEncode(saved)))!;
    expect(opened.reading, Reading.warsh);
    expect(opened.of(Reading.warsh).length, 1);
    expect(opened.of(Reading.hafs).map((a) => a.isUncertain), [false, true]);
  });

  test('a library of the old version still opens, and damaged ayahs do not '
      'lose the audio', () async {
    final damaged = audio('damaged')..['ayahs'] = {'reading': 'other'};
    final wrong = audio('wrong')
      ..['ayahs'] = {
        'reading': 'hafs',
        'hafs': [
          [1, 'x'],
        ],
      };
    SharedPreferences.setMockInitialValues(
      phone([
        audio('old', segments: [segment('mine', 1, 2)]),
        damaged,
        wrong,
      ]),
    );
    final library = AudioLibrary();
    await library.load();
    expect(library.audios.length, 3);
    expect(library.audios.map((a) => a.ayahs), [null, null, null]);
    expect(
      library.find('/music/old.mp3')!.toJson().containsKey('ayahs'),
      isFalse,
    );
  });
}
