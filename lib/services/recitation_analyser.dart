import 'dart:io';
import 'dart:isolate';

import 'package:path_provider/path_provider.dart';

import '../models/models.dart';
import 'audio_converter.dart';
import 'ayah_matcher.dart';
import 'loudness.dart';
import 'quran_data.dart';
import 'recitation_model.dart';
import 'wav_file.dart';

/// Why an audio could not be split.
enum AnalysisProblem {
  /// It plays from the internet. It must be downloaded first.
  isOnline,

  /// What was heard is not the Quran, or not clear enough.
  notRecognised,

  /// The user stopped it.
  cancelled,

  /// Anything else: a damaged file, a full phone...
  failed,
}

class AnalysisException implements Exception {
  const AnalysisException(this.problem, [this.cause]);

  final AnalysisProblem problem;
  final Object? cause;

  @override
  String toString() => 'AnalysisException: ${problem.name} ${cause ?? ''}';
}

/// The analyser of the app. The tests replace it.
RecitationAnalyser appAnalyser = RecitationAnalyser();

/// Listens to one audio and finds its ayahs. Everything happens on the phone.
class RecitationAnalyser {
  RecitationAnalyser({
    AudioConverter? converter,
    this.openModel = SherpaRecitationModel.open,
    this.temporaryFolder = getTemporaryDirectory,
    this.loadQuran = QuranData.load,
  }) : _converter = converter ?? FfmpegConverter();

  final AudioConverter _converter;
  final Future<RecitationModel> Function() openModel;
  final Future<Directory> Function() temporaryFolder;
  final Future<QuranData> Function(Reading reading) loadQuran;
  bool _isCancelled = false;

  /// The words of [audio], with their times. [onProgress] gets a number from 0
  /// to 1. This is the slow part, and does not depend on the reading.
  Future<HeardAudio> listen(
    SavedAudioEntry audio, {
    void Function(double progress)? onProgress,
  }) async {
    if (audio.isOnline) {
      throw const AnalysisException(AnalysisProblem.isOnline);
    }

    _isCancelled = false;
    Directory? folder;
    RecitationModel? model;
    try {
      onProgress?.call(0);
      folder = Directory('${(await temporaryFolder()).path}/auto-split');
      // Files that stayed there when the app was closed during an analysis.
      await _delete(folder);
      await folder.create(recursive: true);

      final wav = '${folder.path}/audio.wav';
      await _converter.toWav(audio.path, wav);
      _stopIfCancelled();
      final (loudness, pieces) = await _measure(wav);
      _stopIfCancelled();
      if (pieces.isEmpty) return HeardAudio([], loudness.length);

      model = await openModel();
      final words = <HeardWord>[];
      for (final (from, to) in pieces) {
        _stopIfCancelled();
        final start = Duration(
          microseconds:
              from * Duration.microsecondsPerSecond ~/ WavFile.sampleRate,
        );
        final heard = await model.listen(wav, from, to);
        words.addAll(heard.map((word) => word.delayedBy(start)));
        onProgress?.call(to / pieces.last.$2);
      }
      _stopIfCancelled();
      return HeardAudio(loudness.withRealEnds(words), loudness.length);
    } on AnalysisException {
      rethrow;
    } catch (e) {
      throw AnalysisException(
        // FFmpeg also fails when it is stopped.
        _isCancelled ? AnalysisProblem.cancelled : AnalysisProblem.failed,
        e,
      );
    } finally {
      await model?.close();
      if (folder != null) await _delete(folder);
    }
  }

  static Future<(Loudness, List<(int, int)>)> _measure(String wav) =>
      Isolate.run(() {
        final loudness = Loudness.ofFile(wav);
        return (loudness, loudness.pieces());
      });

  /// Stops [listen], which then fails with [AnalysisProblem.cancelled].
  Future<void> cancel() async {
    _isCancelled = true;
    await _converter.cancel();
  }

  void _stopIfCancelled() {
    if (_isCancelled) throw const AnalysisException(AnalysisProblem.cancelled);
  }

  static Future<void> _delete(Directory folder) async {
    try {
      if (await folder.exists()) await folder.delete(recursive: true);
    } on FileSystemException {
      // The next analysis tries again.
    }
  }

  /// The ayahs in [words], in the text of [reading]. It takes a moment, so the
  /// user can change the reading without listening again.
  Future<List<FoundAyah>> findIn(List<HeardWord> words, Reading reading) async {
    final quran = await loadQuran(reading);
    final ayahs = await findAyahs(words, quran.ayahs);
    if (ayahs == null) {
      throw const AnalysisException(AnalysisProblem.notRecognised);
    }
    return ayahs;
  }
}
