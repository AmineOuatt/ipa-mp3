import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// A copy of YouTube that answers from memory. Every video has the same three
/// streams, named after their number on YouTube: `18` is a video with sound,
/// `140` is mp4 sound, and `251` is webm sound.
class FakeYoutube {
  static const streamBytes = 5000;

  /// Streams that accept the request, but send only this many bytes.
  final stuck = <String, int>{};

  /// Streams that YouTube blocks.
  final blocked = <String>{};

  /// Videos that YouTube refuses.
  final refused = <String>{};

  /// Streams asked for, in order.
  final requests = <String>[];

  void reset() {
    stuck.clear();
    blocked.clear();
    refused.clear();
    requests.clear();
  }

  http.Client client() => MockClient.streaming(_answer);

  Future<http.StreamedResponse> _answer(
    http.BaseRequest request,
    http.ByteStream body,
  ) async {
    if (request.url.host == 'stream.test') {
      if (request.method == 'HEAD') {
        return http.StreamedResponse(
          const Stream.empty(),
          200,
          request: request,
        );
      }
      final stream = request.url.pathSegments.single;
      requests.add(stream);
      return http.StreamedResponse(
        _send(stream),
        blocked.contains(stream) ? 403 : 200,
        request: request,
      );
    }
    if (request.method == 'GET') {
      // The page of a video, which the app only asks for as a last resort.
      return http.StreamedResponse(const Stream.empty(), 404, request: request);
    }
    final asked = jsonDecode(await body.bytesToString()) as Map;
    return http.StreamedResponse(
      Stream.value(utf8.encode(jsonEncode(_video(asked['videoId'])))),
      200,
      request: request,
    );
  }

  Stream<List<int>> _send(String stream) {
    final sent = stuck[stream];
    if (sent == null) {
      return Stream.value(List.filled(streamBytes, 1));
    }
    final open = StreamController<List<int>>();
    if (sent > 0) {
      open.add(List.filled(sent, 1));
    }
    return open.stream;
  }

  Map<String, Object> _video(String id) => refused.contains(id)
      ? {
          'playabilityStatus': {'status': 'ERROR', 'reason': 'Private video'},
        }
      : {
          'playabilityStatus': {'status': 'OK'},
          'streamingData': {
            'formats': [
              _stream(18, 'video/mp4; codecs="avc1.42001E, mp4a.40.2"'),
            ],
            'adaptiveFormats': [
              _stream(140, 'audio/mp4; codecs="mp4a.40.2"'),
              _stream(251, 'audio/webm; codecs="opus"'),
            ],
          },
        };

  Map<String, Object> _stream(int tag, String type) => {
    'itag': tag,
    'url': 'https://stream.test/$tag?c=ANDROID&ratebypass=yes',
    'mimeType': type,
    'bitrate': 100,
    'contentLength': '$streamBytes',
    'qualityLabel': '360p',
  };
}
