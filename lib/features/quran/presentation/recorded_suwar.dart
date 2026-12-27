/// The suwar that a reciter recorded in [moshaf], out of all the [suwar].
List<dynamic> recordedSuwar(dynamic moshaf, List<dynamic> suwar) {
  final ids = moshaf['surah_list'].toString().split(',');
  return suwar.where((surah) => ids.contains('${surah['id']}')).toList();
}
