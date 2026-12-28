import 'dart:math';

import 'package:mp3/models/models.dart';
import 'package:mp3/services/quran_text.dart';

import 'quran_files.dart';

const istiadha = 'اعوذ بالله من الشيطان الرجيم';
const basmala = 'بسم الله الرحمن الرحيم';

/// What the speech model would hear if someone recited: one word per second.
class Recitation {
  Recitation(this.reading);

  final Reading reading;
  final List<HeardWord> heard = [];

  /// The ayahs that were recited, with their real times.
  final List<FoundAyah> truth = [];

  void say(String text) {
    for (final word in text.split(' ')) {
      final start = Duration(seconds: heard.length);
      heard.add(
        HeardWord(word, start, start + const Duration(milliseconds: 800)),
      );
    }
  }

  void recite(int surah, [int from = 1, int? to]) {
    for (final ayah in quranFiles[reading]!.ayahs) {
      if (ayah.surah != surah || ayah.number < from) continue;
      if (to != null && ayah.number > to) continue;
      final first = heard.length;
      say(cleanWords(ayah.text).join(' '));
      truth.add(
        FoundAyah(
          surah: surah,
          number: ayah.number,
          start: heard[first].start,
          end: heard.last.end,
        ),
      );
    }
  }

  /// The words after [share] of them were misheard: some are lost, some have
  /// another letter, and some are cut in two.
  List<HeardWord> damaged(double share, {int seed = 7}) {
    final random = Random(seed);
    final result = <HeardWord>[];
    for (final word in heard) {
      if (random.nextDouble() >= share) {
        result.add(word);
        continue;
      }
      final cut = 1 + random.nextInt(max(1, word.text.length - 1));
      final start = word.text.substring(0, min(cut, word.text.length));
      final end = word.text.substring(min(cut, word.text.length));
      switch (random.nextInt(3)) {
        case 0:
          break;
        case 1:
          result.add(HeardWord('$startض$end', word.start, word.end));
        case 2:
          result.add(HeardWord(start, word.start, word.start));
          if (end.isNotEmpty) result.add(HeardWord(end, word.end, word.end));
      }
    }
    return result;
  }
}
