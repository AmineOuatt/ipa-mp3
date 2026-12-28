import 'dart:isolate';
import 'dart:math';

import '../models/ayah.dart';
import '../models/found_ayah.dart';
import '../models/heard_word.dart';
import 'quran_text.dart';

/// Finds which ayahs were recited, and when. [ayahs] is the whole Quran in
/// the reading that the user chose. Returns null when it is not recognised.
///
/// It works in its own isolate, so that the app does not freeze.
Future<List<FoundAyah>?> findAyahs(List<HeardWord> heard, List<Ayah> ayahs) =>
    Isolate.run(() => AyahMatcher(ayahs).find(heard));

/// Looks for groups of 3 heard words in the whole Quran, then keeps the
/// longest chain of them that follows the order of the Quran.
class AyahMatcher {
  AyahMatcher(this._ayahs) {
    for (var ayah = 0; ayah < _ayahs.length; ayah++) {
      _firstWord.add(_words.length);
      for (final word in cleanWords(_ayahs[ayah].text)) {
        _words.add(_numbers.putIfAbsent(word, () => _numbers.length));
        _ayahOf.add(ayah);
      }
    }
    _firstWord.add(_words.length);
    for (var place = 0; place + 2 < _words.length; place++) {
      (_places[_keyOf(_words, place)] ??= []).add(place);
    }
  }

  /// What going to another place costs, counted in groups of words.
  static const _jumpCost = 8.0;

  /// How many of the last groups may come just before a group.
  static const _lookBack = 400;

  /// Below this share of heard words that match, nothing is recognised.
  static const _leastMatch = 0.3;

  /// The share of its letters that the first or the last ayah needs.
  static const _leastLikeness = 0.7;

  /// What reciters say around the Quran. It must not become an ayah, and does
  /// not count as misheard.
  static final _phrases = [
    'اعوذ بالله من الشيطان الرجيم',
    'بسم الله الرحمن الرحيم',
    'صدق الله العظيم',
  ].map((phrase) => phrase.split(' ')).toList();

  final List<Ayah> _ayahs;

  /// Every word of the Quran as a number, in order.
  final List<int> _words = [];
  final Map<String, int> _numbers = {};

  /// The ayah of each word, and the first word of each ayah.
  final List<int> _ayahOf = [];
  final List<int> _firstWord = [];

  /// Where each group of 3 words is.
  final Map<int, List<int>> _places = {};

  int _keyOf(List<int> words, int at) {
    final count = _numbers.length + 1;
    return (words[at] * count + words[at + 1]) * count + words[at + 2];
  }

  int _sizeOf(int ayah) => _firstWord[ayah + 1] - _firstWord[ayah];

  List<FoundAyah>? find(List<HeardWord> heard) {
    final (:pairs, :guessed) = _pairWords(heard);
    final around = _wordsOfPhrases(heard);
    final matched = pairs.keys.where((i) => !around.contains(i)).length;
    final expected = heard.length - around.length;
    if (matched == 0 || matched < _leastMatch * expected) return null;

    final passes = _passesOf(pairs, guessed);
    return passes.isEmpty ? null : _timesOf(passes, heard);
  }

  /// Heard word -> word of the Quran, and which of these were misheard.
  ({Map<int, int> pairs, Set<int> guessed}) _pairWords(List<HeardWord> heard) {
    final chain = _bestChain([
      // A word that is not in the Quran gets a number that nothing has.
      for (final word in heard) _numbers[word.text] ?? _numbers.length,
    ]);

    final pairs = <int, int>{};
    for (final (heardAt, place) in chain.reversed) {
      for (var i = 0; i < 3; i++) {
        pairs.putIfAbsent(heardAt + i, () => place + i);
      }
    }

    // Misheard words between two sure ones, when their count is right.
    final guessed = <int>{};
    final sure = pairs.keys.toList()..sort();
    for (var i = 1; i < sure.length; i++) {
      final from = sure[i - 1];
      final distance = sure[i] - from;
      if (distance > 1 && pairs[sure[i]]! - pairs[from]! == distance) {
        for (var step = 1; step < distance; step++) {
          pairs[from + step] = pairs[from]! + step;
          guessed.add(from + step);
        }
      }
    }
    return (pairs: pairs, guessed: guessed);
  }

