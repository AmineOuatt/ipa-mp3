/// A word that the speech model heard, without harakat.
class HeardWord {
  const HeardWord(this.text, this.start, this.end);

  final String text;

  /// When its first letter is said.
  final Duration start;

  /// When its last letter begins. The voice goes on a little after it.
  final Duration end;

  HeardWord delayedBy(Duration time) =>
      HeardWord(text, start + time, end + time);

  @override
  String toString() => '$text ($start)';
}

/// Everything that was heard in an audio, and how long the audio is.
class HeardAudio {
  const HeardAudio(this.words, this.length);

  final List<HeardWord> words;
  final Duration length;
}
