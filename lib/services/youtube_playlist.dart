/// A playlist of YouTube, with its videos in their order.
class YoutubePlaylist {
  final String id;
  final String title;
  final String author;
  final List<PlaylistVideo> videos;

  const YoutubePlaylist({
    required this.id,
    required this.title,
    required this.author,
    required this.videos,
  });
}

class PlaylistVideo {
  final String id;
  final String title;
  final String author;

  const PlaylistVideo({
    required this.id,
    required this.title,
    required this.author,
  });

  String get url => 'https://www.youtube.com/watch?v=$id';
}

/// One answer of YouTube about a playlist, which has up to 100 of its videos.
class PlaylistPage {
  final Map<String, dynamic> _json;

  /// The videos of this page, and the token of the next one after them.
  late final List _items =
      _findVideos(_json['onResponseReceivedActions'] ?? _json['contents']) ??
      const [];

  PlaylistPage(this._json);

  String? get title =>
      _find(_json['metadata'], 'playlistMetadataRenderer')?['title'];

  String? get author =>
      _textOf(_find(_json['sidebar'], 'videoOwnerRenderer')?['title']);

  /// Why YouTube does not show the playlist, if it does not.
  String? get error =>
      _textOf(_find(_json['alerts'], 'alertRenderer')?['text']);

  /// What to ask for to get the next page, or null if this is the last one.
  String? get nextPage => _find(
    _items.where((item) => !_isVideo(item)).toList(),
    'continuationCommand',
    having: 'token',
  )?['token'];

  List<PlaylistVideo> get videos =>
      _items.where(_isVideo).map((item) => _readVideo(item)).toList();

  static PlaylistVideo _readVideo(Map item) {
    final old = item['playlistVideoRenderer'];
    if (old != null) {
      return PlaylistVideo(
        id: old['videoId'],
        title: _textOf(old['title']) ?? '',
        author: _textOf(old['shortBylineText']) ?? '',
      );
    }
    final video = item['lockupViewModel'];
    final data = _find(video['metadata'], 'lockupMetadataViewModel');
    // The name of the channel is only written on the video if the playlist has
    // several, but it is always the label of its picture.
    final channel = _find(data?['image'], 'decoratedAvatarViewModel');
    return PlaylistVideo(
      id: video['contentId'],
      title: data?['title']?['content'] ?? '',
      author: '${channel?['a11yLabel'] ?? ''}'.replaceFirst(
        'Go to channel ',
        '',
      ),
    );
  }

  /// YouTube has two ways to write a video. `lockupViewModel` is the new one.
  static bool _isVideo(Object? item) =>
      item is Map &&
      (item['lockupViewModel']?['contentType'] == 'LOCKUP_CONTENT_TYPE_VIDEO' ||
          item['playlistVideoRenderer']?['videoId'] != null);

  static String? _textOf(Object? text) {
    if (text is! Map) return null;
    final runs = text['runs'];
    return runs is List
        ? runs.map((run) => run['text']).join()
        : text['simpleText'];
  }

  /// The list with the videos, wherever it is in [json].
  static List? _findVideos(Object? json) {
    if (json is List && json.any(_isVideo)) return json;
    for (final child in _childrenOf(json)) {
      final found = _findVideos(child);
      if (found != null) return found;
    }
    return null;
  }

  /// The object called [key], wherever it is in [json].
  static Map? _find(Object? json, String key, {String? having}) {
    if (json is Map) {
      final value = json[key];
      if (value is Map && (having == null || value[having] != null)) {
        return value;
      }
    }
    for (final child in _childrenOf(json)) {
      final found = _find(child, key, having: having);
      if (found != null) return found;
    }
    return null;
  }

  static Iterable<Object?> _childrenOf(Object? json) => switch (json) {
    Map() => json.values,
    List() => json,
    _ => const [],
  };
}
