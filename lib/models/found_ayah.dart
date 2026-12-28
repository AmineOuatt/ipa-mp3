/// An ayah that was heard in an audio. A list of them is in the order of the
/// audio: an ayah that the reciter repeats comes twice.
class FoundAyah {
  const FoundAyah({
    required this.surah,
    required this.number,
    required this.start,
    required this.end,
    this.isUncertain = false,
  });

  final int surah;
  final int number;
  final Duration start;
  final Duration end;

  /// It was not heard well. Its time is between those of its neighbours.
  final bool isUncertain;

  String get reference => '$surah:$number';

  FoundAyah endingAt(Duration end) => FoundAyah(
    surah: surah,
    number: number,
    start: start,
    end: end,
    isUncertain: isUncertain,
  );

  @override
  String toString() => '$reference $start - $end';
}
