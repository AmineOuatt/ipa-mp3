import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mp3/models/models.dart';
import 'package:mp3/services/download_service.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

import 'support/fake_youtube.dart';
import 'support/test_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final youtube = FakeYoutube();
  // The service keeps the connection it is created with.
  late final service = http.runWithClient(
    () => DownloadService.instance,
    youtube.client,
  );

  late Directory phone;
  late List<SavedAudioEntry> received;
  late List<AudioGroup> groups;

  setUp(() {
    phone = Directory.systemTemp.createTempSync('mp360_test');
    mockPlugins(documents: phone);
    youtube.reset();
    received = [];
    groups = [];
    service.onAudioDownloaded = received.add;
    service.onGroupCreated = groups.add;
  });

  tearDown(() async {
    for (final task in service.tasks) {
      await service.removeTask(task.id);
    }
    phone.deleteSync(recursive: true);
  });

  File file(String path) => File('${phone.path}/audios/$path');

  Future<void> waitFor(bool Function() ready) async {
    while (!ready()) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }

  Future<void> finish() =>
      waitFor(() => !service.tasks.any((task) => task.isActive));

  Video video(int number) => Video(
    VideoId('video-0000$number'),
    'Lesson $number',
    'Teacher',
    ChannelId('UC0000000000000000000000'),
    null,
    null,
    null,
    '',
    const Duration(minutes: 1),
    ThumbnailSet('video-0000$number'),
    null,
    const Engagement(0, null, null),
    false,
  );

  final playlist = Playlist(
    PlaylistId('PL0000000000000000000000000000000'),
    'Course',
    'Teacher',
    '',
    const ThumbnailSet(''),
    const Engagement(0, null, null),
    2,
  );

  test('a video is saved from its stream with sound and picture', () async {
    await service.enqueueSingleDownload(video: video(1));
    await finish();

    expect(youtube.requests, ['18']);
    expect(file('Lesson 1.mp4').lengthSync(), FakeYoutube.streamBytes);
    expect(received.single.name, 'Lesson 1');
    expect(received.single.path, endsWith('audios/Lesson 1.mp4'));
    expect(received.single.sourceReciterName, 'Teacher');
    expect(service.tasks.single.status, DownloadStatus.completed);
    expect(service.tasks.single.progress, 1);
  });

  test('a stream that sends nothing is replaced by the next one', () async {
    youtube.stuck['18'] = 0;
    await service.enqueueSingleDownload(video: video(1));
    await finish();

    expect(youtube.requests, ['18', '140']);
    expect(received.single.path, endsWith('audios/Lesson 1.m4a'));
    expect(file('Lesson 1.m4a').parent.listSync(), hasLength(1));
  });

  test('a video already on the phone is not downloaded again', () async {
    file('Lesson 1.mp4')
      ..createSync(recursive: true)
      ..writeAsBytesSync(List.filled(FakeYoutube.streamBytes, 1));
    await service.enqueueSingleDownload(video: video(1));
    await finish();

    expect(youtube.requests, isEmpty);
    expect(received, hasLength(1));
  });

  test('a refused video fails, and can be tried again', () async {
    youtube.refused.add('video-00001');
    await service.enqueueSingleDownload(video: video(1));
    await finish();
    expect(service.tasks.single.status, DownloadStatus.failed);
    expect(service.tasks.single.error, isNotEmpty);
    expect(received, isEmpty);

    youtube.refused.clear();
    await service.resumeTask(service.tasks.single.id);
    await finish();
    expect(service.tasks.single.status, DownloadStatus.completed);
    expect(service.tasks.single.error, isNull);
  });

  test('a playlist becomes a numbered folder', () async {
    final result = await service.enqueuePlaylistDownload(
      playlist: playlist,
      videos: [video(1), video(2)],
      customFolderName: 'My course',
    );
    await finish();

    expect(result, {'skipped': 0, 'remaining': 2});
    expect(groups.single.name, 'My course');
    expect(received.map((e) => e.groupId).toSet(), {playlist.id.value});
    expect(received.map((e) => e.playlistIndex), unorderedEquals([1, 2]));
    expect(file('My course/001 - Lesson 1.mp4').existsSync(), isTrue);
    expect(file('My course/002 - Lesson 2.mp4').existsSync(), isTrue);
  });

  test('a playlist downloaded again only gets the new videos', () async {
    file('My course/.playlist.json')
      ..createSync(recursive: true)
      ..writeAsStringSync(
        jsonEncode({
          'playlistId': playlist.id.value,
          'items': [
            {
              'videoId': 'video-00001',
              'filename': '001 - Old name.m4a',
              'status': 'done',
            },
          ],
        }),
      );
    file('My course/001 - Old name.m4a').writeAsBytesSync(List.filled(2000, 1));

    final result = await service.enqueuePlaylistDownload(
      playlist: playlist,
      videos: [video(1), video(2)],
      customFolderName: 'Another name',
    );
    await finish();

    expect(result, {'skipped': 1, 'remaining': 1});
    expect(groups.single.name, 'My course');
    expect(youtube.requests, ['18']);
    expect(
      received.map((e) => e.path.split('/').last),
      unorderedEquals(['001 - Old name.m4a', '002 - Lesson 2.mp4']),
    );
  });

  test('a stopped video starts over when it is resumed', () async {
    youtube.stuck['18'] = 1000;
    await service.enqueueSingleDownload(video: video(1));
    final task = service.tasks.single;
    await waitFor(() => task.downloadedBytes == 1000);

    await service.stopTask(task.id);
    expect(task.status, DownloadStatus.stopped);
    expect(file('Lesson 1.mp4.part').lengthSync(), 1000);

    youtube.stuck.clear();
    await service.resumeTask(task.id);
    await finish();

    expect(youtube.requests, ['18', '18']);
    expect(file('Lesson 1.mp4').lengthSync(), FakeYoutube.streamBytes);
    expect(received, hasLength(1));
  });

  test('a blocked stream is replaced by the next one', () async {
    youtube.blocked.add('18');
    await service.enqueueSingleDownload(video: video(1));
    await finish();

    expect(youtube.requests.last, '140');
    expect(service.tasks.single.status, DownloadStatus.completed);
  });

  test('stopping a video lets the next one start', () async {
    youtube.stuck['18'] = 1000;
    for (final number in [1, 2, 3]) {
      await service.enqueueSingleDownload(video: video(number));
    }
    final [first, _, third] = service.tasks;
    await waitFor(() => first.downloadedBytes == 1000);
    expect(third.status, DownloadStatus.pending);

    youtube.stuck.clear();
    await service.stopTask(first.id);
    await waitFor(() => third.isCompleted);
  });

  test('a video stopped before it begins asks for nothing more', () async {
    youtube.stuck['18'] = 0;
    await service.enqueueSingleDownload(video: video(1));
    await waitFor(() => youtube.requests.isNotEmpty);
    await service.stopTask(service.tasks.single.id);
    await Future<void>.delayed(const Duration(seconds: 4));

    expect(youtube.requests, ['18']);
    expect(service.tasks.single.status, DownloadStatus.stopped);
  });
}
