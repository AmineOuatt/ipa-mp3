import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

import '../models/models.dart';
import 'wav_file.dart';

/// Writes the words of a recitation. The tests use a fake one, because the
/// real one needs its native library.
abstract interface class RecitationModel {
  /// The words between the samples [from] and [to] of a WAV file. Their times
  /// are counted from [from].
  Future<List<HeardWord>> listen(String wavPath, int from, int to);

  Future<void> close();
}

/// The model `Abdou/quran-asr-tiny`, which runs on the phone, in its own
/// isolate: the app stays smooth while it works.
class SherpaRecitationModel implements RecitationModel {
  SherpaRecitationModel._(this._isolate, this._requests, this._answers) {
    _answers.listen(_onAnswer);
  }

  /// To change when the files in `assets/models` change.
  static const _version = 1;

  final Isolate _isolate;
  final SendPort _requests;
  final Stream<Object?> _answers;
  Completer<List<HeardWord>>? _waiting;
  bool _isClosed = false;

  static Future<SherpaRecitationModel> open() async {
    final folder = await getApplicationSupportDirectory();
    return openFiles(
      model: await copyAsset(
        'assets/models/model.int8.onnx',
        '${folder.path}/recitation-$_version.onnx',
      ),
      tokens: await copyAsset(
        'assets/models/tokens.txt',
        '${folder.path}/recitation-$_version.txt',
      ),
    );
  }

  /// [library] is the folder of the native library. Only a test needs it.
  static Future<SherpaRecitationModel> openFiles({
    required String model,
    required String tokens,
    String? library,
  }) async {
    final port = ReceivePort();
    final isolate = await Isolate.spawn(
      _work,
      (port.sendPort, model, tokens, library),
      onError: port.sendPort,
      onExit: port.sendPort,
      debugName: 'recitation model',
    );
    final answers = port.asBroadcastStream();
    final first = await answers.first;
    if (first is! SendPort) {
      port.close();
      throw Exception('The speech model did not start: $first');
    }
    return SherpaRecitationModel._(isolate, first, answers);
  }

  @override
  Future<List<HeardWord>> listen(String wavPath, int from, int to) {
    if (_isClosed) throw StateError('The speech model is closed');
    if (_waiting != null) throw StateError('The speech model is busy');
    _requests.send((wavPath, from, to));
    return (_waiting = Completer()).future;
  }

  void _onAnswer(Object? answer) {
    final waiting = _waiting;
    _waiting = null;
    if (answer is List<HeardWord>) {
      waiting?.complete(answer);
    } else {
      // An error, or null when the isolate has stopped.
      waiting?.completeError(Exception('The speech model failed: $answer'));
    }
  }

  @override
  Future<void> close() async {
    if (_isClosed) return;
    _isClosed = true;
    // It frees the memory of the engine, then stops by itself.
    final stopped = Completer<void>();
    final port = ReceivePort()..listen((_) => stopped.complete());
    _isolate.addOnExitListener(port.sendPort);
    _requests.send(null);
    await stopped.future.timeout(
      const Duration(seconds: 10),
      onTimeout: () => _isolate.kill(priority: Isolate.immediate),
    );
    port.close();
  }
}

/// Copies a file of the app to [path], once. The engine can only open real
/// files. An interrupted copy keeps its `.part` name and is never used.
Future<String> copyAsset(String asset, String path) async {
  final file = File(path);
  if (await file.exists()) return path;

  final data = await rootBundle.load(asset);
  final part = File('$path.part');
  await part.parent.create(recursive: true);
  await part.writeAsBytes(
    data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    flush: true,
  );
  await part.rename(path);
  return path;
}

/// Joins the letters of the model into words. A space, or the sign ▁, comes
/// between two words.
List<HeardWord> joinLetters(List<String> letters, List<double> seconds) {
  final words = <HeardWord>[];
  var text = '';
  var start = Duration.zero;
  var end = Duration.zero;

  void finishWord() {
    if (text.isNotEmpty) words.add(HeardWord(text, start, end));
    text = '';
  }

  for (var i = 0; i < letters.length && i < seconds.length; i++) {
    final letter = letters[i].replaceAll('▁', ' ');
    if (letter.startsWith(' ')) finishWord();
    if (letter.trim().isEmpty) continue;

    final time = Duration(milliseconds: (seconds[i] * 1000).round());
    if (text.isEmpty) start = time;
    end = time;
    text += letter.trim();
  }
  finishWord();
  return words;
}

/// What the isolate does: waits for a part of a file, and answers its words.
Future<void> _work((SendPort, String, String, String?) setup) async {
  final (answers, model, tokens, library) = setup;
  sherpa.initBindings(library);
  final recognizer = sherpa.OfflineRecognizer(
    sherpa.OfflineRecognizerConfig(
      model: sherpa.OfflineModelConfig(
        zipformerCtc: sherpa.OfflineZipformerCtcModelConfig(model: model),
        tokens: tokens,
        numThreads: 2,
        debug: false,
      ),
    ),
  );

  final requests = ReceivePort();
  answers.send(requests.sendPort);
  await for (final request in requests) {
    if (request is! (String, int, int)) break;
    final (path, from, to) = request;
    try {
      answers.send(_recognize(recognizer, path, from, to));
    } catch (e) {
      answers.send('$e');
    }
  }
  requests.close();
  recognizer.free();
}

List<HeardWord> _recognize(
  sherpa.OfflineRecognizer recognizer,
  String path,
  int from,
  int to,
) {
  final file = WavFile.open(path);
  final stream = recognizer.createStream();
  try {
    // The engine cannot work with almost nothing: silence comes after it.
    final samples = Float32List(max(to - from, WavFile.sampleRate));
    samples.setAll(0, file.read(from, to));
    stream.acceptWaveform(samples: samples, sampleRate: WavFile.sampleRate);
    recognizer.decode(stream);
    final result = recognizer.getResult(stream);
    return joinLetters(result.tokens, result.timestamps);
  } finally {
    stream.free();
    file.close();
  }
}
