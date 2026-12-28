import 'package:mp3/models/models.dart';
import 'package:mp3/services/auto_segments.dart';

import 'quran_files.dart';
import 'recitation.dart';
import 'samples.dart';

/// Hizb 57, with 25 words per second.
List<FoundAyah> hizb57Ayahs(Reading reading) {
  final recitation = Recitation(reading);
  for (var surah = 67; surah <= 71; surah++) {
    recitation.recite(surah);
  }
  return [
    for (final ayah in recitation.truth)
      FoundAyah(
        surah: ayah.surah,
        number: ayah.number,
        start: ayah.start * 0.04,
        end: ayah.end * 0.04,
      ),
  ];
}

/// What the library keeps of an audio of Hizb 57 that was split.
Map<String, dynamic> splitAudioEntry(
  String name,
  Reading reading, {
  List<Map<String, dynamic>> own = const [],
}) {
  final ayahs = hizb57Ayahs(reading);
  final segments = makeSegments(
    found: ayahs,
    quran: quranFiles[reading]!,
    kinds: SegmentKind.values.toSet(),
    audioLength: const Duration(seconds: 60),
    nameOf: (kind, number) => '${kind.name} $number',
    now: DateTime(2026),
  );
  return audio(
    name,
    segments: [...own, for (final segment in segments) segment.toJson()],
  )..['ayahs'] = AudioAyahs(reading, {reading: ayahs}).toJson();
}
