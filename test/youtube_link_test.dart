import 'package:flutter_test/flutter_test.dart';
import 'package:mp3/services/youtube_link.dart';
import 'package:mp3/services/youtube_playlist.dart';

/// What a link leads to, and what YouTube answers about a playlist.
void main() {
  const id = 'dQw4w9WgXcQ';
  const list = 'PLZHQObOWTQDPD3MizzM2xVFitgF8hE_ab';

  void expectLink(String text, {String? video, String? playlist}) {
    final link = YoutubeLink.find(text);
    expect((link?.videoId, link?.playlistId), (video, playlist), reason: text);
  }

  test('the links of a video', () {
    for (final link in [
      'https://www.youtube.com/watch?v=$id',
      'https://youtube.com/watch?v=$id&si=AbC_123',
      'https://www.youtube.com/watch?si=AbC&v=$id',
      'https://www.youtube.com/watch?app=desktop&v=$id#t=10',
      'https://m.youtube.com/watch?v=$id&pp=ygUEdGVzdA%3D%3D',
      'https://music.youtube.com/watch?v=$id&si=x',
      'https://youtu.be/$id',
      'https://youtu.be/$id?si=AbC_123&t=30',
      'youtu.be/$id',
      'HTTPS://YouTu.be/$id',
      'https://youtube.com/shorts/$id?si=AbC_123',
      'https://www.youtube.com/shorts/$id',
      'https://www.youtube.com/live/$id?si=x',
      'https://www.youtube-nocookie.com/embed/$id?rel=0',
      'سورة البقرة كاملة\nhttps://youtu.be/$id?si=x شاهد',
      '  $id ',
    ]) {
      expectLink(link, video: id);
    }
  });

  test('the links of a playlist', () {
    expectLink('https://www.youtube.com/playlist?list=$list', playlist: list);
    expectLink('youtube.com/playlist?list=$list&si=x', playlist: list);
    expectLink(
      'https://www.youtube.com/embed/videoseries?list=$list',
      playlist: list,
    );
    for (final link in [
      'https://www.youtube.com/watch?v=$id&list=$list&index=2',
      'https://youtu.be/$id?list=$list&si=x',
    ]) {
      expectLink(link, video: id, playlist: list);
    }
  });

  test('anything else is not a link', () {
    for (final text in [
      '',
      'surah al-baqarah',
      'https://www.google.com/watch?v=$id',
      'https://notyoutube.com/watch?v=$id',
      'https://www.youtube.com/@Sheikh',
      'https://www.youtube.com/watch?v=tooshort',
    ]) {
      expectLink(text);
    }
  });

  Map<String, dynamic> video(String id, String title) => {
    'lockupViewModel': {
      'contentId': id,
      'contentType': 'LOCKUP_CONTENT_TYPE_VIDEO',
      'metadata': {
        'lockupMetadataViewModel': {
          'title': {'content': title},
          'image': {
            'decoratedAvatarViewModel': {'a11yLabel': 'Go to channel Sheikh'},
          },
        },
      },
    },
  };

  Map<String, dynamic> next(String token) => {
    'continuationItemViewModel': {
      'continuationCommand': {
        'innertubeCommand': {
          'continuationCommand': {'token': token},
        },
      },
    },
  };

  /// The first answer about a playlist, with [items] in its list.
  Map<String, dynamic> answer(List<Object> items) => {
    'contents': {
      'tabs': [
        {
          'sectionListRenderer': {
            'contents': [
              {
                'itemSectionRenderer': {'contents': items},
              },
              // This one leads to other playlists, not to the next page.
              next('other'),
            ],
          },
        },
      ],
    },
    'metadata': {
      'playlistMetadataRenderer': {'title': 'Warsh'},
    },
    'sidebar': {
      'items': [
        {
          'videoOwnerRenderer': {
            'title': {
              'runs': [
                {'text': 'Sheikh'},
              ],
            },
          },
        },
      ],
    },
  };

  test('the pages of a playlist', () {
    final first = PlaylistPage(
      answer([video('a', 'Al-Fatihah'), video('b', 'Al-Baqarah'), next('2')]),
    );
    expect((first.title, first.author), ('Warsh', 'Sheikh'));
    expect(first.videos.map((v) => (v.id, v.title, v.author)), [
      ('a', 'Al-Fatihah', 'Sheikh'),
      ('b', 'Al-Baqarah', 'Sheikh'),
    ]);
    expect(first.nextPage, '2');

    final second = PlaylistPage({
      'contents': <String, dynamic>{},
      'onResponseReceivedActions': [
        {
          'appendContinuationItemsAction': {
            'continuationItems': [video('c', 'Al Imran')],
          },
        },
      ],
    });
    expect(second.videos.single.id, 'c');
    expect(second.nextPage, isNull);
    expect(PlaylistPage(answer([video('a', 'A')])).nextPage, isNull);
  });

  test('a playlist in the old way of writing it', () {
    final page = PlaylistPage(
      answer([
        {
          'playlistVideoRenderer': {
            'videoId': 'a',
            'title': {
              'runs': [
                {'text': 'Al-Fatihah'},
              ],
            },
            'shortBylineText': {
              'runs': [
                {'text': 'Sheikh'},
              ],
            },
          },
        },
        {
          'continuationItemRenderer': {
            'continuationEndpoint': {
              'continuationCommand': {'token': '2'},
            },
          },
        },
      ]),
    );
    final video = page.videos.single;
    expect(
      (video.id, video.title, video.author),
      ('a', 'Al-Fatihah', 'Sheikh'),
    );
    expect(page.nextPage, '2');
  });

  test('a playlist that YouTube does not show', () {
    final page = PlaylistPage({
      'alerts': [
        {
          'alertRenderer': {
            'type': 'ERROR',
            'text': {
              'runs': [
                {'text': 'The playlist does not exist.'},
              ],
            },
          },
        },
      ],
    });
    expect(page.videos, isEmpty);
    expect(page.nextPage, isNull);
    expect(page.error, 'The playlist does not exist.');
  });
}
