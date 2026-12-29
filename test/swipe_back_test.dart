import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mp3/features/library/presentation/widgets/library_sheet.dart';
import 'package:mp3/features/player/presentation/screens/audio_mushaf_screen.dart';
import 'package:mp3/features/player/presentation/screens/segment_player_screen.dart';
import 'package:mp3/features/player/presentation/widgets/mushaf_button.dart';
import 'package:mp3/features/player/presentation/widgets/mushaf_view.dart';
import 'package:mp3/features/player/presentation/widgets/segment_list.dart';
import 'package:mp3/features/player/presentation/widgets/segment_tile.dart';
import 'package:mp3/features/settings/presentation/screens/settings_screen.dart';
import 'package:mp3/models/models.dart';
import 'package:mp3/shared/widgets/sheet_handle.dart';

import 'support/samples.dart';
import 'support/split_audio.dart';
import 'support/test_app.dart';

void main() {
  final saved = phone([
    splitAudioEntry('Hizb 57', Reading.hafs, own: [segment('mine', 0, 2)]),
    audio('Two', segments: [segment('a', 1, 5), segment('b', 6, 9)]),
    audio(
      'Many',
      segments: [for (var i = 0; i < 40; i++) segment('part $i', i, i + 1)],
    ),
  ]);

  final segmentPage = find.byType(SegmentPlayerScreen);
  final list = find.byType(SegmentList);

  Future<void> openAudio(TestApp app, String name) async {
    await app.openLibrary();
    await app.tap(find.text(name).last);
    await app.tap(find.byIcon(Icons.pause));
  }

  Future<void> swipe(TestApp app, Finder from, Offset way) async {
    await app.tester.dragFrom(app.tester.getCenter(from), way);
    await app.settle();
  }

  testApp('a segment is left with a swipe down', saved: saved, (app) async {
    await openAudio(app, 'Two');
    await app.tap(find.text('a'));
    // Paused, or the segment can come to its end and be repeated meanwhile.
    await app.tap(find.byIcon(Icons.pause));
    final cover = find.byIcon(Icons.music_note).first;

    // The page follows the finger, and the main page is seen behind it.
    final finger = await app.tester.startGesture(app.tester.getCenter(cover));
    await finger.moveBy(const Offset(0, 30));
    await finger.moveBy(const Offset(0, 100));
    await app.settle();
    expect(
      app.tester.getTopLeft(segmentPage).dy,
      moreOrLessEquals(130, epsilon: 1),
    );
    expect(list, findsOneWidget);
    // Let go too early: it comes back.
    await finger.up();
    await app.settle();
    expect(app.tester.getTopLeft(segmentPage).dy, 0);
    expect(list, findsNothing);

    // Up and to the side do nothing.
    await swipe(app, cover, const Offset(0, -300));
    await swipe(app, cover, const Offset(300, 0));
    expect(app.tester.getTopLeft(segmentPage), Offset.zero);

    app.player.log.clear();
    await swipe(app, cover, const Offset(0, 400));
    expect(segmentPage, findsNothing);
    expect(list, findsOneWidget);
    expect(title('Two'), findsOneWidget);
    expect(app.player.log, isEmpty);

    // A short and quick one is enough. The app still answers after it.
    await app.tap(find.text('b'));
    await app.tester.fling(
      find.text('PLAYING SEGMENT'),
      const Offset(0, 80),
      1800,
    );
    await app.settle();
    expect(segmentPage, findsNothing);
    await app.tap(find.text('a'));
    expect(segmentPage, findsOneWidget);
  });

  testApp('a page that goes away during the swipe', saved: saved, (app) async {
    await openAudio(app, 'Two');
    await app.tap(find.text('a'));
    final finger = await app.tester.startGesture(const Offset(180, 200));
    await finger.moveBy(const Offset(0, 30));
    await finger.moveBy(const Offset(0, 100));
    final navigator = app.tester.state<NavigatorState>(find.byType(Navigator));
    navigator.popUntil((route) => route.isFirst);
    await app.settle();
    await finger.up();
    await app.settle();
    expect(segmentPage, findsNothing);
    expect(navigator.userGestureInProgress, isFalse);
    await app.tap(find.text('b'));
    expect(segmentPage, findsOneWidget);
  });

  testApp('the slider of a segment keeps its own swipe', saved: saved, (
    app,
  ) async {
    await openAudio(app, 'Two');
    await app.tap(find.text('a'));
    app.player.log.clear();
    await swipe(app, find.byType(Slider), const Offset(80, 0));
    expect(app.player.log.last, startsWith('seek'));
    expect(segmentPage, findsOneWidget);
    await swipe(app, find.byType(Slider), const Offset(0, 200));
    expect(segmentPage, findsOneWidget);
    await swipe(app, find.text('Two'), const Offset(0, 350));
    expect(segmentPage, findsNothing);
  });

  testApp('the mushaf scrolls, and the rest of the page leaves', saved: saved, (
    app,
  ) async {
    final view = find.byType(MushafView);
    final page = find.byType(AudioMushafScreen);
    await openAudio(app, 'Hizb 57');
    await app.tap(find.byType(MushafButton));
    await app.waitFor(view);
    await swipe(app, view, const Offset(0, 350));
    await swipe(app, view, const Offset(0, -350));
    expect(app.tester.getTopLeft(page), Offset.zero);

    await app.tester.fling(
      find.descendant(of: page, matching: find.text('Hizb 57')),
      const Offset(0, 80),
      1800,
    );
    await app.settle();
    expect(page, findsNothing);
  });

  testApp('the other pages are left with a swipe to the right', saved: saved, (
    app,
  ) async {
    final settings = find.byType(SettingsScreen);
    await openAudio(app, 'Two');
    await app.tap(find.byIcon(Icons.settings_outlined));
    expect(app.tester.getTopLeft(settings), Offset.zero);

    final middle = find.byType(Scaffold).last;
    final finger = await app.tester.startGesture(app.tester.getCenter(middle));
    await finger.moveBy(const Offset(30, 0));
    await finger.moveBy(const Offset(60, 0));
    await app.settle();
    expect(
      app.tester.getTopLeft(settings).dx,
      moreOrLessEquals(60, epsilon: 20),
    );
    await finger.up();
    await app.settle();
    expect(app.tester.getTopLeft(settings), Offset.zero);

    await swipe(app, middle, const Offset(-200, 0));
    await swipe(app, middle, const Offset(0, 300));
    expect(app.tester.getTopLeft(settings), Offset.zero);
    await swipe(app, middle, const Offset(180, 0));
    expect(settings, findsNothing);

    // One page at a time.
    await app.tap(find.byIcon(Icons.settings_outlined));
    await app.tap(find.textContaining('About').last);
    final pages = find.byType(Scaffold, skipOffstage: false);
    final count = pages.evaluate().length;
    await swipe(app, find.byType(Scaffold).last, const Offset(180, 0));
    expect(pages.evaluate().length, count - 1);
    expect(settings, findsOneWidget);
    await swipe(app, find.byType(Scaffold).last, const Offset(180, 0));
    expect(settings, findsNothing);
    expect(title('Two'), findsOneWidget);
  });

  testApp(
    'in Arabic the pages leave to the left',
    saved: {...saved, 'app_language_code': 'ar'},
    (app) async {
      final settings = find.byType(SettingsScreen);
      await app.tap(find.byIcon(Icons.settings_outlined));
      await swipe(app, settings, const Offset(180, 0));
      expect(settings, findsOneWidget);
      await swipe(app, settings, const Offset(-180, 0));
      expect(settings, findsNothing);
    },
  );

  testApp('the segments window is pulled from any empty spot', saved: saved, (
    app,
  ) async {
    await openAudio(app, 'Two');
    final rest = app.tester.getTopLeft(list).dy;
    double top() => app.tester.getTopLeft(list).dy;
    final bottom = app.tester.getBottomLeft(list) + const Offset(200, -60);
    await app.tester.dragFrom(bottom, const Offset(0, -350));
    await app.settle();
    expect(top(), 0);
    // Also with the finger on a segment.
    await swipe(app, find.text('b'), const Offset(0, 350));
    expect(top(), rest);
    expect(segmentPage, findsNothing);
  });

  testApp('a long list scrolls first', saved: saved, (app) async {
    await openAudio(app, 'Many');
    final rest = app.tester.getTopLeft(list).dy;
    double top() => app.tester.getTopLeft(list).dy;
    await swipe(app, find.byType(SegmentTile).at(3), const Offset(0, -150));
    expect(top(), rest);
    expect(find.text('part 0'), findsNothing);

    await app.tap(find.byType(SheetHandle));
    expect(top(), 0);
    await swipe(app, find.byType(SegmentTile).at(3), const Offset(0, -300));
    await swipe(app, find.byType(SegmentTile).at(3), const Offset(0, 200));
    expect(top(), 0);
    // It is at its top now, or nearly: from there it pulls the window down.
    await swipe(app, find.byType(SegmentTile).at(3), const Offset(0, 400));
    if (top() == 0) {
      await swipe(app, find.byType(SegmentTile).at(3), const Offset(0, 400));
    }
    expect(find.text('part 0'), findsOneWidget);
    expect(top(), rest);
  });

  testApp('the line of the library from the bottom follows', saved: saved, (
    app,
  ) async {
    await openAudio(app, 'Two');
    await app.openLibrary();
    final sheet = find.byType(LibrarySheet);
    final line = find.descendant(of: sheet, matching: find.byType(SheetHandle));
    double top() => app.tester.getTopLeft(line).dy;
    final rest = top();
    await swipe(app, line, Offset(0, -rest * 0.8));
    expect(top(), lessThan(40));
    await swipe(app, line, const Offset(0, 200));
    expect(top(), moreOrLessEquals(rest, epsilon: 1));
    await swipe(app, line, const Offset(0, 300));
    expect(sheet, findsNothing);
  });
}
