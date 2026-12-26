import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_site.dart';
import 'support/test_app.dart';

void main() {
  final phone = Directory.systemTemp.createTempSync('mp360_quran_test');
  tearDownAll(() => phone.deleteSync(recursive: true));

  /// Runs [body] in the list of reciters.
  void testBrowser(
    String description,
    Future<void> Function(TestApp app) body, {
    Map<String, Object> saved = const {},
  }) {
    testApp(
      description,
      (app) => FakeSite().run(() async {
        await app.tap(find.byTooltip('Browse Quran API'));
        await body(app);
      }),
      saved: saved,
      documents: phone,
    );
  }

  testBrowser('lists the reciters, and searches them', (app) async {
    expect(find.text('Hafs reciter'), findsOneWidget);
    expect(find.text('Warsh reciter'), findsOneWidget);

    await app.tester.enterText(find.byType(TextField), 'warsh');
    await app.settle();
    expect(find.text('Hafs reciter'), findsNothing);
  });

  testBrowser('shows one reading only', (app) async {
    await app.tap(find.byType(DropdownButton<String>));
    await app.tap(find.text(warsh).last);

    expect(find.text('Hafs reciter'), findsNothing);
    expect(find.text('Warsh reciter'), findsOneWidget);
  });

  testBrowser(
    'remembers the favourites, and shows them alone',
    (app) async {
      await app.tap(find.byIcon(Icons.favorite_border).last);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList('favorite_reciters'), ['10', '20']);

      await app.tap(find.byIcon(Icons.favorite).last);
      await app.tap(find.byIcon(Icons.favorite_border).first);
      expect(find.text('Hafs reciter'), findsOneWidget);
      expect(find.text('Warsh reciter'), findsNothing);
    },
    saved: {
      'favorite_reciters': ['10'],
    },
  );

  testBrowser('a surah can be used without downloading it', (app) async {
    await app.tap(find.text('Hafs reciter'));
    expect(find.text('آل عمران'), findsNothing);
    await app.tap(find.text('البقرة'));
    await app.tap(find.text('Use Audio (Stream)'));

    final [entry] = await app.savedLibrary();
    expect(entry['path'], 'https://audio.test/hafs/002.mp3');
    expect(entry['name'], 'Hafs reciter - البقرة');
    expect(entry['sourceReciterName'], 'Hafs reciter');
    expect(entry['sourceSurahName'], 'البقرة');
    expect(entry['sourceSurahId'], '2');
    expect(app.player.log, ['load', 'play']);
  });

  testBrowser(
    'a downloaded surah replaces the online one',
    (app) async {
      // The file is where the app puts the downloads of this reciter.
      final file = File(
        '${phone.path}/audios/Hafs reciter/Hafs reciter - الفاتحة.mp3',
      );
      file.createSync(recursive: true);

      await app.tap(find.text('Hafs reciter'));
      await app.tap(find.text('الفاتحة'));
      await app.tap(find.text('Use Audio (Offline)'));

      final [entry] = await app.savedLibrary();
      expect(entry['path'], isNot(startsWith('http')));
      expect(entry['segments'], hasLength(1));
    },
    saved: {
      'library':
          '[{"path":"https://audio.test/hafs/001.mp3","name":"online",'
          '"segments":[{"id":"1","name":"mine","start":0,"end":1000}],'
          '"sourceReciterName":"Hafs reciter","sourceSurahId":"1"}]',
    },
  );

  testBrowser('a downloaded surah can be heard, and deleted', (app) async {
    final file = File(
      '${phone.path}/audios/Warsh reciter/Warsh reciter - البقرة.mp3',
    );
    file.createSync(recursive: true);

    await app.tap(find.text('Warsh reciter'));
    await app.tap(find.text('البقرة'));
    await app.tap(find.byIcon(Icons.play_arrow).last);
    expect(app.player.log, ['load', 'play']);
    await app.tap(find.byIcon(Icons.pause).last);
    expect(app.player.log.last, 'pause');

    await app.tap(find.byTooltip('Delete'));
    expect(find.text('Deleted Successfully'), findsOneWidget);
    expect(find.text('Use Audio (Stream)'), findsOneWidget);
    expect(file.existsSync(), isFalse);
  });

  testBrowser('downloads one surah', (app) async {
    await app.tap(find.text('Warsh reciter'));
    await app.tap(find.text('الفاتحة'));
    await app.tap(find.byTooltip('Download'));
    expect(find.text('Added to download queue: الفاتحة'), findsOneWidget);

    await app.waitFor(find.text('Use Audio (Offline)'));
    await app.waitForDownloads();
    await app.tap(find.text('VIEW QUEUE'));
    expect(find.text('Warsh reciter - الفاتحة'), findsOneWidget);
  });

  testBrowser('downloads all the surahs of a reciter', (app) async {
    Future<void> downloadAll(String folder) async {
      await app.tap(find.byTooltip('Download All Suwar').first);
      expect(
        find.text(
          'Download all 2 suwar by Hafs reciter into a dedicated folder in '
          'your library.',
        ),
        findsOneWidget,
      );
      expect(find.text('Folder Name / Reciter'), findsOneWidget);
      expect(find.text('Hafs reciter'), findsNWidgets(2));
      await app.enterName(folder, 'DOWNLOAD ALL');
    }

    await downloadAll('');
    expect(find.byType(AlertDialog), findsOneWidget);
    await app.tap(find.text('CANCEL'));

    await downloadAll(' All ');
    await app.waitFor(find.text('Queued 2 suwar into folder "All"'));
    await app.waitForDownloads();
    expect(
      File('${phone.path}/audios/All/001 - الفاتحة.mp3').lengthSync(),
      60000,
    );
    expect((await app.savedGroups()).single['name'], 'All');

    await app.tester.pump(const Duration(seconds: 5));
    await app.settle();
    expect(find.text('VIEW QUEUE'), findsNothing);

    await downloadAll('All');
    await app.waitFor(find.text('2 already downloaded, 0 remaining'));
  });

  testBrowser('downloads the surahs from the page of the reciter', (app) async {
    await app.tap(find.text('Warsh reciter'));
    await app.tap(find.byTooltip('Download Full Folder of Suwar'));
    expect(
      find.text(
        'Download all 2 suwar of reciter "Warsh reciter" as a folder into your '
        'library.',
      ),
      findsOneWidget,
    );
    expect(find.text('Folder Name'), findsOneWidget);
    await app.enterName('Warsh', 'DOWNLOAD ALL');

    await app.waitFor(find.text('Queued 2 suwar in folder "Warsh"'));
    await app.waitForDownloads();
    await app.tap(find.text('VIEW QUEUE'));
    expect(find.text('Download Queue'), findsOneWidget);
  });

  testApp('says when the site does not answer, and tries again', (app) async {
    final site = FakeSite()..isDown = true;
    await site.run(() async {
      await app.tap(find.byTooltip('Browse Quran API'));
      expect(find.textContaining('Could not load'), findsOneWidget);
      site.isDown = false;
      await app.tap(find.text('TRY AGAIN'));
    });

    expect(find.text('Hafs reciter'), findsOneWidget);
  }, documents: phone);

  testApp('listening to a surah leaves the open audio as it was', (app) async {
    await app.import('/mine.mp3');
    await app.playTo(const Duration(seconds: 10));
    await app.tap(find.text('Set End'));
    await app.tap(find.byIcon(Icons.pause));
    await FakeSite().run(() async {
      await app.tap(find.byTooltip('Browse Quran API'));
      await app.tap(find.text('Hafs reciter'));
      await app.tap(find.text('البقرة'));
      await app.tap(find.byIcon(Icons.play_arrow).last);
      expect(app.player.source, 'https://audio.test/hafs/002.mp3');

      // The loop of the open audio ends at 10 seconds. This is not that audio.
      app.player.log.clear();
      await app.playTo(const Duration(seconds: 30));
      expect(app.player.log, isEmpty);

      for (var i = 0; i < 2; i++) {
        app.tester.state<NavigatorState>(find.byType(Navigator).first).pop();
        await app.settle();
      }
    });
    expect(app.player.log, ['pause']);

    await app.tap(find.byIcon(Icons.play_arrow));
    expect(app.player.source, endsWith('/mine.mp3'));
    expect(app.player.log, ['pause', 'load', 'play']);
  }, documents: phone);

  testApp(
    'opens the source of an audio at its surah',
    (app) async {
      await FakeSite().run(() async {
        await app.openLibrary();
        await app.tap(find.byIcon(Icons.more_vert));
        await app.tap(find.text('Open source (Imam/Surah)'));
      });

      expect(find.text('Warsh reciter'), findsOneWidget);
      expect(find.textContaining('Use Audio'), findsOneWidget);
    },
    documents: phone,
    saved: {
      'library':
          '[{"path":"/x.mp3","name":"x","segments":[],"sourceReciterName":'
          '"Warsh reciter","sourceSurahName":"البقرة","sourceSurahId":"2"}]',
    },
  );
}
