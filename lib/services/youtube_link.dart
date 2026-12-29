/// Where a link of YouTube leads: to a video, to a playlist, or to a video that
/// is opened from a playlist.
class YoutubeLink {
  final String? videoId;
  final String? playlistId;

  const YoutubeLink({this.videoId, this.playlistId});

  static final _link = RegExp(
    r'(?<![\w.-])(?:[\w-]+\.)*(?:youtube\.com|youtube-nocookie\.com|youtu\.be)/\S+',
    caseSensitive: false,
  );
  static final _videoId = RegExp(
    r'(?:youtu\.be/|[?&]v=|/(?:shorts|live|embed|v)/)([\w-]{11})(?![\w-])',
    caseSensitive: false,
  );
  static final _playlistId = RegExp(r'[?&]list=([\w-]+)');
  static final _onlyId = RegExp(r'^[\w-]{11}$');

  /// The first link in [text], which can have other words around it, as when it
  /// comes from the Share button of an app. Null if there is none.
  static YoutubeLink? find(String text) {
    final trimmed = text.trim();
    if (_onlyId.hasMatch(trimmed)) return YoutubeLink(videoId: trimmed);

    for (final match in _link.allMatches(trimmed)) {
      final link = match[0]!;
      final videoId = _videoId.firstMatch(link)?[1];
      final playlistId = _playlistId.firstMatch(link)?[1];
      if (videoId != null || playlistId != null) {
        return YoutubeLink(
          // The address of a playlist inside another page has this word there.
          videoId: videoId == 'videoseries' ? null : videoId,
          playlistId: playlistId,
        );
      }
    }
    return null;
  }
}
