import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mp3/features/auto_split/presentation/widgets/split_button.dart';
import 'package:mp3/features/library/presentation/widgets/download_button.dart';
import 'package:mp3/services/download_service.dart';

import 'support/audio_site.dart';
import 'support/samples.dart';
import 'support/test_app.dart';

/// "Download now", in the message of Split and in the library.
Future<void> main() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  final folders = <Directory>[];
  final site = await AudioSite.open();
  final service = DownloadService.instance;

  setUp(() {
    HttpOverrides.global = null;
    site
      ..stuck.clear()
      ..isBroken = false;
  });
  tearDownAll(() async {
    await site.close();
    for (final folder in folders) {
      folder.deleteSync(recursive: true);
    }
  });

  Map<String, dynamic> online(int surah, {String? group}) =>
      audio(
          'Sheikh - Surah $surah',
          group: group,
          segments: [segment('part $surah', 2, 5)],
        )
        ..['path'] = '${site.url}00$surah.mp3'
        ..['sourceReciterName'] = 'Sheikh'
        ..['sourceSurahName'] = 'Surah $surah'
        ..['sourceSurahId'] = '$surah';

  /// The button of the audio called [name], in the library.
  Finder buttonOf(String name) => find.descendant(
    of: find
        .ancestor(of: find.text(name), matching: find.byType(ListTile))
        .last,
    matching: find.byType(DownloadButton),
  );
  final circle = find.descendant(
    of: find.byType(DownloadButton),
    matching: find.byType(CircularProgressIndicator),
  );

  /// Runs [body] on a phone of its own, and then stops the downloads that are
  /// left.
  void downloadTest(
    String description,
    Map<String, Object> saved,
    Future<void> Function(TestApp app) body,
  ) {
    final folder = Directory.systemTemp.createTempSync('mp360_test');
    folders.add(folder);
    testApp(description, documents: folder, saved: saved, (app) async {
      await body(app);
      for (final task in service.tasks) {
        unawaited(service.removeTask(task.id));
        await app.settle();
      }
      await app.waitForDownloads();
      expect(service.tasks, isEmpty);
      await app.tester.pump(const Duration(seconds: 3));
    });
  }

  Future<void> open(TestApp app, String name) async {
    await app.openLibrary();
    await app.tap(find.text(name).last);
  }

  downloadTest(
    'from the message of Split, and the audio goes on from its file',
    phone([online(1), audio('Another')]),
    (app) async {
      await open(app, 'Sheikh - Surah 1');
      expect(app.player.source, '${site.url}001.mp3');
      await app.tap(find.text('part 1'));
      await app.tap(find.byIcon(Icons.keyboard_arrow_down));
      await app.tap(find.byIcon(Icons.pause));
      await app.playTo(const Duration(seconds: 3));

      // Cancel does nothing.
      await app.tap(find.byType(SplitButton));
      expect(find.textContaining('Download it first'), findsOneWidget);
      await app.tap(find.text('Cancel'));
      expect(service.tasks, isEmpty);

      await app.tap(find.byType(SplitButton));
      await app.tap(find.text('Download now'));
      await app.waitFor(find.text('Downloaded. You can split it now.'));

      final saved = await app.savedLibrary();
      expect(saved, hasLength(2));
      final entry = saved.firstWhere((a) => a['name'] == 'Sheikh - Surah 1');
      expect(File(entry['path']).lengthSync(), AudioSite.fileSize);
      expect(entry['segments'].single['name'], 'part 1');

      // At the same second, and the part that is repeated is still chosen.
      expect(app.player.source, startsWith('file:'));
      expect(find.text('00:03.0'), findsOneWidget);
      app.player.log.clear();
      await app.playTo(const Duration(seconds: 5));
      expect(app.player.log, ['seek 2000']);

      // Now it can be split.
      await app.tester.pump(const Duration(seconds: 3));
      await app.settle();
      await app.tap(find.byType(SplitButton));
      expect(find.text('Split this audio by'), findsOneWidget);
    },
  );

  downloadTest(
    'from the library, which changes while it is open',
    phone(
      [online(2, group: 'g'), online(3), audio('On the phone')],
      [
        {'id': 'g', 'name': 'My group', 'isExpanded': true},
      ],
    ),
    (app) async {
      site.stuck.add(3);
      await app.openLibrary();
      expect(find.byType(DownloadButton), findsNWidgets(2));
      expect(buttonOf('On the phone'), findsNothing);

      await app.tap(buttonOf('Sheikh - Surah 3'));
      await app.waitFor(circle);
      await app.tap(buttonOf('Sheikh - Surah 2'));
      for (
        var i = 0;
        i < 50 && buttonOf('Sheikh - Surah 2').evaluate().isNotEmpty;
        i++
      ) {
        await app.settle();
      }
      expect(buttonOf('Sheikh - Surah 2'), findsNothing);
      expect(find.text('Sheikh - Surah 2'), findsOneWidget);
      expect(find.text('1 items'), findsOneWidget);

      // The other one is at one third, and a tap shows the queue.
      expect(
        app.tester.widget<CircularProgressIndicator>(circle).value,
        closeTo(1 / 3, 0.01),
      );
      await app.tester.tap(circle);
      await app.settle();
      expect(find.textContaining('Folder: Sheikh'), findsWidgets);
      await app.tester.tapAt(const Offset(10, 10));
      await app.settle();

      // Deleting the audio stops its download.
      await app.tap(menuOf('Sheikh - Surah 3'));
      await app.tap(find.text('Delete').last);
      expect(service.tasks.any((task) => task.isActive), isFalse);
      final saved = await app.savedLibrary();
      expect(saved.map((a) => a['name']), isNot(contains('Sheikh - Surah 3')));
      expect(saved, hasLength(2));
    },
  );

  downloadTest(
    'without internet it says so, and can be tried again',
    phone([online(4)]),
    (app) async {
      site.isBroken = true;
      await open(app, 'Sheikh - Surah 4');
      await app.tap(find.byType(SplitButton));
      await app.tap(find.text('Download now'));
      await app.waitFor(find.textContaining('Could not download'));
      expect((await app.savedLibrary()).single['path'], startsWith('http'));

      site
        ..isBroken = false
        ..stuck.add(4);
      await app.openLibrary();
      await app.tap(find.byIcon(Icons.refresh));
      await app.waitFor(circle);
      await app.tap(find.text('Sheikh - Surah 4').last);
      await app.tester.pump(const Duration(seconds: 3));
      await app.settle();

      // While it is being downloaded, Split says so.
      await app.tap(find.byType(SplitButton));
      expect(find.text('This audio is still downloading'), findsOneWidget);
      expect(find.text('Download now'), findsNothing);
    },
  );

  for (final language in ['en', 'ar']) {
    downloadTest(
      'a small phone, $language',
      {
        ...phone([
          online(5)..['name'] = 'A very long name of a reciter - and a surah',
        ]),
        'app_language_code': language,
      },
      (app) async {
        app.tester.view.physicalSize = const Size(720, 1280);
        app.tester.view.devicePixelRatio = 2;
        await app.settle();
        await app.openLibrary();
        expect(find.byType(DownloadButton), findsOneWidget);
        await app.tap(find.textContaining('A very long name').last);
        await app.tap(find.byType(SplitButton));
        expect(
          find.text(language == 'en' ? 'Download now' : 'تنزيل الآن'),
          findsOneWidget,
        );
      },
    );
  }
}
