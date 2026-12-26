import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'download_folder.dart';

const _site = 'https://mp3quran.net/api/v3';

/// Everything mp3quran.net offers: the names of the surahs, and the reciters
/// with the surahs that each one has recorded. The names are in Arabic.
Future<({List<dynamic> suwar, List<dynamic> reciters})> fetchQuran() async {
  final suwar = await http.get(Uri.parse('$_site/suwar?language=ar'));
  final reciters = await http.get(Uri.parse('$_site/reciters?language=ar'));
  if (suwar.statusCode != 200 || reciters.statusCode != 200) {
    throw http.ClientException('mp3quran.net answered with an error');
  }
  return (
    suwar: jsonDecode(suwar.body)['suwar'] as List,
    reciters: jsonDecode(reciters.body)['reciters'] as List,
  );
}

/// The recordings to use for [reciter]: always the first ones of the list.
/// Null when there are none.
dynamic recordingsOf(dynamic reciter) =>
    (reciter['moshaf'] as List?)?.firstOrNull;

/// The way of reading (Hafs, Warsh...) of [reciter].
String? riwayaOf(dynamic reciter) =>
    reciter['rewaya']?.toString() ??
    recordingsOf(reciter)?['name']?.toString().split(' - ').first.trim();

/// The surahs of [suwar] that are among [recordings].
List<dynamic> recordedSuwar(dynamic recordings, List<dynamic> suwar) {
  final ids = '${recordings['surah_list'] ?? ''}'.split(',');
  return [
    for (final surah in suwar)
      if (ids.contains('${surah['id']}')) surah,
  ];
}

/// Where to listen to [surah] on the internet.
String surahUrl(dynamic recordings, dynamic surah) =>
    '${recordings['server']}${'${surah['id']}'.padLeft(3, '0')}.mp3';

/// The file of [surah], if it was downloaded alone. [documents] is the folder of
/// the app.
File? downloadedSurah(String documents, String reciterName, dynamic surah) {
  final name = safeFilename('$reciterName - ${surah['name']}');
  // The first versions of the app used this name.
  final oldName = '${reciterName}_${surah['name']}'.replaceAll(
    RegExp(r'[\\/:*?"<>|]'),
    '',
  );
  return [
    File('$documents/$oldName.mp3'),
    File('$documents/audios/${safeFilename(reciterName)}/$name.mp3'),
    File('$documents/audios/$name.mp3'),
  ].where((file) => file.existsSync()).firstOrNull;
}
