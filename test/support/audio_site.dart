import 'dart:async';
import 'dart:io';

/// A site on this computer with the audios of a reciter. Every byte of surah 3
/// is a 3, and so on. The files in a folder are of another recitation: they are
/// longer, and every byte is 100 more.
class AudioSite {
  AudioSite._(this._server) {
    _server.listen(_answer);
  }

  static Future<AudioSite> open() async =>
      AudioSite._(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));

  static const fileSize = 60000;

  final HttpServer _server;

  /// The suwar that stop after 20000 bytes, as on a slow connection.
  final stuck = <int>{};

  /// Answers every request with an error, as without internet.
  bool isBroken = false;

  /// The files that were asked for, and from which byte if not the first.
  final requests = <String>[];

  String get url => 'http://127.0.0.1:${_server.port}/';

  Future<void> close() => _server.close(force: true);

  Future<void> _answer(HttpRequest request) async {
    if (isBroken) {
      request.response.statusCode = 503;
      return request.response.close();
    }
    final file = request.uri.path.substring(1).split('.').first;
    final range = request.headers.value('range')?.replaceFirst('bytes=', '');
    requests.add(range == null ? file : '$file $range');

    final id = int.parse(file.split('/').last);
    final isOther = file.contains('/');
    final size = fileSize + (isOther ? 1000 : 0);
    final byte = isOther ? id + 100 : id;
    final start = range == null ? 0 : int.parse(range.split('-').first);
    final response = request.response
      ..statusCode = range == null ? 200 : 206
      ..contentLength = size - start
      ..bufferOutput = false;
    try {
      if (stuck.contains(id)) {
        response.add(List.filled(20000, byte));
        await response.flush();
        await Completer<void>().future;
      }
      response.add(List.filled(size - start, byte));
      await response.close();
    } catch (_) {
      // The app closed the connection.
    }
  }
}
