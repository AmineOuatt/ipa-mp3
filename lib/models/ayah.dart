/// One ayah of a printed mushaf, with its place in it.
class Ayah {
  const Ayah({
    required this.surah,
    required this.number,
    required this.text,
    required this.page,
    required this.rub,
  });

  final int surah;
  final int number;

  /// The Uthmani text, with harakat and signs.
  final String text;

  /// From 1 to 604.
  final int page;

  /// From 1 to 240.
  final int rub;

  int get nisf => (rub + 1) ~/ 2;
  int get hizb => (rub + 3) ~/ 4;
  int get juz => (rub + 7) ~/ 8;

  /// For example `67:30`.
  String get reference => '$surah:$number';

  factory Ayah.fromJson(Map<String, dynamic> json) => Ayah(
    surah: json['s'] as int,
    number: json['a'] as int,
    text: json['t'] as String,
    page: json['p'] as int,
    rub: json['r'] as int,
  );
}
