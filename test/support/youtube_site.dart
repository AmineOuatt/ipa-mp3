import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mp3/services/youtube_playlist.dart';
import 'package:mp3/services/youtube_service.dart';
// The library does not export this type.
// ignore: implementation_imports
import 'package:youtube_explode_dart/src/videos/streams/models/audio_track.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart' hide Playlist;

export 'package:youtube_explode_dart/src/videos/streams/models/audio_track.dart';

/// A site on this computer that sends sounds as YouTube does.
class YoutubeSite {
  YoutubeSite._(this._server) {
    _server.listen(_answer);
  }

  static Future<YoutubeSite> open() async =>
      YoutubeSite._(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));

  /// A little more than the app may ask for at once.
  static final sound = Uint8List.fromList([
    for (var i = 0; i < 10500000; i++) (i ~/ 1000) % 251,
  ]);

  final HttpServer _server;

  /// The first byte that each stream refuses, by its tag. YouTube gives some
  /// apps only the beginning of a video.
  final refusedFrom = <int, int>{};

  /// The connection is lost once after this many bytes.
  int? losesAt;

  /// Nothing more comes after this many bytes, but the connection stays.
  int? stuckAt;

  /// The tag of the stream and the bytes that were asked for.
  final requests = <String>[];

  Future<void> close() => _server.close(force: true);

  StreamInfo stream(int tag, {String container = 'mp4', AudioTrack? track}) =>
      FakeStream(
        tag,
        Uri.parse('http://127.0.0.1:${_server.port}/$tag'),
        container,
        track,
      );

  Future<void> _answer(HttpRequest request) async {
    final tag = int.parse(request.uri.path.substring(1));
    final range = request.headers.value('range')!.replaceFirst('bytes=', '');
    requests.add('$tag $range');
    final [start, end] = range.split('-').map(int.parse).toList();
    final response = request.response;

    if (end - start >= 10000000 || end >= (refusedFrom[tag] ?? sound.length)) {
      response.statusCode = 403;
      return response.close();
    }
    response
      ..statusCode = 206
      ..contentLength = end + 1 - start
      ..bufferOutput = false;
    try {
      final stop = losesAt ?? stuckAt;
      if (stop != null && start < stop) {
        response.add(Uint8List.sublistView(sound, start, stop));
        await response.flush();
        if (stuckAt != null) {
          stuckAt = null;
          await Completer<void>().future;
        }
        losesAt = null;
        (await response.detachSocket(writeHeaders: false)).destroy();
        return;
      }
      response.add(Uint8List.sublistView(sound, start, end + 1));
      await response.close();
    } catch (_) {
      // The app closed the connection.
    }
  }
}

class FakeStream extends Fake implements AudioOnlyStreamInfo {
  FakeStream(this.tag, this.url, String container, this.audioTrack)
    : container = StreamContainer.parse(container);

  @override
  final int tag;
  @override
  final Uri url;
  @override
  final StreamContainer container;
  @override
  final AudioTrack? audioTrack;
  @override
  FileSize get size => FileSize(YoutubeSite.sound.length);
  @override
  Bitrate get bitrate => Bitrate(tag * 1000);
}

/// Finds what the test says, and downloads as the real one.
class FakeYoutube extends YoutubeService {
  FakeYoutube({super.maxWait});

  List<StreamInfo> streams = [];
  final videos = <String, Video>{};
  final playlists = <String, YoutubePlaylist>{};

  @override
  Stream<StreamInfo> findStreams(String videoId) =>
      Stream.fromIterable(streams);

  @override
  Future<Video> fetchVideo(String id) async =>
      videos[id] ?? (throw Exception('Video unavailable'));

  @override
  Future<YoutubePlaylist> fetchPlaylist(String id) async =>
      playlists[id] ?? (throw Exception('This playlist type is unviewable.'));
}

Video fakeVideo(String id, String title) => Video(
  VideoId(id),
  title,
  'Sheikh',
  ChannelId('UCuAXFkgsw1L7xaCfnd5JJOw'),
  null,
  null,
  null,
  '',
  const Duration(hours: 2),
  ThumbnailSet(id),
  null,
  const Engagement(0, null, null),
  false,
);
