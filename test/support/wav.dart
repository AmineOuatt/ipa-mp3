import 'dart:typed_data';

/// A 16 kHz mono WAV file. [extraBlock] adds a block of that many bytes before
/// the sound, as FFmpeg does with its name.
Uint8List wavBytes(Int16List samples, {int extraBlock = 0}) {
  final builder = BytesBuilder();
  void text(String value) => builder.add(value.codeUnits);
  void number(int value, int bytes) =>
      builder.add([for (var i = 0; i < bytes; i++) value >> (8 * i) & 255]);

  text('RIFF');
  number(36 + samples.lengthInBytes, 4);
  text('WAVEfmt ');
  number(16, 4);
  number(1, 2);
  number(1, 2);
  number(16000, 4);
  number(32000, 4);
  number(2, 2);
  number(16, 2);
  if (extraBlock > 0) {
    text('LIST');
    number(extraBlock, 4);
    builder.add(List.filled(extraBlock + extraBlock % 2, 65));
  }
  text('data');
  number(samples.lengthInBytes, 4);
  builder.add(Uint8List.sublistView(samples));
  return builder.toBytes();
}
