/// For example `03:25`.
String formatDuration(Duration d) =>
    '${_twoDigits(d.inMinutes)}:${_twoDigits(d.inSeconds % 60)}';

/// For example `03:25.4`.
String formatDurationWithMs(Duration d) =>
    '${formatDuration(d)}.${(d.inMilliseconds % 1000) ~/ 100}';

String _twoDigits(int number) => number.toString().padLeft(2, '0');
