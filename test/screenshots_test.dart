// Takes a picture of every screen, to compare the look before and after a
// change. It checks nothing by itself:
//
//   flutter test --no-pub --dart-define=SHOTS=<folder> test/screenshots_test.dart
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mp3/services/download_service.dart';

import 'support/fake_site.dart';
import 'support/test_app.dart';

const folder = String.fromEnvironment('SHOTS');

final phone = Directory.systemTemp.createTempSync('mp360_shots');

Map<String, dynamic> audio(String name, String? group, List<Object> segments) =>
    {
      'path': '/music/$name.mp3',
      'name': name,
      'segments': segments,
      'groupId': group,
      'sourceReciterName': 'Hafs reciter',
    };

Map<String, Object> segment(String name, int start, int end) => {
  'id': name,
  'name': name,
  'start': start * 1000,
  'end': end * 1000,
};

final saved = {
  'library': jsonEncode([
    audio('Alone', null, [segment('First', 5, 12), segment('Second', 12, 30)]),
    audio('In folder', 'g', []),
    audio('Also in folder', 'g', [segment('Only', 0, 9)]),
  ]),
  'audioGroups': jsonEncode([
    {'id': 'g', 'name': 'Folder', 'isExpanded': true},
    {'id': 'h', 'name': 'Closed', 'isExpanded': false},
  ]),
  'favorite_reciters': ['10'],
};

extension on TestApp {
  Future<void> shoot(String name) async {
    await tester.runAsync(() async {
      final view = tester.binding.renderViews.first;
      final layer = view.debugLayer! as OffsetLayer;
      final image = await layer.toImage(view.paintBounds);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$folder/$name.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(Uint8List.sublistView(png!));
    });
  }

  Future<void> back() async {
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await settle();
  }

  Future<void> openPaused(String name) async {
    await openLibrary();
    await tap(find.text(name));
    await tap(find.byIcon(Icons.pause));
    await playTo(const Duration(seconds: 7));
  }
}

void shots(String description, Future<void> Function(TestApp app) body) {
  testApp(
    description,
    (app) async {
      await app.tester.runAsync(() async {
        final icons = File(
          '${Platform.environment['FLUTTER_ROOT']}'
          '/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
        ).readAsBytesSync();
        await (FontLoader(
          'MaterialIcons',
        )..addFont(Future.value(ByteData.sublistView(icons)))).load();
      });
      await app.settle();
      await body(app);
    },
    saved: saved,
    documents: phone,
  );
}

void main() {
  if (folder.isEmpty) return;
  tearDownAll(() => phone.deleteSync(recursive: true));

  shots('main', (app) async {
    await app.shoot('main_empty');
    await app.openPaused('Alone');
    await app.shoot('main_audio');
    await app.tap(find.byIcon(Icons.bookmark_add));
    await app.shoot('dialog_save_segment');
    await app.tap(find.text('CANCEL'));
    await app.tap(find.byIcon(Icons.edit).last);
    await app.shoot('dialog_edit_segment');
    await app.tap(find.text('CANCEL'));
    await app.tap(find.byIcon(Icons.edit).first);
    await app.shoot('dialog_audio_name');
    await app.tap(find.text('CANCEL'));
    await app.tester.enterText(find.byType(TextField), 'zzz');
    await app.settle();
    await app.shoot('main_no_match');
    await app.tester.enterText(find.byType(TextField), '');
    await app.settle();
    await app.tap(find.text('First'));
    await app.tap(find.byIcon(Icons.pause));
    await app.playTo(const Duration(seconds: 8));
    await app.shoot('segment_player');
    await app.tap(find.byTooltip('Edit segment bounds'));
    await app.shoot('segment_bounds');
    await app.back();
    await app.back();
    await app.shoot('main_selected');
  });

  shots('library', (app) async {
    await app.openLibrary();
    await app.shoot('library');
    await app.tap(find.byIcon(Icons.more_vert).first);
    await app.shoot('library_audio_menu');
    await app.tap(find.text('Move to group'));
    await app.shoot('dialog_move');
    await app.tap(find.text('CANCEL'));
    await app.tap(find.byIcon(Icons.more_vert).at(1));
    await app.shoot('library_group_menu');
    await app.tap(find.text('Rename group'));
    await app.shoot('dialog_rename_group');
    await app.tap(find.text('CANCEL'));
    await app.tap(find.byIcon(Icons.add_circle_outline).first);
    await app.shoot('dialog_add_audios');
    await app.tap(find.text('CANCEL'));
    await app.tap(find.byIcon(Icons.add_circle));
    await app.shoot('dialog_create_group');
  });

  shots('quran', (app) async {
    await FakeSite().run(() async {
      await app.tap(find.byTooltip('Browse Quran API'));
      await app.shoot('reciters');
      await app.tap(find.byTooltip('Download All Suwar').first);
      await app.shoot('dialog_download_reciter');
      await app.tap(find.text('CANCEL'));
      await app.tap(find.text('Hafs reciter'));
      await app.tap(find.text('البقرة'));
      await app.shoot('surahs');
      await app.tap(find.byTooltip('Download Full Folder of Suwar'));
      await app.shoot('dialog_download_surahs');
    });
  });

  shots('downloads', (app) async {
    final service = DownloadService.instance;
    await app.tester.runAsync(
      () => FakeSite().run(() async {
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
        await service.stopTask(service.tasks.last.id);
      }),
    );
    await app.tap(find.byTooltip('YouTube Downloader'));
    await app.shoot('downloads');
    await app.back();
    await FakeSite().run(() async {
      await app.tap(find.byTooltip('Browse Quran API'));
      await app.tap(find.text('Hafs reciter'));
      await app.tap(find.byTooltip('View Download Queue'));
    });
    await app.shoot('queue_sheet');
  });

  shots('settings', (app) async {
    await app.openPaused('Alone');
    await app.tap(find.byTooltip('Settings'));
    await app.shoot('settings');
    await app.tap(find.text('العربية'));
    await app.shoot('settings_arabic');
    await app.tap(find.byIcon(Icons.info_outline));
    await app.shoot('about_arabic');
  });
}
