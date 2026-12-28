import 'dart:io';
import 'dart:typed_data';

/// The sound of a 16 kHz, mono, 16 bit WAV file. It is read in parts, because
/// an hour takes about 115 MB.
class WavFile {
  WavFile._(this._file, this._start, this.length);

  static const sampleRate = 16000;

  final RandomAccessFile _file;

  /// Where the sound starts in the file, after the header.
  final int _start;

  /// How many samples there are.
  final int length;

  static WavFile open(String path) {
    final file = File(path).openSync();
    try {
      final (start, bytes) = _findSound(file);
      return WavFile._(file, start, bytes ~/ 2);
    } catch (_) {
      file.closeSync();
      rethrow;
    }
  }

  /// The header is made of blocks. Each has a name, a size and its content.
  static (int start, int bytes) _findSound(RandomAccessFile file) {
    final size = file.lengthSync();
    var position = 12;
    while (position + 8 <= size) {
      file.setPositionSync(position);
      final header = file.readSync(8);
      final name = String.fromCharCodes(header, 0, 4);
      final bytes = ByteData.sublistView(header).getUint32(4, Endian.little);
      position += 8;
      if (name == 'data') {
        final left = size - position;
        return (position, bytes > left ? left : bytes);
      }
      position += bytes + bytes % 2;
    }
    throw const FormatException('This WAV file has no sound');
  }

  /// The samples from [from] up to [to], each between -1 and 1.
  Float32List read(int from, int to) {
    final end = to > length ? length : to;
    if (from >= end) return Float32List(0);

    _file.setPositionSync(_start + from * 2);
    final bytes = ByteData.sublistView(_file.readSync((end - from) * 2));
    final samples = Float32List(bytes.lengthInBytes ~/ 2);
    for (var i = 0; i < samples.length; i++) {
      samples[i] = bytes.getInt16(i * 2, Endian.little) / 32768;
    }
    return samples;
  }

  void close() => _file.closeSync();
}
