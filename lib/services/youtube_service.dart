import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;
import 'package:youtube_explode_dart/youtube_explode_dart.dart' hide Playlist;

import 'youtube_playlist.dart';

/// Finds videos and playlists on YouTube, and the streams to download them.
class YoutubeService {
  /// YouTube slows down a request for more than this to less than playing speed.
  static const _partBytes = 10000000;

  static const _maxFailures = 5;

  final YoutubeExplode _youtube = YoutubeExplode();

  /// How long YouTube has to send something, before it is asked again.
  final Duration maxWait;

  YoutubeService({this.maxWait = const Duration(seconds: 20)});

  Future<Video> fetchVideo(String id) => _youtube.videos.get(VideoId(id));

  /// The playlist with all its videos. Fails if it has none that can be seen.
  Future<YoutubePlaylist> fetchPlaylist(String id) async {
    final first = PlaylistPage(await _browse({'browseId': 'VL$id'}));
    final videos = {for (final video in first.videos) video.id: video};

    var next = first.nextPage;
    while (next != null) {
      final page = PlaylistPage(await _browse({'continuation': next}));
      final count = videos.length;
      for (final video in page.videos) {
        videos.putIfAbsent(video.id, () => video);
      }
      if (videos.length == count) break;
      next = page.nextPage;
    }

    if (videos.isEmpty) {
      throw Exception(first.error ?? 'This playlist has no videos.');
    }
    return YoutubePlaylist(
      id: id,
      title: first.title ?? '',
      author: first.author ?? '',
      videos: videos.values.toList(),
    );
  }

  Future<Map<String, dynamic>> _browse(Map<String, String> request) async {
    final response = await http
        .post(
          Uri.parse(
            'https://www.youtube.com/youtubei/v1/browse?prettyPrint=false',
          ),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'context': {
              'client': {
                'clientName': 'WEB',
                'clientVersion': '2.20250312.04.00',
                'hl': 'en',
              },
            },
            ...request,
          }),
        )
        .timeout(maxWait);
    if (response.statusCode != 200) {
      throw Exception('YouTube answered with error ${response.statusCode}');
    }
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  /// The streams with the sound of a video, the best one first. The next app is
  /// only asked if the streams of the one before could not be downloaded.
  Stream<StreamInfo> findStreams(String videoId) async* {
    Object? firstError;
    var hasFound = false;
    for (final (app, needsWatchPage) in _apps) {
      final StreamManifest manifest;
      try {
        manifest = await _youtube.videos.streamsClient.getManifest(
          VideoId(videoId),
          ytClients: [app],
          requireWatchPage: needsWatchPage,
        );
      } catch (e) {
        firstError ??= e;
        continue;
      }
      for (final stream in soundStreams(manifest)) {
        hasFound = true;
        yield stream;
      }
    }
    if (!hasFound) {
      throw firstError ?? Exception('This video has no sound to download.');
    }
  }

  /// The best stream of each kind. An iPhone cannot play the last one.
  static List<StreamInfo> soundStreams(StreamManifest manifest) {
    // Some videos are dubbed, and also have the sound in other languages.
    final sounds = manifest.audioOnly.where(
      (stream) => stream.audioTrack?.audioIsDefault ?? true,
    );
    return [
      sounds.where((s) => s.isMp4).sortByBitrate().firstOrNull,
      manifest.muxed.where((s) => s.isMp4).sortByBitrate().firstOrNull,
      sounds.where((s) => !s.isMp4).sortByBitrate().firstOrNull,
    ].nonNulls.toList();
  }

  /// Downloads [stream] through [client], part by part. If the connection is
  /// lost, it goes on from there, unless [isStopped].
  Stream<List<int>> open(
    StreamInfo stream,
    http.Client client, {
    required bool Function() isStopped,
  }) async* {
    final size = stream.size.totalBytes;
    var received = 0;
    var failures = 0;
    while (received < size && !isStopped()) {
      try {
        final end = min(received + _partBytes, size) - 1;
        final request = http.Request('GET', stream.url)
          ..headers['Range'] = 'bytes=$received-$end';
        final response = await client.send(request).timeout(maxWait);
        if (response.statusCode != 206) {
          throw YoutubeRefusal(response.statusCode);
        }
        await for (final data in response.stream.timeout(maxWait)) {
          received += data.length;
          failures = 0;
          yield data;
        }
      } on YoutubeRefusal {
        rethrow;
      } on Exception {
        if (++failures == _maxFailures) rethrow;
        await Future<void>.delayed(Duration(seconds: failures));
      }
    }
  }
}

/// YouTube does not give the rest of a stream.
class YoutubeRefusal implements Exception {
  final int statusCode;

  const YoutubeRefusal(this.statusCode);

  @override
  String toString() => 'YouTube refused the download (error $statusCode)';
}

/// The apps of YouTube to ask as, and whether they need the page of the video.
///
/// YouTube gives most of its apps only the first minute of a video, unless they
/// prove that they are real. When these stop working too, the ones that still do
/// are in the table INNERTUBE_CLIENTS of yt-dlp:
/// https://github.com/yt-dlp/yt-dlp/blob/master/yt_dlp/extractor/youtube/_base.py
const _apps = [
  (_iosProducer, false),
  (_visionOs, true),
  (YoutubeApiClient.androidSdkless, false),
];

const _playerUrl =
    'https://www.youtube.com/youtubei/v1/player?prettyPrint=false';

const _iosProducer = YoutubeApiClient({
  'context': {
    'client': {
      'clientName': 'IOS_PRODUCER',
      'clientVersion': '0.147.945',
      'deviceMake': 'Apple',
      'deviceModel': 'iPhone16,2',
      'userAgent':
          'com.google.ios.youtubeproducer/0.147.945 (iPhone16,2; U; CPU iOS 18_3_2 like Mac OS X;)',
      'osName': 'iPhone',
      'osVersion': '18.3.2.22D82',
      'hl': 'en',
      'timeZone': 'UTC',
      'utcOffsetMinutes': 0,
    },
  },
  'contentCheckOk': true,
  'racyCheckOk': true,
}, _playerUrl);

const _visionOs = YoutubeApiClient({
  'context': {
    'client': {
      'clientName': 'VISIONOS',
      'clientVersion': '1.02',
      'deviceMake': 'Apple',
      'deviceModel': 'RealityDevice17,1',
      'userAgent':
          'Mozilla/5.0 (Macintosh; Intel Mac OS X 15_7_3) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Safari/605.1.15',
      'osName': 'visionOS',
      'osVersion': '26.5.23O471',
      'hl': 'en',
      'timeZone': 'UTC',
      'utcOffsetMinutes': 0,
    },
  },
  'contentCheckOk': true,
  'racyCheckOk': true,
}, _playerUrl);

extension StreamFileType on StreamInfo {
  bool get isMp4 => container.name.toLowerCase() == 'mp4';

  String get fileExtension {
    if (this is MuxedStreamInfo) return 'mp4';
    return isMp4 ? 'm4a' : container.name;
  }
}
