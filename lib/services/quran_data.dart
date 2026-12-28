import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/models.dart';

/// All the ayahs of one reading, in the order of the Quran.
///
/// Always take the page, the rub' and the ayah number from the file of the
/// chosen reading: those of Hafs cannot be calculated from Warsh.
class QuranData {
  QuranData(this.reading, this.ayahs);

  final Reading reading;
  final List<Ayah> ayahs;

  static final Map<Reading, Future<QuranData>> _loaded = {};

  /// Reads the file of [reading] once, and keeps it.
  static Future<QuranData> load(Reading reading) =>
      _loaded[reading] ??= _read(reading).onError((Object error, stackTrace) {
        _loaded.remove(reading);
        Error.throwWithStackTrace(error, stackTrace);
      });

  static Future<QuranData> _read(Reading reading) async {
    final json = await rootBundle.loadString(
      'assets/quran/quran_${reading.name}.json',
      cache: false,
    );
    return QuranData(reading, await compute(parseAyahs, json));
  }

  /// Where the ayah [surah]:[number] is in [ayahs], or -1.
  int indexOf(int surah, int number) =>
      ayahs.indexWhere((a) => a.surah == surah && a.number == number);
}

List<Ayah> parseAyahs(String json) => [
  for (final entry in jsonDecode(json) as List)
    Ayah.fromJson(entry as Map<String, dynamic>),
];
