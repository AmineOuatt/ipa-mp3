import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:mp3/models/models.dart';
import 'package:mp3/services/loudness.dart';
import 'package:mp3/services/recitation_analyser.dart';
import 'package:mp3/services/wav_file.dart';

import 'support/fake_analysis.dart';
import 'support/recitation.dart';

Duration ms(int milliseconds) => Duration(milliseconds: milliseconds);
Duration s(num seconds) => ms((seconds * 1000).round());

final audio = SavedAudioEntry(path: '/music/a.mp3', name: 'a');

/// The pieces of [sound], in seconds.
List<(double, double)> piecesOf(Uint8List sound, Directory folder) {
  final path = '${folder.path}/sound.wav';
  File(path).writeAsBytesSync(sound);
  return [
    for (final (from, to) in Loudness.ofFile(path).pieces())
      (from / WavFile.sampleRate, to / WavFile.sampleRate),
  ];
}

void main() {
  late Directory folder;
  setUp(() => folder = Directory.systemTemp.createTempSync('analysis'));
  tearDown(() => folder.deleteSync(recursive: true));

  Matcher problem(AnalysisProblem problem) => throwsA(
    isA<AnalysisException>().having((e) => e.problem, 'problem', problem),
  );

  group('cutting', () {
    test('it cuts at the pauses, and each piece starts where the last one '
        'ends', () {
      final sound = soundWith(
        length: s(70),
        pauses: [(s(5), s(6)), (s(18), s(19)), (s(38), s(39)), (s(60), s(61))],
      );
      final pieces = piecesOf(sound, folder);
      expect(pieces.first.$1, 0);
      expect(pieces.last.$2, 70);
      expect(pieces.length, 4);
      expect(pieces[0].$2, inInclusiveRange(18, 19));
      expect(pieces[1].$2, inInclusiveRange(38, 39));
      expect(pieces[2].$2, inInclusiveRange(60, 61));
      for (var i = 1; i < pieces.length; i++) {
        expect(pieces[i].$1, pieces[i - 1].$2);
      }
    });

    test('without any pause, it cuts at 28 seconds', () {
      final pieces = piecesOf(soundWith(length: s(60)), folder);
      expect(pieces, [(0, 28), (28, 56), (56, 60)]);
    });

    test('a short audio is one piece, and an empty one is none', () {
      expect(piecesOf(soundWith(length: ms(600)), folder), [(0, 0.6)]);
      expect(piecesOf(soundWith(length: ms(10)), folder), isEmpty);
    });
  });

  test('a word ends where the voice stops, not at its last letter', () {
    final path = '${folder.path}/sound.wav';
    File(path).writeAsBytesSync(
      soundWith(length: s(20), pauses: [(s(4), s(5)), (s(15), s(20))]),
    );
    final words = Loudness.ofFile(path).withRealEnds([
      HeardWord('held', s(2), s(3)),
      HeardWord('followed', s(5.1), s(6)),
      HeardWord('long', s(7), s(7.5)),
      HeardWord('last', s(14), s(14.2)),
    ]);
    expect(words[0].end.inMilliseconds, closeTo(4000, 60));
    expect(words[1].end, s(6.95));
    expect(words[2].end, s(12.45));
    expect(words[3].end.inMilliseconds, closeTo(15000, 60));
    expect(words.map((w) => w.start), [s(2), s(5.1), s(7), s(14)]);
  });

  test('the ayahs of a long audio have the right times, also when an ayah is '
      'cut in two', () async {
    // One word per second and no pause: a cut comes every 28 seconds.
    final recitation = Recitation(Reading.hafs)..recite(67, 1, 10);
    final converter = FakeConverter(
      soundWith(length: Duration(seconds: recitation.heard.length)),
    );
    final model = FakeModel(recitation.heard);
    final analyser = fakeAnalyser(converter, model, folder);
    final progress = <double>[];

    final heard = await analyser.listen(audio, onProgress: progress.add);
    final words = heard.words;
    expect(heard.length, Duration(seconds: words.length));
    expect(words.map((w) => w.text), recitation.heard.map((w) => w.text));
    expect(words.map((w) => w.start), recitation.heard.map((w) => w.start));
    expect(model.asked.length, greaterThan(3));
    expect(progress.first, 0);
    expect(progress.last, 1);
    expect(progress, [...progress]..sort());

    final found = await analyser.findIn(words, Reading.hafs);
    expect(found.map((a) => a.reference), [
      for (var ayah = 1; ayah <= 10; ayah++) '67:$ayah',
    ]);
    expect(found.map((a) => a.start), recitation.truth.map((a) => a.start));
    final cut = recitation.truth.where(
      (ayah) => ayah.start < s(28) && ayah.end > s(28),
    );
    expect(cut, isNotEmpty);

    expect(model.isClosed, isTrue);
    expect(folder.listSync(), isEmpty);
  });

  test('the other reading needs no second listening', () async {
    final recitation = Recitation(Reading.warsh)..recite(67);
    final model = FakeModel(recitation.heard);
    final analyser = fakeAnalyser(
      FakeConverter(
        soundWith(length: Duration(seconds: recitation.heard.length)),
      ),
      model,
      folder,
    );
    final words = (await analyser.listen(audio)).words;
    final asked = model.asked.length;
    final warsh = await analyser.findIn(words, Reading.warsh);
    final hafs = await analyser.findIn(words, Reading.hafs);
    expect(warsh.last.reference, '67:31');
    expect(hafs.last.reference, '67:30');
    expect(model.asked.length, asked);
  });

  test('cancel stops before the next piece, and leaves no file', () async {
    final model = FakeModel([]);
    final analyser = fakeAnalyser(
      FakeConverter(soundWith(length: s(120))),
      model,
      folder,
    );
    model.onListen = (part) => part == 2 ? analyser.cancel() : null;
    await expectLater(
      analyser.listen(audio),
      problem(AnalysisProblem.cancelled),
    );
    expect(model.asked.length, 2);
    expect(model.isClosed, isTrue);
    expect(folder.listSync(), isEmpty);

    // The next analysis works again.
    model.onListen = null;
    expect((await analyser.listen(audio)).words, isEmpty);
  });

  test('cancel also works while the audio is converted', () async {
    final converter = FakeConverter(soundWith(length: s(5)))
      ..wait = Completer();
    final analyser = fakeAnalyser(converter, FakeModel([]), folder);
    final result = expectLater(
      analyser.listen(audio),
      problem(AnalysisProblem.cancelled),
    );
    await Future<void>.delayed(ms(20));
    await analyser.cancel();
    await result;
    expect(folder.listSync(), isEmpty);
  });

  test('an error of the model, or a damaged file, is reported', () async {
    final converter = FakeConverter(soundWith(length: s(60)));
    final model = FakeModel([])
      ..onListen = (part) => part == 2 ? throw StateError('broken') : null;
    final analyser = fakeAnalyser(converter, model, folder);
    await expectLater(analyser.listen(audio), problem(AnalysisProblem.failed));
    expect(model.isClosed, isTrue);
    expect(folder.listSync(), isEmpty);

    converter.fails = true;
    await expectLater(analyser.listen(audio), problem(AnalysisProblem.failed));
    expect(folder.listSync(), isEmpty);
  });

  test('silence, and an audio shorter than a second', () async {
    final model = FakeModel([]);
    final converter = FakeConverter(
      soundWith(length: s(40), pauses: [(s(0), s(40))]),
    );
    final analyser = fakeAnalyser(converter, model, folder);
    for (final sound in [
      converter.sound,
      soundWith(length: ms(400)),
      soundWith(length: Duration.zero),
    ]) {
      converter.sound = sound;
      final words = (await analyser.listen(audio)).words;
      expect(words, isEmpty);
      await expectLater(
        analyser.findIn(words, Reading.hafs),
        problem(AnalysisProblem.notRecognised),
      );
    }
  });

  test('an audio that plays from the internet must be downloaded', () async {
    final analyser = fakeAnalyser(
      FakeConverter(soundWith(length: s(5))),
      FakeModel([]),
      folder,
    );
    await expectLater(
      analyser.listen(
        SavedAudioEntry(path: 'https://example.com/1.mp3', name: 'b'),
      ),
      problem(AnalysisProblem.isOnline),
    );
  });
}
