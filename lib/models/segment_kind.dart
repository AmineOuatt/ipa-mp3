import 'ayah.dart';

/// The divisions of the Quran that an audio can be split by, from the largest
/// to the smallest.
enum SegmentKind {
  juz,
  hizb,
  nisf,
  rub,
  page;

  /// The number of the division that [ayah] is in, counted in the whole Quran.
  int numberOf(Ayah ayah) => switch (this) {
    juz => ayah.juz,
    hizb => ayah.hizb,
    nisf => ayah.nisf,
    rub => ayah.rub,
    page => ayah.page,
  };
}
