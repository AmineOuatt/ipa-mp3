import 'dart:async';
import 'dart:io';

import 'package:youtube_explode_dart/youtube_explode_dart.dart';

import 'running_download.dart';

class YoutubeService {
  final _youtube = YoutubeExplode();

  Future<Video> video(String url) => _youtube.videos.get(VideoId(url.trim()));

  Future<Playlist> playlist(String url) =>
      _youtube.playlists.get(PlaylistId(url.trim()));

  Future<List<Video>> playlistVideos(String url) =>
      _youtube.playlists.getVideos(PlaylistId(url.trim())).toList();

  /// Downloads a video to [path] (without extension), from the first stream that
  /// works. Returns null when it is stopped.
  Future<File?> download(RunningDownload download, String path) async {
    final task = download.task;
    final streams = _bestFirst(await _manifest(VideoId(task.id)));
    if (streams.isEmpty) {
      throw Exception('No audio or media streams available for this video.');
    }

    String? error;
    for (final stream in streams) {
      final size = stream.size.totalBytes;
      final file = File('$path.${_extension(stream)}');
      final part = File('${file.path}.part');
      task.totalBytes = size;
      if (await file.exists() && await file.length() >= size) {
        task.downloadedBytes = size;
        return file;
      }

      task.downloadedBytes = 0;
      task.progress = 0;
      download.onProgress();
      try {
        download.open(part);
        if (!await _receive(stream, download)) {
          await download.discard(part);
          if (download.isStopped) {
            return null;
          }
          error =
              'Stream timed out with 0 bytes received (tag ${stream.tag}). '
              'Trying alternate stream.';
          continue;
        }
        await download.closeFile();
        if (download.isStopped) {
          return null;
        }
        task.downloadedBytes = size;
        return await part.rename(file.path);
      } catch (e) {
        if (download.isStopped) {
          return null;
        }
        error = '$e';
        await download.discard(part);
      }
    }
    if (download.isStopped) {
      return null;
    }
    throw Exception(
      error ??
          'YouTube audio stream failed or was blocked by CDN. '
              'Please tap retry.',
    );
  }

  /// Receives the whole [stream], or what comes until the download is stopped.
  /// Returns false if nothing comes at first.
  Future<bool> _receive(StreamInfo stream, RunningDownload download) async {
    var hasData = false;
    final ended = Completer<void>();
    void end() {
      if (!ended.isCompleted) ended.complete();
    }

    final patience = Timer(const Duration(milliseconds: 3500), end);
    download.stopped.then((_) => end());
    download.subscription = _youtube.videos.streamsClient
        .get(stream)
        .listen(
          (data) {
            hasData = true;
            patience.cancel();
            download.add(data);
          },
          onError: (Object error) {
            if (!ended.isCompleted) ended.completeError(error);
          },
          onDone: end,
          cancelOnError: true,
        );
    try {
      await ended.future;
    } finally {
      patience.cancel();
    }
    return hasData;
  }

  /// Asks YouTube as several of its own apps, because it often refuses some.
  Future<StreamManifest> _manifest(VideoId id) async {
    final client = _youtube.videos.streamsClient;
    for (final apps in [
      [YoutubeApiClient.android, YoutubeApiClient.ios],
      [YoutubeApiClient.androidSdkless],
      null,
    ]) {
      try {
        return await client.getManifest(
          id,
          ytClients: apps,
          requireWatchPage: false,
        );
      } catch (_) {}
    }
    return client.getManifest(id);
  }

  /// The streams worth trying. The mp4 with picture and sound comes first: it is
  /// larger, but YouTube neither slows it down nor blocks it.
  List<StreamInfo> _bestFirst(StreamManifest manifest) {
    final video = manifest.muxed.where(_isMp4).sortByBitrate().firstOrNull;
    final sound = manifest.audioOnly;
    return [
      ?video,
      ?sound.where(_isMp4).sortByBitrate().firstOrNull,
      ?sound.where((s) => !_isMp4(s)).sortByBitrate().firstOrNull,
      ?manifest.muxed.where((s) => s != video).sortByBitrate().firstOrNull,
    ];
  }

  bool _isMp4(StreamInfo stream) =>
      stream.container.name.toLowerCase() == 'mp4';

  String _extension(StreamInfo stream) => switch (stream) {
    MuxedStreamInfo() => 'mp4',
    _ when _isMp4(stream) => 'm4a',
    _ => stream.container.name,
  };
}
