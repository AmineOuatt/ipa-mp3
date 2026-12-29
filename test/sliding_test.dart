import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mp3/features/library/presentation/widgets/library_panel.dart';
import 'package:mp3/features/library/presentation/widgets/library_sheet.dart';
import 'package:mp3/features/player/presentation/widgets/main_app_bar.dart';
import 'package:mp3/features/player/presentation/widgets/segment_filter.dart';
import 'package:mp3/features/player/presentation/widgets/segment_list.dart';
import 'package:mp3/features/player/presentation/widgets/segment_tile.dart';
import 'package:mp3/models/models.dart';
import 'package:mp3/shared/widgets/search_box.dart';
import 'package:mp3/shared/widgets/sheet_handle.dart';

import 'support/samples.dart';
import 'support/split_audio.dart';
import 'support/test_app.dart';

void main() {
  final saved = phone(
    [
      splitAudioEntry('Hizb 57', Reading.hafs, own: [segment('mine', 0, 2)]),
      audio('Two', segments: [segment('a', 1, 5), segment('b', 6, 9)]),
      audio('Kahf', group: '1'),
    ],
    [
      {'id': '1', 'name': 'Sheikh', 'isExpanded': false},
    ],
  );

  final sheet = find.byType(SegmentList);
  final line = find.descendant(of: sheet, matching: find.byType(SheetHandle));
  final searchBox = find.descendant(
    of: sheet,
    matching: find.byType(SearchBox),
  );
  final panel = find.byType(LibraryPanel);

  double top(TestApp app) => app.tester.getTopLeft(sheet).dy;

  Future<void> openAudio(TestApp app, String name) async {
    await app.openLibrary();
    await app.tap(find.text(name).last);
    await app.tap(find.byIcon(Icons.pause));
  }

  Future<void> back(TestApp app) async {
    await app.tester.binding.handlePopRoute();
    await app.settle();
  }

  Future<void> swipe(TestApp app, Offset from, double dx) async {
    await app.tester.dragFrom(from, Offset(dx, 0));
    await app.settle();
  }

  // The segments window

  testApp('the line pulls the segments over the whole screen', saved: saved, (
    app,
  ) async {
    await openAudio(app, 'Two');
    final rest = top(app);
    // It starts exactly under the player.
    expect(
      rest,
      moreOrLessEquals(
        app.tester
            .getBottomLeft(
              find
                  .ancestor(
                    of: find.byType(MainAppBar),
                    matching: find.byType(Column),
                  )
                  .first,
            )
            .dy,
        epsilon: 1,
      ),
    );
    expect(searchBox, findsNothing);

    // It follows the finger, and stays where it is held.
    final finger = await app.tester.startGesture(app.tester.getCenter(line));
    await finger.moveBy(const Offset(0, -30));
    await finger.moveBy(const Offset(0, -100));
    await app.settle();
    expect(top(app), moreOrLessEquals(rest - 100, epsilon: 20));
    // Let go before the middle: it goes back.
    await finger.up();
    await app.settle();
    expect(top(app), rest);

    await app.tester.drag(line, Offset(0, -rest * 0.7));
    await app.settle();
    expect(top(app), 0);
    expect(searchBox, findsOneWidget);
    expect(find.text('a'), findsOneWidget);
    expect(app.player.log.where((entry) => entry.startsWith('seek')), isEmpty);

    // Down again, with a short and quick movement.
    await app.tester.fling(line, const Offset(0, 60), 1500);
    await app.settle();
    expect(top(app), rest);
    await app.tester.fling(line, const Offset(0, -60), 1500);
    await app.settle();
    expect(top(app), 0);
    await back(app);
    expect(top(app), rest);
    await app.tap(line);
    expect(top(app), 0);
    await app.tap(line);
    expect(top(app), rest);
  });

  testApp('search and filter in the segments window', saved: saved, (
    app,
  ) async {
    await openAudio(app, 'Hizb 57');
    final rest = top(app);
    // The search button opens the window, ready to type.
    await app.tap(find.byIcon(Icons.search));
    expect(top(app), 0);
    expect(app.tester.testTextInput.isVisible, isTrue);

    await app.tap(find.byType(SegmentFilterMenu));
    await app.tap(find.text('Page').last);
    await app.tester.enterText(find.byType(TextField), '56');
    await app.settle();
    expect(find.text('8 segments'), findsOneWidget);
    expect(find.text('page 562'), findsOneWidget);
    expect(find.text('page 570'), findsNothing);

    await app.tap(find.byIcon(Icons.close));
    expect(find.text('10 segments'), findsOneWidget);

    // The filter stays on the main page, but the search does not.
    await app.tester.enterText(find.byType(TextField), '571');
    await app.settle();
    expect(find.text('1 segment'), findsOneWidget);
    await back(app);
    expect(top(app), rest);
    expect(app.tester.testTextInput.isVisible, isFalse);
    expect(find.text('10 segments'), findsOneWidget);
    await app.tap(line);
    expect(
      app.tester.widget<TextField>(find.byType(TextField)).controller!.text,
      '',
    );
  });

  testApp('segments are changed and opened in the window', saved: saved, (
    app,
  ) async {
    await openAudio(app, 'Two');
    await app.tap(line);
    await app.tap(find.byIcon(Icons.edit).at(1));
    await app.enterName('new name', 'SAVE');
    expect(find.text('new name'), findsOneWidget);
    await app.tap(find.byIcon(Icons.delete_outline).first);
    if (find.byType(AlertDialog).evaluate().isNotEmpty) {
      await app.tap(find.text('DELETE'));
    }
    expect(find.byType(SegmentTile), findsOneWidget);

    // The window is still there after a segment was played.
    await app.tap(find.byType(SegmentTile));
    expect(sheet, findsNothing);
    await app.tap(find.byIcon(Icons.keyboard_arrow_down));
    expect(top(app), 0);
  });

  testApp('the window without segments and without an audio', saved: saved, (
    app,
  ) async {
    await app.tap(line);
    expect(top(app), 0);
    expect(find.text('No segments saved yet.'), findsOneWidget);
    expect(searchBox, findsNothing);
    await back(app);
    expect(top(app), greaterThan(300));
  });

  // The library from the side

  testApp('a swipe from left to right brings the library in', saved: saved, (
    app,
  ) async {
    await openAudio(app, 'Two');
    expect(panel, findsNothing);
    final middle = app.tester.getCenter(find.text('Saved Segments'));

    // It follows the finger.
    final finger = await app.tester.startGesture(middle);
    await finger.moveBy(const Offset(30, 0));
    await finger.moveBy(const Offset(100, 0));
    await app.settle();
    final width = app.tester.getSize(panel).width;
    expect(
      app.tester.getTopRight(panel).dx,
      moreOrLessEquals(100, epsilon: 20),
    );
    await finger.up();
    await app.settle();
    expect(panel, findsNothing);

    // The other direction does nothing.
    await swipe(app, middle, -200);
    expect(panel, findsNothing);

    await swipe(app, middle, 250);
    expect(app.tester.getTopLeft(panel).dx, 0);
    expect(width, lessThan(app.tester.getSize(find.byType(MaterialApp)).width));
    expect(find.byType(LibrarySheet), findsNothing);

    // Back with a swipe, with a tap beside it, and with the back button.
    await swipe(app, app.tester.getCenter(panel), -250);
    expect(panel, findsNothing);
    await swipe(app, middle, 250);
    await app.tester.tapAt(
      app.tester.getTopRight(panel) + const Offset(20, 400),
    );
    await app.settle();
    expect(panel, findsNothing);
    await swipe(app, middle, 250);
    await back(app);
    expect(panel, findsNothing);
  });

  testApp('the library from the side does what the other one does', (
    app,
  ) async {
    await openAudio(app, 'Two');
    final middle = app.tester.getCenter(find.text('Saved Segments'));
    await swipe(app, middle, 250);

    await app.tap(find.text('Sheikh'));
    expect(find.text('Kahf'), findsOneWidget);
    // Renamed, and shown at once.
    await app.tap(find.byIcon(Icons.more_vert).last);
    await app.tap(find.text('Rename'));
    await app.enterName('Al-Kahf', 'SAVE');
    expect(find.text('Al-Kahf'), findsOneWidget);

    await app.tester.enterText(find.byType(TextField), 'hizb');
    await app.settle();
    expect(find.text('Al-Kahf'), findsNothing);
    await app.tap(find.byIcon(Icons.close));
    expect(find.text('Al-Kahf'), findsOneWidget);

    await app.tap(find.text('Al-Kahf'));
    expect(panel, findsNothing);
    expect(title('Al-Kahf'), findsOneWidget);
  }, saved: saved);

  testApp('back closes first what was opened last', saved: saved, (app) async {
    await openAudio(app, 'Two');
    final rest = top(app);
    await app.tap(line);
    await swipe(app, app.tester.getCenter(find.text('a')), 250);
    expect(panel, findsOneWidget);
    await back(app);
    expect(panel, findsNothing);
    expect(top(app), 0);
    await back(app);
    expect(top(app), rest);
  });

  testApp('Android knows when the back button is used', saved: saved, (
    app,
  ) async {
    // It asks before the button is pressed. Without an answer, it leaves the
    // app.
    bool? isUsed;
    final messenger = app.tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemNavigator.setFrameworkHandlesBack') {
        isUsed = call.arguments as bool;
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    app.tester.binding.handleAppLifecycleStateChanged(
      AppLifecycleState.resumed,
    );
    await openAudio(app, 'Two');
    expect(isUsed, isFalse);

    await app.tap(line);
    expect(isUsed, isTrue);
    await swipe(app, app.tester.getCenter(find.text('a')), 250);
    await back(app);
    expect(isUsed, isTrue);
    await back(app);
    expect(isUsed, isFalse);

    await swipe(app, app.tester.getCenter(line), 250);
    expect(isUsed, isTrue);
    await back(app);
    expect(isUsed, isFalse);
  });

  testApp('the sliders keep their own swipes', saved: saved, (app) async {
    await openAudio(app, 'Two');
    app.player.log.clear();
    final loop = app.tester.getRect(find.byType(RangeSlider));
    await swipe(app, loop.centerLeft + const Offset(24, 0), 150);
    expect(panel, findsNothing);
    expect(
      app.tester.widget<RangeSlider>(find.byType(RangeSlider)).values.start,
      greaterThan(0.2),
    );
    app.player.log.clear();
    final progress = app.tester.getRect(find.byType(Slider));
    await swipe(app, progress.center, 100);
    expect(panel, findsNothing);
    expect(app.player.log.last, startsWith('seek'));

    // A swipe that starts on the waveform opens the library, and the audio
    // stays where it is. A tap still moves it.
    app.player.log.clear();
    final waveform = app.tester.getCenter(find.byType(CustomPaint).first);
    final wave = Offset(waveform.dx, loop.top - 50);
    final finger = await app.tester.startGesture(wave);
    await app.tester.pump(const Duration(milliseconds: 300));
    for (var i = 0; i < 10; i++) {
      await finger.moveBy(const Offset(25, 0));
    }
    await finger.up();
    await app.settle();
    expect(panel, findsOneWidget);
    expect(app.player.log, isEmpty);
    await back(app);
    await app.tester.tapAt(wave);
    await app.settle();
    expect(app.player.log.single, startsWith('seek'));
  });

  testApp(
    'in Arabic the library comes from the right',
    saved: {...saved, 'app_language_code': 'ar'},
    (app) async {
      final screen = app.tester.getSize(find.byType(MaterialApp)).width;
      final middle = app.tester.getCenter(line);
      await swipe(app, middle, 250);
      expect(panel, findsNothing);
      await swipe(app, middle, -250);
      expect(app.tester.getTopRight(panel).dx, moreOrLessEquals(screen));
      await swipe(app, app.tester.getCenter(panel), 250);
      expect(panel, findsNothing);
    },
  );

  // Every overflow makes these tests fail.
  for (final (size, scale, language) in [
    (const Size(360, 640), 1.0, 'en'),
    (const Size(360, 640), 1.6, 'en'),
    (const Size(360, 640), 1.6, 'ar'),
    (const Size(411, 500), 1.0, 'en'),
  ]) {
    testApp(
      'a phone of ${size.width} x ${size.height}, text $scale, $language',
      saved: {...saved, 'app_language_code': language},
      (app) async {
        await openAudio(app, 'Hizb 57');
        app.tester.view.devicePixelRatio = 2;
        app.tester.view.physicalSize = size * 2;
        app.tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(app.tester.platformDispatcher.clearAllTestValues);
        await app.settle();
        // The line can always be reached.
        expect(app.tester.getCenter(line).dy, lessThan(size.height - 100));
        await app.tester.fling(line, const Offset(0, -60), 1500);
        await app.settle();
        expect(top(app), 0);
        expect(find.byType(SegmentTile), findsWidgets);
        await back(app);
        await swipe(
          app,
          app.tester.getCenter(line),
          language == 'ar' ? -250 : 250,
        );
        expect(panel, findsOneWidget);
      },
    );
  }
}
