import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mp3/features/auto_split/presentation/widgets/split_button.dart';
import 'package:mp3/features/player/presentation/widgets/segment_filter.dart';
import 'package:mp3/features/player/presentation/widgets/segment_tile.dart';
import 'package:mp3/models/models.dart';
import 'package:mp3/services/recitation_analyser.dart';

import 'support/fake_analysis.dart';
import 'support/recitation.dart';
import 'support/samples.dart';
import 'support/test_app.dart';

/// Hizb 57 in less than a minute: 25 words per second.
List<HeardWord> hizb57(Reading reading) {
  final recitation = Recitation(reading);
  for (var surah = 67; surah <= 71; surah++) {
    recitation.recite(surah);
  }
  return [
    for (final word in recitation.heard)
      HeardWord(word.text, word.start * 0.04, word.end * 0.04),
  ];
}

final mine = [segment('My first', 1, 5), segment('My second', 6, 9)];

final library = phone([audio('Hizb 57', segments: mine), audio('Another')]);

void main() {
  late Directory folder;
  late FakeModel model;

  setUp(() {
    folder = Directory.systemTemp.createTempSync('split');
    model = FakeModel(hizb57(Reading.hafs));
    final sound = soundWith(length: const Duration(seconds: 60));
    appAnalyser = fakeAnalyser(FakeConverter(sound), model, folder);
  });
  tearDown(() => folder.deleteSync(recursive: true));

  final filterButton = find.byType(SegmentFilterMenu);

  /// What the filter button says.
  Finder shows(String filter) =>
      find.descendant(of: filterButton, matching: find.text(filter));

  /// The segments that are on the screen.
  List<String> names(WidgetTester tester) => [
    for (final tile in tester.widgetList<SegmentTile>(find.byType(SegmentTile)))
      tile.segment.name,
  ];

  Future<dynamic> savedAudio(TestApp app, [String name = 'Hizb 57']) async =>
      (await app.savedLibrary()).firstWhere((audio) => audio['name'] == name);

  Future<void> open(TestApp app, [String name = 'Hizb 57']) async {
    await app.openLibrary();
    await app.tap(find.text(name).last);
  }

  Future<void> choose(
    TestApp app,
    List<String> kinds, {
    String? reading,
  }) async {
    await app.tap(find.byType(SplitButton));
    if (reading != null) await app.tap(find.text(reading));
    for (final kind in kinds) {
      await app.tap(find.text(kind));
    }
    await app.tap(find.text('Start'));
  }

  Future<void> save(TestApp app, int count) async {
    await app.waitFor(find.text('Save $count segments'));
    await app.tap(find.text('Save $count segments'));
  }

  Future<void> showOnly(TestApp app, String filter) async {
    await app.tap(filterButton);
    await app.tap(find.text(filter).last);
  }

  testApp('page and rub\' are found, checked and saved', saved: library, (
    app,
  ) async {
    expect(find.byType(SplitButton), findsNothing);
    await open(app);
    expect(filterButton, findsNothing);

    await app.tap(find.byType(SplitButton));
    expect(find.text('Split this audio by'), findsOneWidget);
    // Nothing is chosen the first time, so Start does nothing.
    await app.tap(find.text('Start'));
    expect(find.text('Split this audio by'), findsOneWidget);
    await app.tap(find.text('Page'));
    await app.tap(find.text('Rub\''));
    await app.tap(find.text('Start'));

    await app.waitFor(find.text('Hizb 57 found'));
    expect(find.text('Al-Mulk to Nuh, 5 surahs, in Hafs.'), findsOneWidget);
    expect(find.text('10 segments'), findsOneWidget);
    expect(find.text('4 segments'), findsOneWidget);
    expect(find.text('2 segments'), findsOneWidget);
    expect(find.text('1 segment'), findsNWidgets(2));
    await save(app, 14);

    // The first new kind is shown.
    expect(shows('Page'), findsOneWidget);
    expect(find.text('10 segments'), findsOneWidget);
    expect(names(app.tester).first, 'Page 562');
    expect(find.textContaining('67:1 to 67:12, 00:00 - '), findsOneWidget);

    final saved = await savedAudio(app);
    final segments = saved['segments'] as List;
    expect(segments.length, 2 + 4 + 10);
    expect(segments.take(2), mine);
    expect(segments[2]['name'], 'Hizb 57, rub\' 1');
    expect(segments[2]['reading'], 'hafs');
    expect((saved['ayahs']['hafs'] as List).length, 206);
    expect(folder.listSync(), isEmpty);
  });

  testApp('the filter menu', saved: library, (app) async {
    await open(app);
    await choose(app, ['Page', 'Rub\'', 'Nisf', 'Hizb', 'Juz']);
    await save(app, 18);

    // It opens, and closes with a tap outside and with the back button.
    final menu = find.byType(PopupMenuItem<SegmentFilter>);
    await app.tap(filterButton);
    expect(menu, findsNWidgets(7));
    for (final count in ['20', '10', '4']) {
      expect(find.descendant(of: menu, matching: find.text(count)), findsOne);
    }
    await app.tester.tapAt(const Offset(400, 20));
    await app.settle();
    expect(menu, findsNothing);
    await app.tap(filterButton);
    await app.tester.binding.handlePopRoute();
    await app.settle();
    expect(menu, findsNothing);
    expect(shows('Page'), findsOneWidget);

    await showOnly(app, 'Rub\'');
    expect(menu, findsNothing);
    expect(shows('Rub\''), findsOneWidget);
    expect(find.text('4 segments'), findsOneWidget);
    expect(names(app.tester), [
      for (var part = 1; part <= 4; part++) 'Hizb 57, rub\' $part',
    ]);

    await showOnly(app, 'Nisf');
    expect(names(app.tester), ['Hizb 57, nisf 1', 'Hizb 57, nisf 2']);
    await showOnly(app, 'Hizb');
    expect(names(app.tester), ['Hizb 57']);
    await showOnly(app, 'Juz');
    expect(names(app.tester), ['Juz 29']);
    await showOnly(app, 'Mine');
    expect(names(app.tester), ['My first', 'My second']);
    await showOnly(app, 'All');
    expect(find.text('20 segments'), findsOneWidget);
    expect(names(app.tester).take(4), [
      'My first',
      'My second',
      'Juz 29',
      'Hizb 57',
    ]);
  });

  testApp(
    'the filter and the search work together, and segments move only in '
    'the whole list',
    saved: library,
    (app) async {
      await open(app);
      await choose(app, ['Page', 'Rub\'']);
      await save(app, 14);
      final handles = find.byIcon(Icons.drag_indicator);
      expect(handles, findsNothing);

      await app.tap(find.byIcon(Icons.search));
      await app.tester.enterText(find.byType(TextField), '57');
      await app.settle();
      expect(names(app.tester), ['Page 570', 'Page 571']);
      await app.tap(find.byIcon(Icons.close));
      expect(find.text('10 segments'), findsOneWidget);

      await showOnly(app, 'All');
      expect(handles, findsWidgets);
      await app.tester.drag(handles.first, const Offset(0, 70));
      await app.settle();
      expect(names(app.tester).take(2), ['My second', 'My first']);
    },
  );

  testApp('next and previous stay inside the filter', saved: library, (
    app,
  ) async {
    await open(app);
    await choose(app, ['Page', 'Rub\'']);
    await save(app, 14);
    await showOnly(app, 'Rub\'');
    await app.tap(find.text('Hizb 57, rub\' 1'));
    expect(find.text('PLAYING SEGMENT'), findsOneWidget);
    for (var part = 2; part <= 4; part++) {
      await app.tap(find.byIcon(Icons.skip_next));
      expect(find.text('Hizb 57, rub\' $part'), findsOneWidget);
    }
    await app.tap(find.byIcon(Icons.skip_next));
    expect(find.text('Hizb 57, rub\' 4'), findsOneWidget);
    await app.tap(find.byIcon(Icons.skip_previous));
    expect(find.text('Hizb 57, rub\' 3'), findsOneWidget);
    await app.tap(find.byIcon(Icons.keyboard_arrow_down));
    // The segment that is repeated is green in the filter.
    final selected = app.tester
        .widgetList<SegmentTile>(find.byType(SegmentTile))
        .where((tile) => tile.isSelected);
    expect(selected.map((tile) => tile.segment.name), ['Hizb 57, rub\' 3']);
  });

  testApp(
    'the other reading needs no second listening, and the last choice is '
    'remembered',
    saved: library,
    (app) async {
      await open(app);
      await choose(app, ['Rub\'']);
      await save(app, 4);
      final asked = model.asked.length;
      expect(find.textContaining('68:1 to 68:52'), findsOneWidget);

      // Rub' is still chosen, and says that it is already saved.
      await app.tap(find.byType(SplitButton));
      expect(find.text('Already saved, 4 segments'), findsOneWidget);
      await app.tap(find.text('Warsh'));
      await app.tap(find.text('Start'));
      await app.waitFor(find.text('Al-Mulk to Nuh, 5 surahs, in Warsh.'));
      await app.tap(find.text('Save 4 segments'));
      expect(find.text('Replace the saved segments?'), findsOneWidget);
      await app.tap(find.text('Replace'));
      expect(model.asked.length, asked);
      expect(find.textContaining('68:19 to 69:17'), findsOneWidget);

      final saved = await savedAudio(app);
      expect((saved['segments'] as List).length, 2 + 4);
      expect(saved['segments'].last['reading'], 'warsh');
      expect(saved['ayahs']['reading'], 'warsh');
      expect(saved['ayahs'].keys, containsAll(['hafs', 'warsh']));

      // Warsh is selected the next time, also for another audio.
      await open(app, 'Another');
      await app.tap(find.byType(SplitButton));
      await app.tap(find.text('Start'));
      await app.waitFor(find.textContaining('in Warsh.'));
    },
  );

  testApp(
    'a Warsh reciter of the Quran browser selects Warsh',
    saved: phone([audio('Hizb 57')..['sourceReading'] = 'warsh']),
    (app) async {
      await open(app);
      await choose(app, ['Hizb']);
      await app.waitFor(find.textContaining('in Warsh.'));
    },
  );

  test('the reading is found in the name that mp3quran.net gives', () {
    expect(Reading.fromRiwaya('ورش عن نافع من طريق الأزرق'), Reading.warsh);
    expect(Reading.fromRiwaya('حفص عن عاصم - مرتل'), Reading.hafs);
    expect(Reading.fromRiwaya('قالون عن نافع - مرتل'), isNull);
    expect(Reading.fromRiwaya('null'), isNull);
  });

  testApp(
    'the list goes back to All when the last segment of a kind is '
    'deleted',
    saved: library,
    (app) async {
      await open(app);
      await choose(app, ['Hizb', 'Juz']);
      await save(app, 2);
      expect(names(app.tester), ['Hizb 57']);
      await app.tap(find.byIcon(Icons.delete_outline));
      expect(shows('All'), findsOneWidget);
      expect(names(app.tester), ['My first', 'My second', 'Juz 29']);
      // Hizb is not in the menu any more.
      await app.tap(filterButton);
      expect(find.text('Hizb'), findsNothing);
      expect(find.text('Juz'), findsOneWidget);
    },
  );

  testApp('cancel during the analysis, and discard at the end, save nothing', (
    app,
  ) async {
    final gate = Completer<void>();
    model.onListen = (part) => part == 1 ? gate.future : null;
    await open(app);
    await choose(app, ['Page']);
    await app.waitFor(find.text('Finding the ayahs, 0%'));
    expect(find.text('You can keep listening'), findsOneWidget);
    // Only one analysis at a time.
    final button = app.tester.widget<SplitButton>(find.byType(SplitButton));
    expect(button.onPressed, isNull);

    await app.tap(find.text('Cancel'));
    gate.complete();
    await app.waitFor(find.byType(SplitButton));
    await app.settle();
    expect(find.textContaining('Finding the ayahs'), findsNothing);
    expect(find.text('Discard'), findsNothing);

    model.onListen = null;
    await app.tap(find.byType(SplitButton));
    await app.tap(find.text('Start'));
    await app.waitFor(find.text('Discard'));
    await app.tap(find.text('Discard'));
    expect(filterButton, findsNothing);
    final saved = await savedAudio(app);
    expect(saved['segments'], mine);
    expect(saved.containsKey('ayahs'), isFalse);
  }, saved: library);

  testApp(
    'clear messages when it cannot work',
    saved: phone([
      audio('Hizb 57'),
      audio('Online')..['path'] = 'https://example.com/1.mp3',
    ]),
    (app) async {
      await open(app, 'Online');
      await app.tap(find.byType(SplitButton));
      expect(find.textContaining('Download it first'), findsOneWidget);
      await app.tap(find.text('Cancel'));
      await app.tester.pump(const Duration(seconds: 5));
      await app.settle();

      model.words = [];
      await open(app);
      await choose(app, ['Page']);
      await app.waitFor(find.textContaining('No ayahs were recognised'));
      await app.tester.pump(const Duration(seconds: 5));
      await app.settle();
      expect(
        app.tester.widget<SplitButton>(find.byType(SplitButton)).onPressed,
        isNotNull,
      );
    },
  );

  testApp('an error of the engine shows a message', saved: library, (
    app,
  ) async {
    model.onListen = (_) => throw StateError('broken');
    await open(app);
    await choose(app, ['Page']);
    await app.waitFor(find.textContaining('could not be split'));
  });

  testApp('the segments go to the audio that was analysed', saved: library, (
    app,
  ) async {
    final gate = Completer<void>();
    model.onListen = (part) => part == 1 ? gate.future : null;
    await open(app);
    await choose(app, ['Page']);
    await app.waitFor(find.text('Finding the ayahs, 0%'));

    await open(app, 'Another');
    // The card says which audio it is about.
    expect(find.text('Hizb 57'), findsOneWidget);
    gate.complete();
    await app.waitFor(find.text('Hizb 57 found'));
    expect(find.textContaining('Hizb 57\nAl-Mulk to Nuh'), findsOneWidget);
    await save(app, 10);
    expect(names(app.tester), isEmpty);

    expect((await savedAudio(app))['segments'].length, 12);
    expect((await savedAudio(app, 'Another'))['segments'], isEmpty);
  });

  testApp('ayahs that were hard to hear give a warning', saved: library, (
    app,
  ) async {
    // Nothing is understood of 70:40.
    final truth = Recitation(Reading.hafs);
    for (var surah = 67; surah <= 71; surah++) {
      truth.recite(surah);
    }
    final lost = truth.truth.firstWhere((ayah) => ayah.reference == '70:40');
    model.words = [
      for (final word in model.words)
        if (word.start >= lost.start * 0.04 && word.start < lost.end * 0.04)
          HeardWord('ضضض', word.start, word.end)
        else
          word,
    ];
    await open(app);
    await choose(app, ['Page']);
    await app.waitFor(find.text('One ayah on page 570 was hard to hear.'));
  });

  for (final language in ['en', 'ar']) {
    testApp(
      'everything fits on a small phone, $language',
      saved: {...library, 'app_language_code': language},
      (app) async {
        app.tester.view.physicalSize = const Size(720, 1280);
        app.tester.view.devicePixelRatio = 2;
        await app.settle();
        await open(app);
        await app.tap(find.byType(SplitButton));
        final isArabic = language == 'ar';
        await app.tap(find.text(isArabic ? 'الربع' : 'Rub\''));
        final start = find.text(isArabic ? 'ابدأ' : 'Start');
        await app.tester.ensureVisible(start);
        await app.tap(start);
        final save = find.text(isArabic ? 'حفظ 4 مقاطع' : 'Save 4 segments');
        await app.waitFor(save);
        expect(
          find.text(isArabic ? 'تم العثور على الحزب 57' : 'Hizb 57 found'),
          findsOneWidget,
        );
        await app.tester.ensureVisible(save);
        await app.tap(save);
        expect(filterButton, findsOneWidget);
        await app.tap(filterButton);
        await app.settle();
      },
    );
  }
}
