import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mp3/services/download_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_site.dart';
import 'support/test_app.dart';

void main() {
  final phone = Directory.systemTemp.createTempSync('mp360_screens_test');
  tearDownAll(() => phone.deleteSync(recursive: true));

  /// Downloads two surahs. The site does not have the second one.
  Future<void> download(TestApp app) => app.tester.runAsync(
    () => FakeSite().run(() async {
      final service = DownloadService.instance;
      for (final (id, name) in [(1, 'Fatiha'), (3, 'Imran')]) {
        await service.enqueueSingleSurahDownload(
          reciterName: 'Sheikh',
          surah: {'id': id, 'name': name},
          audioUrl: 'https://audio.test/s/00$id.mp3',
        );
      }
      while (service.tasks.any((task) => task.isActive)) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
    }),
  );

  void expectQueue() {
    expect(find.text('Sheikh - Fatiha'), findsOneWidget);
    expect(find.text('Sheikh - Imran'), findsOneWidget);
    expect(find.text('Folder: Sheikh'), findsNWidgets(2));
    expect(find.text('HTTP error 404'), findsOneWidget);
    expect(find.text('Resume All'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    expect(find.byTooltip('Retry'), findsOneWidget);
  }

  testApp('the queue shows what is done and what failed', (app) async {
    await download(app);
    await app.tap(find.byTooltip('YouTube Downloader'));
    expectQueue();
    await app.tap(find.text('Clear'));
    expect(find.text('Sheikh - Fatiha'), findsNothing);
    await app.tap(find.byTooltip('Remove'));
    expect(find.textContaining('No downloads in queue'), findsOneWidget);
  }, documents: phone);

  testApp('the queue also opens from the surahs', (app) async {
    await download(app);
    await FakeSite().run(() async {
      await app.tap(find.byTooltip('Browse Quran API'));
      await app.tap(find.text('Hafs reciter'));
    });
    await app.tap(find.byTooltip('View Download Queue'));
    expectQueue();
    await app.tap(find.text('Clear Done'));
    expect(find.text('Sheikh - Fatiha'), findsNothing);
    await app.tap(find.byTooltip('Remove'));
    expect(find.text('No downloads in queue'), findsOneWidget);
  }, documents: phone);

  testApp('a download may end after the screen is closed', (app) async {
    final saved = await app.savedLibrary();
    await app.tester.pumpWidget(const SizedBox());
    await download(app);
    expect(await app.savedLibrary(), saved);
  }, documents: phone);

  testApp('YouTube links that are not understood give an error', (app) async {
    await app.tap(find.byTooltip('YouTube Downloader'));
    await app.tester.enterText(find.byType(TextField), 'nonsense');
    await app.tap(find.byTooltip('Analyze URL'));

    expect(find.textContaining('Could not load YouTube URL'), findsOneWidget);
  });

  testApp('the language is changed at once, and remembered', (app) async {
    await app.tap(find.byTooltip('Settings'));
    expect(find.text('Settings'), findsOneWidget);
    await app.tap(find.text('العربية'));

    expect(find.text('Settings'), findsNothing);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('app_language_code'), 'ar');
  });

  testApp('opens in the chosen language', (app) async {
    expect(find.text('No Audio Loaded'), findsNothing);
  }, saved: {'app_language_code': 'ar'});

  testApp('the small player controls the audio from other screens', (
    app,
  ) async {
    await app.import('/a.mp3');
    await app.tap(find.byTooltip('Settings'));
    app.player.log.clear();
    await app.tap(find.byTooltip('Pause'));
    await app.tap(find.byTooltip('Pass +5s'));

    expect(app.player.log.first, 'pause');
    expect(app.player.log.last, matches(r'^seek [56]\d\d\d$'));
  });
}
