import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/models.dart';
import '../../services/auto_segments.dart';
import '../../services/quran_data.dart';
import '../../services/recitation_analyser.dart';

/// What the user chose: the mushaf to follow, and how to split.
typedef SplitChoice = ({Reading reading, Set<SegmentKind> kinds});

/// The ayahs that were found in an audio, before they are saved.
class SplitResult {
  SplitResult({
    required this.audio,
    required this.quran,
    required this.ayahs,
    required this.audioLength,
  });

  final SavedAudioEntry audio;
  final QuranData quran;
  final List<FoundAyah> ayahs;
  final Duration audioLength;

  late final Map<SegmentKind, int> counts = {
    for (final kind in SegmentKind.values)
      kind: groupAyahs(ayahs, quran, kind, audioLength: audioLength).length,
  };

  /// How many segments the chosen [kinds] make.
  int countOf(Set<SegmentKind> kinds) =>
      kinds.fold(0, (total, kind) => total + counts[kind]!);
}

/// Finds the ayahs of one audio at a time. The user can do something else
/// meanwhile, and open another audio.
class AutoSplitController extends ChangeNotifier {
  AutoSplitController(this._analyser);

  static const _readingKey = 'splitReading';
  static const _kindsKey = 'splitKinds';

  final RecitationAnalyser _analyser;
  SavedAudioEntry? _audio;
  double _progress = 0;
  bool _isDisposed = false;

  /// What was heard in the last audio. It is kept, so that another division,
  /// or the other reading, does not need to listen again.
  ({String path, HeardAudio heard})? _last;

  /// The audio that is being analysed, or null.
  SavedAudioEntry? get audio => _audio;

  /// From 0 to 1.
  double get progress => _progress;

  /// Returns null if the user cancels. Throws an [AnalysisException].
  Future<SplitResult?> findAyahs(SavedAudioEntry audio, Reading reading) async {
    if (_audio != null) return null;
    _audio = audio;
    _setProgress(0);
    try {
      var heard = _last?.path == audio.path ? _last!.heard : null;
      if (heard == null) {
        heard = await _analyser.listen(audio, onProgress: _setProgress);
        _last = (path: audio.path, heard: heard);
      }
      return SplitResult(
        audio: audio,
        quran: await _analyser.loadQuran(reading),
        ayahs: await _analyser.findIn(heard.words, reading),
        audioLength: heard.length,
      );
    } on AnalysisException catch (e) {
      debugPrint('$e');
      if (e.problem == AnalysisProblem.cancelled) return null;
      rethrow;
    } finally {
      _audio = null;
      _notify();
    }
  }

  Future<void> cancel() => _analyser.cancel();

  void _setProgress(double progress) {
    _progress = progress;
    _notify();
  }

  void _notify() {
    if (!_isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    if (_audio != null) cancel();
    super.dispose();
  }

  /// What to select for [audio]: the reading of its reciter if it is known,
  /// and for the rest the last choice of the user.
  static Future<SplitChoice> firstChoice(SavedAudioEntry audio) async {
    final prefs = await SharedPreferences.getInstance();
    final kinds = prefs.getStringList(_kindsKey) ?? const [];
    return (
      reading:
          audio.sourceReading ??
          Reading.fromName(prefs.getString(_readingKey)) ??
          Reading.hafs,
      kinds: {
        for (final kind in SegmentKind.values)
          if (kinds.contains(kind.name)) kind,
      },
    );
  }

  static Future<void> remember(SplitChoice choice) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_readingKey, choice.reading.name);
    await prefs.setStringList(_kindsKey, [
      for (final kind in choice.kinds) kind.name,
    ]);
  }
}
