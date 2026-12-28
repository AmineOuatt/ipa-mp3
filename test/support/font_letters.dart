import 'dart:io';
import 'dart:typed_data';

/// The characters that the font at [path] can draw. It reads the table `cmap`,
/// format 4, that all fonts for Windows have.
Set<int> lettersOf(String path) {
  final data = ByteData.sublistView(File(path).readAsBytesSync());
  int number(int at) => data.getUint16(at);

  late int cmap;
  for (var i = 0; i < number(4); i++) {
    final entry = 12 + i * 16;
    final name = String.fromCharCodes(
      Uint8List.sublistView(data, entry, entry + 4),
    );
    if (name == 'cmap') cmap = data.getUint32(entry + 8);
  }

  final letters = <int>{};
  for (var i = 0; i < number(cmap + 2); i++) {
    final table = cmap + data.getUint32(cmap + 8 + i * 8);
    if (number(table) != 4) continue;

    final size = number(table + 6);
    for (var part = 0; part < size; part += 2) {
      final last = number(table + 14 + part);
      final first = number(table + 16 + size + part);
      final delta = number(table + 16 + size * 2 + part);
      final offsetAt = table + 16 + size * 3 + part;
      final offset = number(offsetAt);
      for (var letter = first; letter <= last && letter < 0xFFFF; letter++) {
        final glyph = offset == 0
            ? (letter + delta) & 0xFFFF
            : number(offsetAt + offset + 2 * (letter - first));
        if (glyph != 0) letters.add(letter);
      }
    }
  }
  return letters;
}