  /// The groups of the best chain, in order, each as (place in the heard
  /// words, place in the Quran). Going on normally is free, a small shift
  /// costs a little, and another place costs [_jumpCost].
  List<(int, int)> _bestChain(List<int> heard) {
    final groups = <(int, int)>[
      for (var i = 0; i + 2 < heard.length; i++)
        for (final place in _places[_keyOf(heard, i)] ?? const <int>[])
          (i, place),
    ];
    if (groups.isEmpty) return const [];

    final scores = List.filled(groups.length, 0.0);
    final previous = List.filled(groups.length, -1);

    // The best group that ends before the heard word of the current one, which
    // it may jump from, and the best one so far.
    var jumpFrom = -1;
    var best = -1;
    var bestBefore = -1;
    var currentWord = -1;

    for (var k = 0; k < groups.length; k++) {
      final (i, place) = groups[k];
      if (i != currentWord) {
        currentWord = i;
        bestBefore = best;
      }
      jumpFrom = bestBefore;

      scores[k] = 1;
      if (jumpFrom >= 0 && scores[jumpFrom] - _jumpCost + 1 > scores[k]) {
        scores[k] = scores[jumpFrom] - _jumpCost + 1;
        previous[k] = jumpFrom;
      }
      for (var q = k - 1; q >= 0 && q > k - _lookBack; q--) {
        final (i2, place2) = groups[q];
        if (i2 >= i || place2 >= place) continue;
        final shift = ((place - place2) - (i - i2)).abs();
        final score = scores[q] + 1 - min(_jumpCost, 0.5 * shift);
        if (score > scores[k]) {
          scores[k] = score;
          previous[k] = q;
        }
      }
      if (best < 0 || scores[k] > scores[best]) best = k;
    }

    final chain = <(int, int)>[];
    for (var k = best; k >= 0; k = previous[k]) {
      chain.add(groups[k]);
    }
    return chain.reversed.toList();
  }

  /// The heard words that are one of [_phrases].
  Set<int> _wordsOfPhrases(List<HeardWord> heard) {
    final places = <int>{};
    for (var i = 0; i < heard.length; i++) {
      for (final phrase in _phrases) {
        final words = heard.skip(i).take(phrase.length).map((w) => w.text);
        if (words.join(' ') == phrase.join(' ')) {
          places.addAll([for (var w = 0; w < phrase.length; w++) i + w]);
        }
      }
    }
    return places;
  }

  /// The ayahs in the order they were heard. Those with less than half of
  /// their words are left out.
  List<_Pass> _passesOf(Map<int, int> pairs, Set<int> guessed) {
    final passes = <_Pass>[];
    for (final heardAt in pairs.keys.toList()..sort()) {
      final place = pairs[heardAt]!;
      final ayah = _ayahOf[place];
      if (passes.lastOrNull?.ayah != ayah) passes.add(_Pass(ayah));
      passes.last.add(heardAt, place, isSure: !guessed.contains(heardAt));
    }
    return [
      for (final pass in passes)
        if (pass.places.length >= max(1, _sizeOf(pass.ayah) / 2)) pass,
    ];
  }

