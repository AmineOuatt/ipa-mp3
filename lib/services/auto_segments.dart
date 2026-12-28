import 'dart:math';

import '../models/models.dart';
import 'quran_data.dart';

/// The ayahs of one page, rub', nisf, hizb or juz, in the order they were
/// recited.
class AyahGroup {
  const AyahGroup(this.number, this.ayahs, this.end);

  /// The number of the division in the Quran: page 562, rub' 225...
  final int number;
  final List<FoundAyah> ayahs;

  Duration get start => ayahs.first.start;
  final Duration end;
}

/// A reciter who goes back this many ayahs, or less, repeats something. More
/// than that, and he starts again.
const _longestRepeat = 5;

/// Time added after the last ayah, so that its end is not cut.
const _margin = Duration(milliseconds: 200);

/// Puts together the ayahs that follow each other in the same division.
List<AyahGroup> groupAyahs(
  List<FoundAyah> found,
  QuranData quran,
  SegmentKind kind, {
  required Duration audioLength,
}) {
  final numbers = [
    for (final ayah in found)
      kind.numberOf(quran.ayahs[quran.indexOf(ayah.surah, ayah.number)]),
  ];

  final groups = <AyahGroup>[];
  var first = 0;
  while (first < found.length) {
    // The last ayah of the division. If the reciter was already in the next
    // one, and came back to repeat, the repeated part belongs to this one.
    var last = first;
    for (
      var i = first + 1;
      i < found.length && i <= last + _longestRepeat;
      i++
    ) {
      if (numbers[i] == numbers[first]) last = i;
    }

    final limit = last + 1 < found.length ? found[last + 1].start : audioLength;
    final end = found[last].end + _margin;
    groups.add(
      AyahGroup(
        numbers[first],
        found.sublist(first, last + 1),
        end > limit ? limit : end,
      ),
    );
    first = last + 1;
  }
  return groups;
}

/// Makes the segments of the chosen [kinds], from the largest division to the
/// smallest. [nameOf] writes the name of a division.
List<LoopBookmark> makeSegments({
  required List<FoundAyah> found,
  required QuranData quran,
  required Set<SegmentKind> kinds,
  required Duration audioLength,
  required String Function(SegmentKind kind, int number) nameOf,
  required DateTime now,
}) {
  final segments = <LoopBookmark>[];
  for (final kind in SegmentKind.values.where(kinds.contains)) {
    final groups = groupAyahs(found, quran, kind, audioLength: audioLength);
    for (final group in groups) {
      segments.add(
        LoopBookmark(
          id:
              'auto-${kind.name}-${now.millisecondsSinceEpoch}'
              '-${segments.length + 1}',
          name: nameOf(kind, group.number),
          start: group.start,
          end: group.end,
          reading: quran.reading,
        ),
      );
    }
  }
  return segments;
}

/// The segments of an audio after [added] was made: those of the same kinds
/// are replaced, and all the others stay where they are.
List<LoopBookmark> replaceSegments(
  List<LoopBookmark> segments,
  List<LoopBookmark> added,
) {
  final kinds = added.map((segment) => segment.kind).toSet();
  return [
    ...segments.where((s) => s.kind == null || !kinds.contains(s.kind)),
    ...added,
  ];
}

/// The first and the last ayah of [ayahs], in the order of the Quran: a
/// reciter who repeats goes back.
(FoundAyah, FoundAyah)? limitsOf(List<FoundAyah> ayahs) {
  if (ayahs.isEmpty) return null;
  int placeOf(FoundAyah ayah) => ayah.surah * 1000 + ayah.number;
  final places = ayahs.map(placeOf);
  return (
    ayahs.firstWhere((ayah) => placeOf(ayah) == places.reduce(min)),
    ayahs.firstWhere((ayah) => placeOf(ayah) == places.reduce(max)),
  );
}
