import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mp3/models/models.dart';
import 'package:mp3/services/audio_library.dart';
import 'package:mp3/services/download_service.dart';
import 'package:mp3/services/playlist_file.dart';

import 'support/audio_site.dart';
import 'support/test_app.dart';

/// Downloading a whole reciter, and going on after it was stopped.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late final service = DownloadService.instance;

  late Directory phone;
  late AudioSite site;
  late AudioLibrary library;

  setUp(() async {
    HttpOverrides.global = null;
    phone = Directory.systemTemp.createTempSync('mp360_test');
    mockPlugins(documents: phone);
    site = await AudioSite.open();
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

  String pathOf(String file) => '${phone.path}/audios/Sheikh/$file';

  void saveFile(String file) => File(pathOf(file))
    ..createSync(recursive: true)
    ..writeAsBytesSync(List.filled(AudioSite.fileSize, 1));

  SavedAudioEntry entry(int surah, {String? group}) => SavedAudioEntry(
    path: pathOf('00$surah - Surah $surah.mp3'),
    name: 'Sheikh - Surah $surah',
    groupId: group,
    playlistIndex: surah,
  );

  Future<Map<String, int>> downloadAll(int count) =>
      service.enqueueQuranReciterDownload(
        reciterName: 'Sheikh',
        serverUrl: site.url,
        suwarToDownload: [
          for (var id = 1; id <= count; id++) {'id': id, 'name': 'Surah $id'},
        ],
        customFolderName: 'Sheikh',
      );

  Future<void> waitUntil(bool Function() isDone) async {
    final end = DateTime.now().add(const Duration(seconds: 10));
    while (!isDone()) {
      if (DateTime.now().isAfter(end)) fail('Waited too long');
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
  }

  Future<void> finish() =>
      waitUntil(() => service.tasks.every((task) => task.isCompleted));

  test('goes on in the same folder after it was stopped', () async {
    site.stuck.addAll([4, 5]);
    await downloadAll(5);
    await waitUntil(
      () =>
          library.audios.length == 3 &&
          service.tasks.where((task) => task.downloadedBytes > 0).length == 5,
    );
    await service.stopAll();

    site.stuck.clear();
    site.requests.clear();
    expect(await downloadAll(5), {'skipped': 3, 'remaining': 2});
    await finish();

    expect(library.groups, hasLength(1));
    expect(library.audiosIn(library.groups.single.id), hasLength(5));
    expect(site.requests, unorderedEquals(['004 20000-', '005 20000-']));
    for (var id = 1; id <= 5; id++) {
      final file = File(pathOf('00$id - Surah $id.mp3'));
      expect(file.readAsBytesSync(), List.filled(AudioSite.fileSize, id));
    }
    expect(Directory('${phone.path}/audios').listSync(), hasLength(1));
  });

  test('the folders of older versions become one folder', () async {
    library.groups = [
      AudioGroup(id: '111', name: 'Sheikh', isExpanded: false),
      AudioGroup(id: '222', name: 'Other'),
      AudioGroup(id: '333', name: 'Sheikh'),
    ];
    library.audios = [
      entry(1, group: '111'),
      entry(2, group: '222'),
      entry(3, group: '333'),
    ];
    for (final id in [1, 2, 3]) {
      saveFile('00$id - Surah $id.mp3');
    }

    expect(await downloadAll(4), {'skipped': 3, 'remaining': 1});
    await finish();

    expect(library.groups.map((group) => group.name), ['Sheikh', 'Other']);
    expect(library.groups.first.isExpanded, isFalse);
    expect(
      library.audiosIn(library.groups.first.id).map((a) => a.playlistIndex),
      [1, 3, 4],
    );
    // The user moved this one to another folder.
    expect(library.audiosIn('222').single.playlistIndex, 2);
  });

  test('keeps the names and segments of what is already there', () async {
    await downloadAll(1);
    await finish();
    library.audios.single
      ..name = 'My name'
      ..segments.add(
        LoopBookmark(
          id: 's',
          name: 'Verse',
          start: Duration.zero,
          end: const Duration(seconds: 1),
        ),
      );

    await downloadAll(2);
    await finish();

    expect(library.audios, hasLength(2));
    expect(library.audios.first.name, 'My name');
    expect(library.audios.first.segments.single.name, 'Verse');
  });

  test('a surah that was downloaded alone is not downloaded again', () async {
    await service.enqueueSingleSurahDownload(
      reciterName: 'Sheikh',
      surah: {'id': 1, 'name': 'Surah 1'},
      audioUrl: '${site.url}001.mp3',
    );
    await finish();
    expect(library.audios.single.groupId, isNull);

    expect(await downloadAll(2), {'skipped': 1, 'remaining': 1});
    await finish();

    expect(site.requests, ['001', '002']);
    expect(library.audiosIn(library.groups.single.id), hasLength(2));
  });

  test('a surah whose file was deleted is downloaded again', () async {
    await downloadAll(1);
    await finish();
    File(pathOf('001 - Surah 1.mp3')).deleteSync();

    expect(await downloadAll(1), {'skipped': 0, 'remaining': 1});
    await finish();
    expect(File(pathOf('001 - Surah 1.mp3')).existsSync(), isTrue);
  });

  test('stopping many downloads does not damage the list', () async {
    site.stuck.addAll([1, 2]);
    await downloadAll(114);
    await service.stopAll();

    final list = PlaylistFile(Directory('${phone.path}/audios/Sheikh'));
    late Iterable<dynamic> statuses;
    for (var i = 0; i < 20; i++) {
      final items = (await list.read())!['items'] as List;
      statuses = items.map((item) => item['status']);
    }
    expect(statuses, List.filled(114, 'stopped'));
  });
}
