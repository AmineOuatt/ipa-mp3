import 'reading.dart';
import 'segment_kind.dart';

class LoopBookmark {
  final String id;
  String name;
  Duration start;
  Duration end;

  /// The reading that an automatic segment was made with.
  final Reading? reading;

  LoopBookmark({
    required this.id,
    required this.name,
    required this.start,
    required this.end,
    this.reading,
  });

  /// What this segment is a part of, or null if the user made it. It is
  /// written in the id: `auto-page-<time>-<number>`.
  SegmentKind? get kind => switch (id.split('-')) {
    ['auto', final name, ...] => SegmentKind.values.asNameMap()[name],
    _ => null,
  };

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'start': start.inMilliseconds,
    'end': end.inMilliseconds,
    if (reading != null) 'reading': reading!.name,
  };

  factory LoopBookmark.fromJson(Map<String, dynamic> json) => LoopBookmark(
    id: json['id'],
    name: json['name'],
    start: Duration(milliseconds: json['start']),
    end: Duration(milliseconds: json['end']),
    reading: Reading.fromName(json['reading']),
  );
}
