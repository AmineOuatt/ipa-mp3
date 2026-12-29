import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mp3/models/models.dart';
import 'package:mp3/services/audio_library.dart';
import 'package:mp3/services/download_service.dart';

import 'support/audio_site.dart';
import 'support/test_app.dart';

/// An audio that is played from the internet becomes the downloaded one.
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

  LoopBookmark segment(String id) => LoopBookmark(
    id: id,
    name: id,
    start: Duration.zero,
    end: const Duration(seconds: 1),
  );

  SavedAudioEntry use(int surah, {String folder = ''}) {
    final audio = SavedAudioEntry(
      path: '${site.url}$folder${'$surah'.padLeft(3, '0')}.mp3',
      name: 'Sheikh - Surah $surah',
      sourceReciterName: 'Sheikh',
      sourceSurahName: 'Surah $surah',
      sourceSurahId: '$surah',
      sourceReading: Reading.warsh,
    );
    library.audios.add(audio);
    return audio;
  }

  Future<DownloadTask> download(SavedAudioEntry audio) async {
    final task = await service.downloadOnlineAudio(audio);
    await service.whenFinished(task);
    return task;
  }

  Future<void> downloadInBrowser(int surah, {String folder = ''}) async {
    await service.enqueueSingleSurahDownload(
      reciterName: 'Sheikh',
      surah: {'id': surah, 'name': 'Surah $surah'},
      audioUrl: '${site.url}$folder${'$surah'.padLeft(3, '0')}.mp3',
    );
    for (final task in service.tasks) {
      await service.whenFinished(task);
    }
  }

  Future<void> downloadFolder(int count, {String folder = ''}) async {
    await service.enqueueQuranReciterDownload(
      reciterName: 'Sheikh',
      serverUrl: '${site.url}$folder',
      suwarToDownload: [
        for (var id = 1; id <= count; id++) {'id': id, 'name': 'Surah $id'},
      ],
    );
    for (final task in service.tasks) {
      await service.whenFinished(task);
    }
  }

  List<int> bytesOf(SavedAudioEntry audio) =>
      {...File(audio.path).readAsBytesSync()}.toList();

  /// The audios on the phone, without the lists of the folders. A list is written
  /// to a second file first, which can still be there for a moment.
  List<File> files() => Directory('${phone.path}/audios')
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => !file.path.contains('.playlist.json'))
      .toList();

  test('it is the same entry, with its name, segments and group', () async {
    final audio = use(2)
      ..name = 'My name'
      ..groupId = 'mine'
      ..segments.add(segment('a'));
    use(1).groupId = 'mine';
    use(3).groupId = 'mine';

    final task = await download(audio);

    expect(task.isCompleted, isTrue);
    expect(library.audios, hasLength(3));
    expect(library.find(audio.path), same(audio));
    expect(audio.isOnline, isFalse);
    expect(bytesOf(audio), [2]);
    expect(audio.name, 'My name');
    expect(audio.segments.single.id, 'a');
    expect(audio.sourceReading, Reading.warsh);
    // It stays between the other two.
    expect(library.audiosIn('mine').map((a) => a.sourceSurahId), [
      '1',
      '2',
      '3',
    ]);
    // Everything is there after closing the app.
    final saved = SavedAudioEntry.fromJson(audio.toJson());
    expect(saved.path, audio.path);
    expect(saved.playlistIndex, 2);
  });

  test('exactly this recitation, when a reciter has several', () async {
    await downloadInBrowser(1);
    final first = library.audios.single;
    final other = use(1, folder: 'warsh/');
    await download(other);

    expect(library.audios, hasLength(2));
    expect(bytesOf(first), [1]);
    expect(bytesOf(other), [101]);

    // And two of them at the same time.
    final one = use(2);
    final two = use(2, folder: 'warsh/');
    await Future.wait([download(one), download(two)]);
    expect(bytesOf(one), [2]);
    expect(bytesOf(two), [102]);
    expect(library.audios, hasLength(4));
  });

  test('the folder of the other recitation does not count', () async {
    await downloadFolder(2);
    final other = use(1, folder: 'warsh/');
    await downloadFolder(2);
    expect(other.isOnline, isTrue);

    await download(other);
    expect(bytesOf(other), [101]);
    expect(library.audios, hasLength(3));
  });

  test('a recitation that is on the phone is not downloaded again', () async {
    for (final saveFile in [downloadInBrowser, downloadFolder]) {
      await saveFile(1);
      library.audios.single.segments.add(segment('file'));
      final audio = use(1)..segments.add(segment('online'));
      service.clearCompleted();

      await download(audio);

      expect(library.audios.single, same(audio));
      expect(audio.segments.map((s) => s.id), ['online', 'file']);
      expect(bytesOf(audio), [1]);
      expect(files(), hasLength(1));

      library.audios.clear();
      files().single.deleteSync();
    }
  });

  test('a download from the browser counts too', () async {
    final one = use(1);
    await downloadInBrowser(1);
    expect(library.audios.single, same(one));
    expect(bytesOf(one), [1]);

    final two = use(2)..groupId = 'mine';
    final three = use(3);
    await downloadFolder(3);
    expect(library.audios, hasLength(3));
    expect([two.isOnline, three.isOnline], [false, false]);
    // The user has put this one in another group.
    expect(two.groupId, 'mine');
    expect(three.groupId, library.groups.single.id);
  });

  test('goes on after it was stopped, or without internet', () async {
    site.stuck.add(1);
    final audio = use(1);
    final task = await service.downloadOnlineAudio(audio);
    while (task.downloadedBytes == 0) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    await service.stopTask(task.id);
    await service.whenFinished(task);
    expect(audio.isOnline, isTrue);

    site.stuck.clear();
    site.requests.clear();
    expect(await download(audio), same(task));
    expect(site.requests, ['001 20000-']);
    expect(bytesOf(audio), [1]);

    site.isBroken = true;
    final other = use(2);
    expect((await download(other)).isFailed, isTrue);
    expect(other.isOnline, isTrue);
    site.isBroken = false;
    expect((await download(other)).isCompleted, isTrue);
    expect(bytesOf(other), [2]);
  });

  test('pressing twice downloads once', () async {
    final audio = use(1);
    final tasks = await Future.wait([
      service.downloadOnlineAudio(audio),
      service.downloadOnlineAudio(audio),
    ]);
    expect(tasks.first, same(tasks.last));
    await service.whenFinished(tasks.first);
    expect(site.requests, ['001']);
    await downloadInBrowser(1);
    expect(files(), hasLength(1));
    expect(library.audios, hasLength(1));
  });

  test('an old entry that only has a name', () async {
    final audio = SavedAudioEntry(path: '${site.url}001.mp3', name: 'A: "b"?');
    library.audios.add(audio);
    await download(audio);
    expect(audio.name, 'A: "b"?');
    expect(bytesOf(audio), [1]);
    expect(library.audios, hasLength(1));
  });
}
