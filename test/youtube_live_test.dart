import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mp3/services/youtube_link.dart';
import 'package:mp3/services/youtube_service.dart';

/// Whether YouTube still works as the app expects. It needs the internet, so it
/// only runs when it is asked for:
///
///     flutter test test/youtube_live_test.dart --dart-define=live=true
void main() {
  const skip = bool.fromEnvironment('live') ? null : 'Needs the internet';
  final service = YoutubeService();
  setUp(() => HttpOverrides.global = null);

  // YouTube gives everyone the beginning of a video. Only the end tells whether
  // it can be downloaded.
  for (final (name, link) in [
    ('two hours', 'https://youtu.be/gem_NVhMcv0?si=x'),
    ('a short one', 'https://youtube.com/shorts/jNQXAC9IVRw?si=x'),
    ('for children', 'https://www.youtube.com/watch?v=XqZsoesa55w'),
  ]) {
    test('the first stream of a video is complete: $name', () async {
      final id = YoutubeLink.find(link)!.videoId!;
      expect((await service.fetchVideo(id)).title, isNotEmpty);

      final stream = await service.findStreams(id).first;
      expect(stream.fileExtension, 'm4a');
      final size = stream.size.totalBytes;
      final response = await http.get(
        stream.url,
        headers: {'Range': 'bytes=${size - 1000}-${size - 1}'},
      );
      expect(response.statusCode, 206);
      expect(response.bodyBytes, hasLength(1000));
    }, skip: skip);
  }

  test('a playlist with several pages', () async {
    final link = YoutubeLink.find(
      'https://www.youtube.com/playlist?list=PLFgquLnL59alCl_2TQvOiD5Vgm1hCaGSI',
    )!;
    final playlist = await service.fetchPlaylist(link.playlistId!);
    expect(playlist.title, isNotEmpty);
    expect(playlist.author, isNotEmpty);
    expect(playlist.videos.length, greaterThan(100));
    expect(playlist.videos.every((video) => video.title.isNotEmpty), isTrue);
  }, skip: skip);
}
