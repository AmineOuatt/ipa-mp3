import 'dart:io';

import 'package:mp3/models/models.dart';
import 'package:mp3/services/quran_data.dart';

/// The real data files of the app, read without the app.
final Map<Reading, QuranData> quranFiles = {
  for (final reading in Reading.values)
    reading: QuranData(
      reading,
      parseAyahs(
        File('assets/quran/quran_${reading.name}.json').readAsStringSync(),
      ),
    ),
};
