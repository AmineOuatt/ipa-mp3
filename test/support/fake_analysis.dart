import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:mp3/models/models.dart';
import 'package:mp3/services/audio_converter.dart';
import 'package:mp3/services/recitation_analyser.dart';
import 'package:mp3/services/recitation_model.dart';
import 'package:mp3/services/wav_file.dart';

import 'quran_files.dart';
import 'wav.dart';

/// A recording of [length] with a voice everywhere, except in [pauses].
Uint8List soundWith({
  required Duration length,
  List<(Duration, Duration)> pauses = const [],
}) {
  const perMillisecond = WavFile.sampleRate ~/ 1000;
  final samples = Int16List(length.inMilliseconds * perMillisecond);
  for (var i = 0; i < samples.length; i++) {
    samples[i] = (8000 * sin(i * 0.3)).round();
  }
  for (final (start, end) in pauses) {
    samples.fillRange(
      start.inMilliseconds * perMillisecond,
      min(end.inMilliseconds * perMillisecond, samples.length),
      0,
    );
  }
  return wavBytes(samples);
}

/// Gives [sound] for any audio.
class FakeConverter implements AudioConverter {
  FakeConverter(this.sound);

  Uint8List sound;
  bool fails = false;

  /// To keep [toWav] waiting.
  Completer<void>? wait;

  @override
  Future<void> toWav(String source, String target) async {
    await wait?.future;
    if (fails) throw Exception('damaged file');
    File(target).writeAsBytesSync(sound);
  }

  @override
  Future<void> cancel() async {
    if (wait?.isCompleted == false) wait!.completeError('stopped');
  }
}

/// Hears [words], whose times are those of the whole audio.
class FakeModel implements RecitationModel {
  FakeModel(this.words);

  List<HeardWord> words;

  /// The parts that were asked for, in samples.
  final asked = <(int, int)>[];
  bool isClosed = false;

  /// Called before each answer. It can wait, or throw.
  FutureOr<void> Function(int part)? onListen;

  @override
  Future<List<HeardWord>> listen(String wavPath, int from, int to) async {
    asked.add((from, to));
    await onListen?.call(asked.length);
    Duration timeOf(int sample) =>
        Duration(microseconds: sample * 1000000 ~/ WavFile.sampleRate);
    return [
      for (final word in words)
        if (word.start >= timeOf(from) && word.start < timeOf(to))
          word.delayedBy(-timeOf(from)),
    ];
  }

  @override
  Future<void> close() async => isClosed = true;
}

RecitationAnalyser fakeAnalyser(
  FakeConverter converter,
  FakeModel model,
  Directory folder,
) => RecitationAnalyser(
  converter: converter,
  openModel: () async => model,
  temporaryFolder: () async => folder,
  loadQuran: (reading) async => quranFiles[reading]!,
);
