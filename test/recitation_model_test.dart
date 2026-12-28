import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mp3/services/recitation_model.dart';
import 'package:mp3/services/wav_file.dart';

import 'support/wav.dart';

void main() {
  late Directory folder;
  setUp(() => folder = Directory.systemTemp.createTempSync('model'));
  tearDown(() => folder.deleteSync(recursive: true));

  test('the letters are joined into words, with the time of the first one', () {
    final words = joinLetters(
      ['ق', 'ل', '▁', 'ه', 'و', ' ', 'ا', 'ل', 'ل', 'ه'],
      [0.1, 0.2, 0.3, 0.52, 0.6, 0.7, 1, 1.1, 1.2, 1.36],
    );
    expect(words.map((w) => w.text), ['قل', 'هو', 'الله']);
    expect(words.map((w) => w.start.inMilliseconds), [100, 520, 1000]);
    expect(words.map((w) => w.end.inMilliseconds), [200, 600, 1360]);
    expect(joinLetters([], []), isEmpty);
    expect(joinLetters(['▁', '▁'], [0, 1]), isEmpty);
  });

  test('a letter may come together with the space before it', () {
    final words = joinLetters(['▁ق', 'ل', '▁ه', 'و'], [0, 1, 2, 3]);
    expect(words.map((w) => w.text), ['قل', 'هو']);
  });

  test('a WAV file is read in parts, also with other blocks before it', () {
    final path = '${folder.path}/a.wav';
    final samples = Int16List.fromList([0, 16384, -32768, 32767, 5]);
    for (final extra in [0, 7]) {
      File(path).writeAsBytesSync(wavBytes(samples, extraBlock: extra));
      final file = WavFile.open(path);
      expect(file.length, 5);
      expect(file.read(0, 3), [0, 0.5, -1]);
      expect(file.read(3, 99).length, 2);
      expect(file.read(9, 12), isEmpty);
      file.close();
    }
  });

  test('a file that is not a WAV gives an error', () {
    final path = '${folder.path}/a.wav';
    File(path).writeAsBytesSync(List.filled(50, 1));
    expect(() => WavFile.open(path), throwsFormatException);
  });

  test('the model is copied once, and never from half a copy', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    var reads = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', (message) async {
          reads++;
          return ByteData.sublistView(Uint8List.fromList([1, 2, 3]));
        });
    final path = '${folder.path}/new/model.onnx';
    File('$path.part')
      ..createSync(recursive: true)
      ..writeAsBytesSync([9]);

    expect(await copyAsset('assets/a', path), path);
    expect(File(path).readAsBytesSync(), [1, 2, 3]);
    expect(File('$path.part').existsSync(), isFalse);
    await copyAsset('assets/a', path);
    expect(reads, 1);
    rootBundle.clear();
  });

  test('the model files of the app are the right ones', () {
    final tokens = File('assets/models/tokens.txt').readAsLinesSync();
    expect(tokens.first, '<blk> 0');
    expect(tokens.where((line) => line.trim().isNotEmpty).length, 31);
    expect(
      File('assets/models/model.int8.onnx').lengthSync(),
      greaterThan(18000000),
    );
  });
}
