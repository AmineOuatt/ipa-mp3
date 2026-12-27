import 'package:youtube_explode_dart/youtube_explode_dart.dart';

/// Finds videos and playlists on YouTube, and the streams to download them.
class YoutubeService {
  final YoutubeExplode _youtube = YoutubeExplode();

  Future<Video> fetchVideoMetadata(String url) async {
    return _youtube.videos.get(VideoId(url.trim()));
  }

  Future<Playlist> fetchPlaylistMetadata(String url) async {
    return _youtube.playlists.get(PlaylistId(url.trim()));
  }

  Future<List<Video>> fetchPlaylistVideos(String url) async {
    return _youtube.playlists.getVideos(PlaylistId(url.trim())).toList();
  }

  Stream<List<int>> open(StreamInfo stream) =>
      _youtube.videos.streamsClient.get(stream);

  /// The streams that can be downloaded for a video, the best one first.
  Future<List<StreamInfo>> findStreams(String videoId) async {
    final manifest = await _fetchManifest(VideoId(videoId));
    if (manifest.streams.isEmpty) {
      throw Exception('No playable streams found for this YouTube video.');
    }

    // Video with sound comes first: it is not slowed down, and YouTube checks
    // it the least.
    final mp4Video = manifest.muxed
        .where((s) => s.isMp4)
        .sortByBitrate()
        .firstOrNull;
    final streams = <StreamInfo?>[
      mp4Video,
      manifest.audioOnly.where((s) => s.isMp4).sortByBitrate().firstOrNull,
      manifest.audioOnly.where((s) => !s.isMp4).sortByBitrate().firstOrNull,
      manifest.muxed.where((s) => s != mp4Video).sortByBitrate().firstOrNull,
    ].nonNulls.toList();
    if (streams.isEmpty) {
      throw Exception('No audio or media streams available for this video.');
    }
    return streams;
  }

  /// Asks for the streams in several ways, because YouTube refuses some.
  Future<StreamManifest> _fetchManifest(VideoId videoId) async {
    final streams = _youtube.videos.streamsClient;
    for (final clients in [
      [YoutubeApiClient.android, YoutubeApiClient.ios],
      [YoutubeApiClient.androidSdkless],
      null,
    ]) {
      try {
        return await streams.getManifest(
          videoId,
          ytClients: clients,
          requireWatchPage: false,
        );
      } catch (_) {}
    }
    return streams.getManifest(videoId);
  }
}

extension StreamFileType on StreamInfo {
  bool get isMp4 => container.name.toLowerCase() == 'mp4';

  String get fileExtension {
    if (this is MuxedStreamInfo) return 'mp4';
    return isMp4 ? 'm4a' : container.name;
  }
}
