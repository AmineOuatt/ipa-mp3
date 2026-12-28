/// The two ways of reading the Quran that the app knows. Their ayah numbers,
/// pages and rub' limits are different, so each has its own data file.
enum Reading {
  hafs,
  warsh;

  /// For example `Hafs`. It is the same word in the names of segments.
  String get label => name[0].toUpperCase() + name.substring(1);

  static Reading? fromName(Object? name) =>
      Reading.values.where((reading) => reading.name == name).firstOrNull;
}