  List<FoundAyah> _timesOf(List<_Pass> passes, List<HeardWord> heard) {
    final found = <FoundAyah>[];
    final pace = _paceOf(passes, heard);
    final first = max(0, passes.first.firstHeard - _wordsBefore(passes.first));
    final last = min(
      heard.length - 1,
      passes.last.lastHeard + _wordsAfter(passes.last),
    );

    var start = heard[first].start;
    for (var p = 0; p < passes.length; p++) {
      final pass = passes[p];
      final next = p + 1 < passes.length ? passes[p + 1] : null;
      final gap = next == null ? null : _gapBetween(pass, next, heard, pace);

      found.add(
        _found(
          pass.ayah,
          start,
          gap?.start ?? heard[last].end,
          isUncertain: pass.surePlaces.length < _sizeOf(pass.ayah) / 3,
        ),
      );
      if (gap != null) {
        found.addAll(_missedIn(gap));
        start = gap.end;
      }
    }
    return [
      ..._missedBefore(passes.first, first, heard),
      ...found,
      ..._missedAfter(passes.last, last, heard),
    ];
  }

  /// The seconds that the reciter usually needs for one word.
  double _paceOf(List<_Pass> passes, List<HeardWord> heard) {
    final paces = [
      for (final pass in passes)
        _seconds(heard[pass.lastHeard].end - heard[pass.firstHeard].start) /
            (pass.lastPlace - pass.firstPlace + 1),
    ]..sort();
    return paces[paces.length ~/ 2];
  }

  /// How many words of the ayah come before its first found one.
  int _wordsBefore(_Pass pass) => pass.firstPlace - _firstWord[pass.ayah];

  /// How many words of the ayah come after its last found one.
  int _wordsAfter(_Pass pass) => _firstWord[pass.ayah + 1] - 1 - pass.lastPlace;

  /// Where [pass] ends and [next] starts.
  ///
  /// When the last words of an ayah were misheard, it ends at the words after
  /// the last found one, and the same for the first words. The ayahs between
  /// the two are kept if there was enough time to recite them. If not, the
  /// reciter skipped them.
  _Gap _gapBetween(_Pass pass, _Pass next, List<HeardWord> heard, double pace) {
    final after = _wordsAfter(pass);
    final before = _wordsBefore(next);
    final between = next.firstHeard - pass.lastHeard - 1;

    // The words between two ayahs are shared, so that none belongs to both.
    final isEnough = after + before <= between;
    final share = isEnough
        ? after
        : (between * after / (after + before)).round();
    final last = pass.lastHeard + share;
    final first = isEnough ? next.firstHeard - before : last + 1;
    final start = heard[last].end;
    final end = heard[first].start;

    final from = pass.ayah + 1;
    final to = next.ayah;
    if (to <= from) return _Gap(start, end, from, from);

    bool isLongEnough(Duration time, int words) =>
        _seconds(time) >= 0.4 * pace * words;

    final missed = _firstWord[to] - _firstWord[from];
    if (isLongEnough(end - start, missed)) return _Gap(start, end, from, to);

    // The model sometimes writes the words of two ayahs as one word. Only the
    // time is left then to know where each ayah is.
    final sureStart = heard[pass.lastHeard].end;
    final time = heard[next.firstHeard].start - sureStart;
    final words = after + missed + before;
    if (!isLongEnough(time, words)) return _Gap(start, end, from, from);
    return _Gap(
      sureStart + time * (after / words),
      sureStart + time * ((after + missed) / words),
      from,
      to,
    );
  }

  /// The ayahs that were not heard well, each with its part of the time.
  Iterable<FoundAyah> _missedIn(_Gap gap) sync* {
    final words = _firstWord[gap.toAyah] - _firstWord[gap.fromAyah];
    Duration at(int ayah) {
      final wordsBefore = _firstWord[ayah] - _firstWord[gap.fromAyah];
      return gap.start + (gap.end - gap.start) * (wordsBefore / words);
    }

    for (var ayah = gap.fromAyah; ayah < gap.toAyah; ayah++) {
      yield _found(ayah, at(ayah), at(ayah + 1), isUncertain: true);
    }
  }

