/// How far [time] is in an audio that lasts [total], from 0 to 1.
/// Returns [ifEmpty] when there is no audio.
double fractionOf(Duration time, Duration total, {double ifEmpty = 0}) =>
    total.inMilliseconds > 0
    ? time.inMilliseconds / total.inMilliseconds
    : ifEmpty;

/// The opposite of [fractionOf].
Duration timeAt(double fraction, Duration total) =>
    Duration(milliseconds: (total.inMilliseconds * fraction).toInt());
