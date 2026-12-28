/// The two ways of reading the Quran that the app knows. Their ayah numbers,
/// pages and rub' limits are different, so each has its own data file.
enum Reading {
  hafs,
  warsh;

  /// For example `Hafs`.
  String get label => name[0].toUpperCase() + name.substring(1);

  static Reading? fromName(Object? name) =>
      Reading.values.where((reading) => reading.name == name).firstOrNull;

  /// Finds it in what mp3quran.net calls a recitation, for example "ورش عن
  /// نافع من طريق الأزرق". Returns null for the other ways of reading.
  static Reading? fromRiwaya(String riwaya) {
    if (riwaya.contains('ورش')) return warsh;
    if (riwaya.contains('حفص')) return hafs;
    return null;
  }
}
