import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const hafs = 'حفص عن عاصم';
const warsh = 'ورش عن نافع';

/// A copy of mp3quran.net that answers from memory. Every audio file has
/// [audioBytes] bytes, and `003.mp3` is missing.
class FakeSite {
  FakeSite({this.audioBytes = 60000});

  final int audioBytes;

  /// Whether the lists of reciters and surahs answer with an error.
  bool isDown = false;

  /// After how many bytes the connection is lost, if it is.
  int? cutAfter;

  /// Files asked for, with the `Range` header when there is one.
  final requests = <String>[];

  /// Runs [body] with every request answered by this copy.
  Future<void> run(Future<void> Function() body) =>
      http.runWithClient(body, () => MockClient.streaming(_answer));

  Future<http.StreamedResponse> _answer(
    http.BaseRequest request,
    http.ByteStream _,
  ) async {
    final path = request.url.path;
    if (path.endsWith('.mp3')) {
      return _audio(path, request.headers['Range']);
    }
    final json = switch (path) {
      '/api/v3/suwar' => {
        'suwar': [
          {'id': 1, 'name': 'الفاتحة'},
          {'id': 2, 'name': 'البقرة'},
          {'id': 3, 'name': 'آل عمران'},
        ],
      },
      '/api/v3/reciters' => {
        'reciters': [
          _reciter(10, 'Hafs reciter', hafs, 'hafs'),
          _reciter(20, 'Warsh reciter', warsh, 'warsh'),
        ],
      },
      _ => null,
    };
    return json == null || isDown
        ? http.StreamedResponse(const Stream.empty(), 404)
        : _bytes(utf8.encode(jsonEncode(json)), 200, 'application/json');
  }

  http.StreamedResponse _audio(String path, String? range) {
    requests.add(range == null ? path : '$path $range');
    if (path.endsWith('003.mp3')) {
      return http.StreamedResponse(const Stream.empty(), 404);
    }
    final start = range == null
        ? 0
        : int.parse(RegExp(r'\d+').firstMatch(range)![0]!);
    final cutAfter = this.cutAfter;
    if (cutAfter != null) {
      return http.StreamedResponse(
        () async* {
          yield List.filled(cutAfter, 1);
          throw http.ClientException('Connection lost');
        }(),
        200,
        contentLength: audioBytes,
      );
    }
    return _bytes(
      List.filled(audioBytes - start, 1),
      range == null ? 200 : 206,
      'audio/mpeg',
    );
  }

  http.StreamedResponse _bytes(List<int> body, int status, String type) =>
      http.StreamedResponse(
        Stream.value(body),
        status,
        contentLength: body.length,
        headers: {'content-type': '$type; charset=utf-8'},
      );

  Map<String, Object> _reciter(
    int id,
    String name,
    String style,
    String folder,
  ) => {
    'id': id,
    'name': name,
    'moshaf': [
      {
        'name': '$style - مرتل',
        'server': 'https://audio.test/$folder/',
        'surah_list': '1,2',
      },
    ],
  };
}
