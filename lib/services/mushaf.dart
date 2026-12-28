import '../models/models.dart';
import 'quran_data.dart';

/// The whole mushaf of one reading, page by page. An ayah is known by its
/// place in the Quran, from 0.
class Mushaf {
  Mushaf(this._quran) {
    for (final (place, ayah) in ayahs.indexed) {
      if (ayah.page > _firstPlaces.length) _firstPlaces.add(place);
      _places[ayah.reference] = place;
    }
    _firstPlaces.add(ayahs.length);
  }

  static final Map<Reading, Mushaf> _loaded = {};

  static Future<Mushaf> load(Reading reading) async =>
      _loaded[reading] ??= Mushaf(await QuranData.load(reading));

  final QuranData _quran;

  /// The first ayah of each page, and the end of the last page.
  final List<int> _firstPlaces = [];
  final Map<String, int> _places = {};

  Reading get reading => _quran.reading;
  List<Ayah> get ayahs => _quran.ayahs;
  int get pageCount => _firstPlaces.length - 1;

  /// The ayahs of [page], from the first one up to before the last number.
  (int, int) placesOf(int page) => (_firstPlaces[page - 1], _firstPlaces[page]);

  int placeOf(FoundAyah ayah) => _places[ayah.reference]!;

  /// The basmala as this mushaf writes it. It is taken from inside ayah 27:30,
  /// because only Hafs counts the one of Al-Fatiha as an ayah.
  late final String basmala = () {
    final words = ayahs[_places['27:30']!].text.split(' ');
    return words.sublist(words.length - 4).join(' ');
  }();

  /// Whether the basmala is written on its own line before [ayah].
  bool hasBasmalaBefore(Ayah ayah) =>
      ayah.number == 1 &&
      ayah.surah != 9 &&
      !(ayah.surah == 1 && reading == Reading.hafs);
}

/// The number of an ayah as a mushaf writes it. Its fonts draw the circle.
String arabicDigits(int number) => [
  for (final digit in '$number'.codeUnits)
    String.fromCharCode(digit - 0x30 + 0x660),
].join();
