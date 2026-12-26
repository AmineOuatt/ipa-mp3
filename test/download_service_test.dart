import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mp3/models/models.dart';
import 'package:mp3/services/download_folder.dart';
import 'package:mp3/services/download_service.dart';

import 'support/fake_site.dart';
import 'support/test_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late final service = DownloadService.instance;

  late Directory phone;
  late FakeSite site;
  late List<SavedAudioEntry> received;
  late List<AudioGroup> groups;

  setUp(() {
    phone = Directory.systemTemp.createTempSync('mp360_test');
    mockPlugins(documents: phone);
    site = FakeSite();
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
  Map<String, dynamic> playlist(String folder) =>
      jsonDecode(file('$folder/.playlist.json').readAsStringSync());

  /// Waits until every download has ended, one way or another.
  Future<void> finish() async {
    while (service.tasks.any((task) => task.isActive)) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }

  Future<void> downloadSurah(int id, String name) =>
      service.enqueueSingleSurahDownload(
        reciterName: 'Sheikh',
        surah: {'id': id, 'name': name},
        audioUrl: 'https://audio.test/s/${'$id'.padLeft(3, '0')}.mp3',
      );

  Future<Map<String, int>> downloadAll(List<int> surahs) =>
      service.enqueueQuranReciterDownload(
        reciterName: 'Sheikh',
        serverUrl: 'https://audio.test/s/',
        suwarToDownload: [
          for (final id in surahs) {'id': id, 'name': 'Surah $id'},
        ],
        customFolderName: 'My folder',
      );

  test('a surah goes into the folder of its reciter', () async {
    await site.run(() async {
      await downloadSurah(1, 'Fatiha');
      await finish();
    });

    expect(file('Sheikh/Sheikh - Fatiha.mp3').lengthSync(), 60000);
    expect(received.single.name, 'Sheikh - Fatiha');
    expect(received.single.sourceReciterName, 'Sheikh');
    expect(received.single.path, endsWith('Sheikh/Sheikh - Fatiha.mp3'));
    expect(service.tasks.single.status, DownloadStatus.completed);
  });

  test('continues a file that was cut off', () async {
    file('Sheikh/Sheikh - Fatiha.mp3.part')
      ..createSync(recursive: true)
      ..writeAsBytesSync(List.filled(1000, 1));
    await site.run(() async {
      await downloadSurah(1, 'Fatiha');
      await finish();
    });

    expect(site.requests, ['/s/001.mp3 bytes=1000-']);
    expect(file('Sheikh/Sheikh - Fatiha.mp3').lengthSync(), 60000);
  });

  test('a missing file fails, and can be tried again', () async {
    await site.run(() async {
      await downloadSurah(3, 'Imran');
      await finish();
      expect(service.tasks.single.status, DownloadStatus.failed);
      expect(service.tasks.single.error, 'HTTP error 404');

      await service.resumeTask(service.tasks.single.id);
      await finish();
    });

    expect(site.requests, hasLength(2));
    expect(received, isEmpty);
  });

  test('a whole reciter becomes a folder', () async {
    late Map<String, int> result;
    await site.run(() async {
      result = await downloadAll([1, 2]);
      await finish();
    });

    expect(result, {'skipped': 0, 'remaining': 2});
    expect(groups.single.name, 'My folder');
    expect(received.map((e) => e.playlistIndex), unorderedEquals([1, 2]));
    expect(received.map((e) => e.groupId).toSet(), {groups.single.id});
    expect(file('My folder/001 - Surah 1.mp3').existsSync(), isTrue);
  });

  test('a folder remembers its files', () async {
    await site.run(() async {
      await downloadAll([1, 2, 4, 5, 6]);
      await finish();
    });

    Iterable<dynamic> statuses() =>
        (playlist('My folder')['items'] as List).map((item) => item['status']);
    while (statuses().any((status) => status != 'done')) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    final saved = playlist('My folder');
    expect(saved['items'], hasLength(5));
    expect(saved.keys, [
      'playlistId',
      'playlistTitle',
      'totalItems',
      'updatedAt',
      'items',
    ]);
    expect(saved['playlistId'], 'quran_Sheikh');
    expect(saved['items'][0], {
      'index': 1,
      'videoId': 'quran_Sheikh_1',
      'title': 'Sheikh - Surah 1',
      'filename': '001 - Surah 1.mp3',
      'status': 'done',
    });
  });

  test('a whole reciter skips the surahs already on the phone', () async {
    file('My folder/001 - Surah 1.mp3')
      ..createSync(recursive: true)
      ..writeAsBytesSync(List.filled(60000, 1));
    await site.run(() async {
      expect(await downloadAll([1, 2]), {'skipped': 1, 'remaining': 1});
      await finish();
    });

    expect(site.requests, ['/s/002.mp3']);
    expect(received, hasLength(2));
  });

  test('a reciter downloaded again keeps the same group', () async {
    await site.run(() async {
      await downloadAll([1]);
      await finish();
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await downloadAll([1, 2]);
      await finish();
    });

    expect(groups.map((group) => group.id).toSet(), hasLength(1));
  });

  test('a cut connection keeps what was received', () async {
    site.cutAfter = 1000;
    await site.run(() async {
      await downloadSurah(1, 'Fatiha');
      await finish();
      expect(service.tasks.single.status, DownloadStatus.failed);

      site.cutAfter = null;
      await service.resumeTask(service.tasks.single.id);
      await finish();
    });

    expect(site.requests, ['/s/001.mp3', '/s/001.mp3 bytes=1000-']);
    expect(file('Sheikh/Sheikh - Fatiha.mp3').lengthSync(), 60000);
  });

  test('downloads two files at a time', () async {
    var most = 0;
    final watch = service.tasksStream.listen((_) {
      if (service.activeCount > most) most = service.activeCount;
    });
    await site.run(() async {
      await downloadAll([1, 2, 4, 5, 6]);
      await finish();
    });
    await watch.cancel();

    expect(most, 2);
    expect(received, hasLength(5));
  });

  test('stopped downloads wait until they are resumed', () async {
    await site.run(() async {
      await downloadAll([1, 2, 4]);
      await service.stopAll();
      expect(service.tasks.where((t) => t.isActive), isEmpty);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      await service.resumeAll();
      await finish();
    });

    expect(service.tasks.map((t) => t.status).toSet(), {
      DownloadStatus.completed,
    });
  });

  test('a removed download leaves nothing behind', () async {
    await site.run(() async {
      await downloadAll([1, 3]);
      await finish();
    });
    await service.removeTask('quran_Sheikh_3');

    expect(service.tasks.map((t) => t.id), ['quran_Sheikh_1']);
    expect(
      phone.listSync(recursive: true).where((f) => f.path.endsWith('.part')),
      isEmpty,
    );
  });

  test('downloads cut off by closing the app are marked as stopped', () async {
    file('F/.playlist.json')
      ..createSync(recursive: true)
      ..writeAsStringSync(
        jsonEncode({
          'items': [
            {'status': 'downloading'},
            {'status': 'done'},
          ],
        }),
      );
    await service.init();

    final items = playlist('F')['items'] as List;
    expect(items.map((e) => e['status']), ['stopped', 'done']);
  });

  test('file names have no forbidden characters', () {
    expect(safeFilename(r' a/b:c*  d?"<e>| '), 'a_b_c_ d___e__');
  });
}