  /// The ayahs of the same surah that were heard just before the [first] word
  /// of [pass], but not well enough to be found.
  List<FoundAyah> _missedBefore(_Pass pass, int first, List<HeardWord> heard) {
    final missed = <FoundAyah>[];
    var limit = first;
    var latest = pass.firstHeard;
    for (var ayah = pass.ayah - 1; _isSameSurah(ayah, pass.ayah); ayah--) {
      final from = _mostAlike(ayah, [
        for (final to in {limit, latest})
          for (var from = max(0, to - _sizeOf(ayah) - 3); from < limit; from++)
            (from, to),
      ], heard)?.$1;
      if (from == null) break;
      missed.insert(
        0,
        _found(
          ayah,
          heard[from].start,
          heard[limit - 1].end,
          isUncertain: true,
        ),
      );
      limit = latest = from;
    }
    return missed;
  }

  /// The same as [_missedBefore], after the [last] word of [pass].
  List<FoundAyah> _missedAfter(_Pass pass, int last, List<HeardWord> heard) {
    final missed = <FoundAyah>[];
    var limit = last + 1;
    var earliest = pass.lastHeard + 1;
    for (var ayah = pass.ayah + 1; _isSameSurah(ayah, pass.ayah); ayah++) {
      final to = _mostAlike(ayah, [
        for (final from in {limit, earliest})
          for (
            var to = limit + 1;
            to <= min(heard.length, from + _sizeOf(ayah) + 3);
            to++
          )
            (from, to),
      ], heard)?.$2;
      if (to == null) break;
      missed.add(
        _found(ayah, heard[limit].start, heard[to - 1].end, isUncertain: true),
      );
      limit = earliest = to;
    }
    return missed;
  }

  bool _isSameSurah(int ayah, int other) =>
      ayah >= 0 &&
      ayah < _ayahs.length &&
      _ayahs[ayah].surah == _ayahs[other].surah;

  /// The [ranges] of heard words whose letters are the most like [ayah], or
  /// null if none is really like it.
  (int, int)? _mostAlike(
    int ayah,
    List<(int, int)> ranges,
    List<HeardWord> heard,
  ) {
    final text = cleanWords(_ayahs[ayah].text).join();
    (int, int)? best;
    var bestLikeness = _leastLikeness;
    for (final (from, to) in ranges) {
      final range = heard.sublist(from, to).map((word) => word.text).join();
      final likeness =
          1 - lettersToChange(range, text) / max(range.length, text.length);
      if (likeness > bestLikeness) {
        best = (from, to);
        bestLikeness = likeness;
      }
    }
    return best;
  }

  FoundAyah _found(
    int ayah,
    Duration start,
    Duration end, {
    bool isUncertain = false,
  }) => FoundAyah(
    surah: _ayahs[ayah].surah,
    number: _ayahs[ayah].number,
    start: start,
    end: end,
    isUncertain: isUncertain,
  );

  static double _seconds(Duration time) => time.inMilliseconds / 1000;
}

/// How many letters must be added, removed or replaced to turn [a] into [b].
int lettersToChange(String a, String b) {
  var above = List.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final row = List.filled(b.length + 1, i);
    for (var j = 1; j <= b.length; j++) {
      final replaced = above[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1);
      row[j] = min(replaced, min(above[j], row[j - 1]) + 1);
    }
    above = row;
  }
  return above.last;
}

/// The time between two found ayahs, and the ayahs that belong in it: from
/// [fromAyah] to the one before [toAyah].
class _Gap {
  const _Gap(this.start, this.end, this.fromAyah, this.toAyah);

  final Duration start;
  final Duration end;
  final int fromAyah;
  final int toAyah;
}

/// The words of one ayah that follow each other in what was heard.
class _Pass {
  _Pass(this.ayah);

  final int ayah;
  final Set<int> places = {};

  /// Those of [places] that were really heard, and not guessed.
  final Set<int> surePlaces = {};
  int firstHeard = -1;
  int lastHeard = -1;
  int firstPlace = -1;
  int lastPlace = -1;

  void add(int heardAt, int place, {required bool isSure}) {
    if (firstHeard < 0) {
      firstHeard = heardAt;
      firstPlace = place;
    }
    lastHeard = heardAt;
    lastPlace = place;
    places.add(place);
    if (isSure) surePlaces.add(place);
  }
}
