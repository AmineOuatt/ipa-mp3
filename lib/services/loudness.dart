import 'dart:math';
import 'dart:typed_data';

import '../models/heard_word.dart';
import 'wav_file.dart';

/// How loud a recording is, measured every 20 ms. It finds the pauses of the
/// reciter: where to cut the audio, and where the voice really ends.
class Loudness {
  Loudness(this._energies) {
    _forCuts = _decibels(15);
    _forEnds = _decibels(5);
    _voiceForCuts = _loudLevel(_forCuts);
    _voiceForEnds = _loudLevel(_forEnds);
  }

  static const frame = Duration(milliseconds: 20);
  static const _frameSamples = WavFile.sampleRate ~/ 50;
  static const _second = 50;

  /// The model works best with pieces of this length.
  static const _shortest = 10 * _second;
  static const _longest = 25 * _second;

  /// Where to cut when there is no pause at all.
  static const _withoutPause = 28 * _second;

  /// A pause is this much quieter than the voice, in decibels.
  static const _pauseGap = 15;

  /// The voice has ended when it is this much quieter, for this long. The
  /// echo of a mosque is louder, and still belongs to the ayah.
  static const _silenceGap = 25;
  static const _silenceFrames = 12;

  /// The longest that a voice may go on after its last letter.
  static const _longestEnd = 5 * _second;

  final Float64List _energies;
  late final Float64List _forCuts;
  late final Float64List _forEnds;
  late final double _voiceForCuts;
  late final double _voiceForEnds;

  /// Reads the whole file, 10 seconds at a time.
  static Loudness ofFile(String wavPath) {
    final file = WavFile.open(wavPath);
    try {
      final energies = Float64List(file.length ~/ _frameSamples);
      const step = 10 * _second;
      for (var first = 0; first < energies.length; first += step) {
        final last = min(first + step, energies.length);
        final samples = file.read(first * _frameSamples, last * _frameSamples);
        for (var i = first; i < last; i++) {
          final from = (i - first) * _frameSamples;
          var sum = 0.0;
          for (var s = from; s < from + _frameSamples; s++) {
            sum += samples[s] * samples[s];
          }
          energies[i] = sum / _frameSamples;
        }
      }
      return Loudness(energies);
    } finally {
      file.close();
    }
  }

  /// How long the recording is.
  Duration get length => frame * _energies.length;

  /// The volume of each frame, averaged with those around it.
  Float64List _decibels(int width) {
    final result = Float64List(_energies.length);
    final half = width ~/ 2;
    var sum = 0.0;
    for (var i = -half; i < result.length; i++) {
      if (i + half < _energies.length) sum += _energies[i + half];
      if (i - half - 1 >= 0) sum -= _energies[i - half - 1];
      if (i >= 0) result[i] = 10 * log(max(sum, 0) / width + 1e-10) / ln10;
    }
    return result;
  }

  /// The volume that a quarter of the recording is above: the voice.
  static double _loudLevel(Float64List decibels) {
    if (decibels.isEmpty) return 0;
    final sorted = Float64List.fromList(decibels)..sort();
    return sorted[(sorted.length - 1) * 3 ~/ 4];
  }

  /// Cuts the audio at its quietest pauses. Each piece goes from a sample up
  /// to another one.
  List<(int, int)> pieces() {
    final count = _energies.length;
    final cuts = [0];
    while (count - cuts.last > _longest) {
      var quietest = cuts.last + _shortest;
      for (var i = quietest; i < cuts.last + _longest; i++) {
        if (_forCuts[i] < _forCuts[quietest]) quietest = i;
      }
      final isPause = _forCuts[quietest] < _voiceForCuts - _pauseGap;
      cuts.add(isPause ? quietest : min(cuts.last + _withoutPause, count));
    }
    if (cuts.last < count) cuts.add(count);
    return [
      for (var i = 1; i < cuts.length; i++)
        (cuts[i - 1] * _frameSamples, cuts[i] * _frameSamples),
    ];
  }

  /// The model gives the time of the last letter, but a reciter holds it. This
  /// moves the end of every word to where the voice stops, or to just before
  /// the next word.
  List<HeardWord> withRealEnds(List<HeardWord> words) => [
    for (var i = 0; i < words.length; i++)
      HeardWord(
        words[i].text,
        words[i].start,
        _endOfVoice(
          words[i].end,
          i + 1 < words.length ? words[i + 1].start : null,
        ),
      ),
  ];

  Duration _endOfVoice(Duration lastLetter, Duration? nextWord) {
    final first = lastLetter.inMilliseconds ~/ frame.inMilliseconds;
    final limit = min(
      first + _longestEnd,
      nextWord == null
          ? _energies.length
          : nextWord.inMilliseconds ~/ frame.inMilliseconds,
    );
    var silent = 0;
    for (var i = first; i < limit; i++) {
      silent = _forEnds[i] <= _voiceForEnds - _silenceGap ? silent + 1 : 0;
      if (silent == _silenceFrames) {
        return _latest(lastLetter, frame * (i + 1 - _silenceFrames));
      }
    }
    final end = frame * limit;
    return _latest(
      lastLetter,
      nextWord == null ? end : end - const Duration(milliseconds: 50),
    );
  }

  static Duration _latest(Duration a, Duration b) => a > b ? a : b;
}
