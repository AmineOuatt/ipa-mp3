import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mp3/features/downloads/presentation/screens/youtube_download_screen.dart';
import 'package:mp3/features/downloads/presentation/widgets/youtube_previews.dart';
import 'package:mp3/models/models.dart';
import 'package:mp3/services/audio_library.dart';
import 'package:mp3/services/download_service.dart';
import 'package:mp3/services/youtube_playlist.dart';
import 'package:mp3/services/youtube_service.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart'
    show StreamManifest;

import 'support/test_app.dart';
import 'support/youtube_site.dart';

/// Downloading the sound of a video, from a site that acts as YouTube does.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late final service = DownloadService.instance;
  const id = 'dQw4w9WgXcQ';

  group('the download', () {
    late Directory phone;
    late YoutubeSite site;
    late FakeYoutube youtube;
    late AudioLibrary library;

    setUp(() async {
      HttpOverrides.global = null;
      phone = Directory.systemTemp.createTempSync('mp360_test');
      mockPlugins(documents: phone);
      site = await YoutubeSite.open();
      service.youtube = youtube = FakeYoutube(
        maxWait: const Duration(milliseconds: 500),
      )..streams = [site.stream(140)];
      library = AudioLibrary();
      service.onAudioDownloaded = library.addDownloaded;
      service.onGroupCreated = library.addGroup;
    });

    tearDown(() async {
      for (final task in service.tasks) {
        await service.removeTask(task.id);
      }
      await site.close();
      phone.deleteSync(recursive: true);
    });

    Future<DownloadTask> start() async {
      await service.enqueueSingleDownload(video: fakeVideo(id, 'Al-Baqarah'));
      return service.tasks.single;
    }

    Future<DownloadTask> download() async {
      final task = await start();
      await service.whenFinished(task);
      return task;
    }

    List<String> files() => [
      for (final file in Directory('${phone.path}/audios').listSync())
        if (file is File) file.uri.pathSegments.last,
    ];

    void expectWhole(DownloadTask task) {
      expect(task.error, isNull);
      expect(task.isCompleted, isTrue);
      expect(files(), ['Al-Baqarah.m4a']);
      final bytes = File(library.audios.single.path).readAsBytesSync();
      expect(bytes.length, YoutubeSite.sound.length);
      // Comparing the lists with a matcher takes minutes.
      var isSame = true;
      for (var i = 0; i < bytes.length; i++) {
        isSame = isSame && bytes[i] == YoutubeSite.sound[i];
      }
      expect(isSame, isTrue);
    }

    test('a long video is asked for in parts', () async {
      expectWhole(await download());
      expect(site.requests, ['140 0-9999999', '140 10000000-10499999']);
    });

    test('goes on from there when the connection is lost', () async {
      site.losesAt = 3000000;
      expectWhole(await download());
      expect(site.requests, hasLength(2));
      expect(site.requests.last, isNot(startsWith('140 0-')));
    });

    test('goes on from there when nothing comes any more', () async {
      site.stuckAt = 3000000;
      expectWhole(await download());
      expect(site.requests, ['140 0-9999999', '140 3000000-10499999']);
    });

    test('takes the next stream if YouTube refuses the rest', () async {
      youtube.streams = [site.stream(18), site.stream(140)];
      site.refusedFrom[18] = 10000000;
      expectWhole(await download());
      expect(site.requests, [
        '18 0-9999999',
        '18 10000000-10499999',
        '140 0-9999999',
        '140 10000000-10499999',
      ]);
    });

    test('says why it failed, and can be tried again', () async {
      site.refusedFrom[140] = 0;
      final task = await download();
      expect(task.isFailed, isTrue);
      expect(task.error, 'YouTube refused the download (error 403)');
      expect(files(), isEmpty);
      expect(library.audios, isEmpty);

      site.refusedFrom.clear();
      await service.resumeTask(task.id);
      await service.whenFinished(task);
      expectWhole(task);
    });

    test('can be stopped at any time, and started again', () async {
      site.stuckAt = 3000000;
      final task = await start();
      while (task.downloadedBytes < 3000000) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      await service.stopTask(task.id);
      expect(task.isStopped, isTrue);

      // The one that was stopped must not touch the new one.
      await service.resumeTask(task.id);
      await service.whenFinished(task);
      expectWhole(task);
      await Future<void>.delayed(const Duration(milliseconds: 1500));
      expectWhole(task);
    });

    test('a playlist goes into its folder, in its order', () async {
      await service.enqueuePlaylistDownload(
        playlist: const YoutubePlaylist(
          id: 'PL1',
          title: 'Warsh',
          author: 'Sheikh',
          videos: [
            PlaylistVideo(id: 'a', title: 'Al-Fatihah', author: 'Sheikh'),
            PlaylistVideo(id: 'b', title: 'Al-Baqarah', author: 'Sheikh'),
          ],
        ),
        customFolderName: 'Warsh',
      );
      for (final task in service.tasks) {
        await service.whenFinished(task);
        expect(task.isCompleted, isTrue);
      }
      expect(library.groups.single.name, 'Warsh');
      expect(library.audiosIn('PL1').map((audio) => audio.name), [
        'Al-Fatihah',
        'Al-Baqarah',
      ]);
    });

    test('the sound is the one of the video, not a dubbed one', () {
      AudioTrack track(String name, {required bool isDefault}) =>
          AudioTrack(displayName: name, id: name, audioIsDefault: isDefault);
      final streams = YoutubeService.soundStreams(
        StreamManifest([
          site.stream(139, track: track('Arabic', isDefault: true)),
          site.stream(140, track: track('Arabic', isDefault: true)),
          site.stream(141, track: track('English', isDefault: false)),
          site.stream(251, container: 'webm'),
        ]),
      );
      expect(streams.map((stream) => stream.tag), [140, 251]);
    });
  });

  group('the screen', () {
    late FakeYoutube youtube;

    Future<void> search(WidgetTester tester, String text) async {
      mockPlugins();
      service.youtube = youtube = FakeYoutube()
        ..videos[id] = fakeVideo(id, 'Al-Baqarah')
        ..playlists['PL1'] = const YoutubePlaylist(
          id: 'PL1',
          title: 'Warsh',
          author: 'Sheikh',
          videos: [PlaylistVideo(id: 'a', title: 'A', author: 'Sheikh')],
        );
      await tester.pumpWidget(const MaterialApp(home: YoutubeDownloadScreen()));
      await tester.enterText(find.byType(TextField), text);
      await tester.tap(find.byTooltip('Analyze URL'));
      await tester.pumpAndSettle();
      expect(youtube.videos, isNotEmpty);
    }

    testWidgets('finds a video and a playlist', (tester) async {
      await search(tester, 'https://youtube.com/shorts/$id?si=x');
      expect(find.byType(VideoPreview), findsOneWidget);

      await search(tester, 'https://youtu.be/$id?list=PL1&si=x');
      expect(find.byType(VideoPreview), findsNothing);
      expect(find.text('Sheikh • 1 videos'), findsOneWidget);
    });

    testWidgets('offers the video of a mix or of a private playlist', (
      tester,
    ) async {
      await search(tester, 'https://youtube.com/watch?v=$id&list=RD$id');
      expect(find.byType(VideoPreview), findsOneWidget);
      expect(find.byType(PlaylistPreview), findsNothing);
    });

    testWidgets('says what is wrong', (tester) async {
      await search(tester, 'surah al-baqarah');
      expect(find.text('This is not a YouTube link.'), findsOneWidget);
      await search(tester, 'https://youtube.com/playlist?list=PL2');
      expect(find.textContaining('Could not load'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
    });
  });
}
