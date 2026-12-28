import 'found_ayah.dart';
import 'reading.dart';

/// The ayahs of an audio with their times, saved after it was split. The
/// mushaf follows the recitation with them.
class AudioAyahs {
  AudioAyahs(this.reading, this._ayahs);

  /// The reading that the user chose last.
  final Reading reading;

  /// An audio can be split in both readings.
  final Map<Reading, List<FoundAyah>> _ayahs;

  List<FoundAyah> of(Reading reading) => _ayahs[reading] ?? const [];

  AudioAyahs adding(Reading reading, List<FoundAyah> ayahs) =>
      AudioAyahs(reading, {..._ayahs, reading: ayahs});

  /// The ayahs that are recited from [start] to [end]. One that is only
  /// touched by it does not count.
  List<FoundAyah> between(Reading reading, Duration start, Duration end) => [
    for (final ayah in of(reading))
      if (_shared(ayah, start, end) >= _least(ayah)) ayah,
  ];

  /// The place in [of] of the ayah that is recited at [position]. In a pause it
  /// is the one before it. Returns null before the first ayah.
  int? at(Reading reading, Duration position) {
    final ayahs = of(reading);
    var from = 0;
    var to = ayahs.length;
    while (from < to) {
      final middle = (from + to) ~/ 2;
      ayahs[middle].start <= position ? from = middle + 1 : to = middle;
    }
    return from == 0 ? null : from - 1;
  }

  static Duration _shared(FoundAyah ayah, Duration start, Duration end) =>
      (ayah.end < end ? ayah.end : end) -
      (ayah.start > start ? ayah.start : start);

  static Duration _least(FoundAyah ayah) {
    const enough = Duration(seconds: 1);
    final half = (ayah.end - ayah.start) ~/ 2;
    return half < enough ? half : enough;
  }

  Map<String, dynamic> toJson() => {
    'reading': reading.name,
    // Short, because a long audio has hundreds of ayahs.
    for (final MapEntry(key: reading, value: ayahs) in _ayahs.entries)
      reading.name: [
        for (final ayah in ayahs)
          [
            ayah.surah,
            ayah.number,
            ayah.start.inMilliseconds,
            ayah.end.inMilliseconds,
            if (ayah.isUncertain) 1,
          ],
      ],
  };

  /// Returns null if [json] is missing or damaged: the audio can be split
  /// again, and must still open.
  static AudioAyahs? fromJson(Object? json) {
    try {
      if (json is! Map<String, dynamic>) return null;
      return AudioAyahs(Reading.fromName(json['reading'])!, {
        for (final reading in Reading.values)
          if (json[reading.name] case final List ayahs)
            reading: [
              for (final [
                    int surah,
                    int number,
                    int start,
                    int end,
                    ...uncertain,
                  ]
                  in ayahs)
                FoundAyah(
                  surah: surah,
                  number: number,
                  start: Duration(milliseconds: start),
                  end: Duration(milliseconds: end),
                  isUncertain: uncertain.isNotEmpty,
                ),
            ],
      });
    } catch (_) {
      return null;
    }
  }
}
