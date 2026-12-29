import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mp3/core/constants/app_colors.dart';
import 'package:mp3/core/constants/surah_names.dart';
import 'package:mp3/features/player/presentation/widgets/mushaf_button.dart';
import 'package:mp3/features/player/presentation/widgets/mushaf_view.dart';
import 'package:mp3/features/player/presentation/widgets/segment_filter.dart';
import 'package:mp3/models/models.dart';
import 'package:mp3/services/mushaf.dart';

import 'support/font_letters.dart';
import 'support/quran_files.dart';
import 'support/samples.dart';
import 'support/split_audio.dart';
import 'support/test_app.dart';

final mushafs = {
  for (final reading in Reading.values) reading: Mushaf(quranFiles[reading]!),
};

Mushaf get hafs => mushafs[Reading.hafs]!;
Mushaf get warsh => mushafs[Reading.warsh]!;

extension on Mushaf {
  int at(int surah, int number) =>
      ayahs.indexWhere((a) => a.surah == surah && a.number == number);

  String textOf(int surah, int number) => ayahs[at(surah, number)].text;
}

/// The texts of the mushaf that are built, from top to bottom.
List<({String text, double top})> textsOf(WidgetTester tester) {
  final view = find.byType(MushafView);
  final top = tester.getTopLeft(view).dy;
  final texts = find.descendant(of: view, matching: find.byType(RichText));
  return [
    for (final element in texts.evaluate())
      (
        text: (element.widget as RichText).text.toPlainText(),
        top:
            tester.getTopLeft(find.byElementPredicate((e) => e == element)).dy -
            top,
      ),
  ]..sort((a, b) => a.top.compareTo(b.top));
}

/// The first text at the top of the mushaf.
String firstText(WidgetTester tester) =>
    textsOf(tester).firstWhere((text) => text.top >= 0).text;

/// The ayahs with a green background.
List<String> greenTexts(WidgetTester tester) {
  final green = <String>[];
  final view = find.byType(MushafView);
  final texts = find.descendant(of: view, matching: find.byType(RichText));
  for (final text in tester.widgetList<RichText>(texts)) {
    text.text.visitChildren((span) {
      if (span.style?.backgroundColor == AppColors.ayah) {
        green.add(span.toPlainText());
      }
      return true;
    });
  }
  return green;
}

Color? colorOf(WidgetTester tester, String ayah) {
  Color? color;
  final view = find.byType(MushafView);
  final texts = find.descendant(of: view, matching: find.byType(RichText));
  for (final text in tester.widgetList<RichText>(texts)) {
    text.text.visitChildren((span) {
      if (span is TextSpan && (span.text ?? '').startsWith(ayah)) {
        color = span.style?.color;
      }
      return true;
    });
  }
  return color;
}

void main() {
  test('the pages, the basmala and the numbers', () {
    for (final mushaf in mushafs.values) {
      expect(mushaf.pageCount, 604);
      var next = 0;
      for (var page = 1; page <= 604; page++) {
        final (first, end) = mushaf.placesOf(page);
        expect(first, next);
        expect(end, greaterThan(first));
        for (var place = first; place < end; place++) {
          expect(mushaf.ayahs[place].page, page);
        }
        next = end;
      }
      expect(next, mushaf.ayahs.length);

      // There is one before every surah, except At-Tawbah.
      final lines = mushaf.ayahs.where(mushaf.hasBasmalaBefore);
      expect(lines.any((ayah) => ayah.surah == 9), isFalse);
      expect(lines.length, mushaf.reading == Reading.hafs ? 112 : 113);
    }

    // In Hafs it is the first ayah of Al-Fatiha, so it must not come twice.
    expect(hafs.basmala, hafs.textOf(1, 1));
    expect(hafs.hasBasmalaBefore(hafs.ayahs.first), isFalse);
    expect(warsh.hasBasmalaBefore(warsh.ayahs.first), isTrue);
    expect(warsh.ayahs.any((ayah) => ayah.text == warsh.basmala), isFalse);

    expect(arabicDigits(1), '١');
    expect(arabicDigits(286), '٢٨٦');
  });

  test('the fonts have every letter of every page', () {
    for (final mushaf in mushafs.values) {
      final name = mushaf.reading.name;
      final letters = lettersOf('assets/fonts/uthmanic_$name.ttf');
      final needed = {
        for (final ayah in mushaf.ayahs) ...ayah.text.runes,
        for (final surah in arabicSurahNames) ...'سورة $surah'.runes,
        ...mushaf.basmala.runes,
        ...arabicDigits(1234567890).runes,
      };
      expect(needed.difference(letters), isEmpty, reason: name);
    }
  });

  /// The mushaf alone, opened at [segment].
  Future<ValueNotifier<int?>> pump(
    WidgetTester tester,
    Mushaf mushaf,
    (int, int) segment, {
    int? current,
  }) async {
    final notifier = ValueNotifier<int?>(current);
    addTearDown(notifier.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MushafView(mushaf: mushaf, segment: segment, current: notifier),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return notifier;
  }

  testWidgets('a segment opens exactly at its first ayah', (tester) async {
    for (final mushaf in mushafs.values) {
      final start = mushaf.at(67, 1);
      await pump(tester, mushaf, (start, start + 11));
      expect(firstText(tester), 'سورة الملك');
      expect(textsOf(tester)[1].text, mushaf.basmala);
      expect(find.text('562'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    }

    // Rub' 226 starts in the middle of page 564 in Hafs...
    await pump(tester, hafs, (hafs.at(68, 1), hafs.at(68, 52)));
    expect(firstText(tester), 'سورة القلم');
    expect(find.text('564'), findsOneWidget);
    // ...and the end of Al-Mulk is just above.
    await tester.drag(find.byType(MushafView), const Offset(0, 200));
    await tester.pumpAndSettle(const Duration(milliseconds: 50));
    expect(textsOf(tester).first.text, contains(hafs.textOf(67, 30)));
    expect(colorOf(tester, hafs.textOf(67, 30)), AppColors.otherText);
    expect(colorOf(tester, hafs.textOf(68, 1)), Colors.white);
    await tester.pumpWidget(const SizedBox());

    // In Warsh it starts inside Al-Qalam.
    await pump(tester, warsh, (warsh.at(68, 19), warsh.at(69, 17)));
    expect(firstText(tester), startsWith(warsh.textOf(68, 19)));
  });

  testWidgets('scrolling reaches the first and the last page', (tester) async {
    Future<void> scrollTo(Finder finder, double step) async {
      for (var i = 0; i < 60 && finder.evaluate().isEmpty; i++) {
        await tester.drag(find.byType(MushafView), Offset(0, step));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pumpAndSettle();
      expect(finder, findsOneWidget);
    }

    await pump(tester, hafs, (hafs.at(2, 6), hafs.at(2, 16)));
    await scrollTo(find.text('سورة الفاتحة'), 500);
    // The basmala is there once, as the first ayah.
    final texts = textsOf(tester).map((text) => text.text).join(' ');
    expect(hafs.basmala.allMatches(texts.split('سورة البقرة').first).length, 1);
    await tester.pumpWidget(const SizedBox());

    await pump(tester, warsh, (warsh.at(2, 5), warsh.at(2, 15)));
    await scrollTo(find.text('سورة الفاتحة'), 500);
    expect(find.text(warsh.basmala), findsWidgets);
    await tester.pumpWidget(const SizedBox());

    await pump(tester, hafs, (hafs.at(107, 1), hafs.at(107, 7)));
    await scrollTo(find.text('604'), -500);
    expect(
      textsOf(tester).map((t) => t.text).join(),
      contains(hafs.textOf(114, 6)),
    );
    await tester.pumpWidget(const SizedBox());

    // No basmala before At-Tawbah.
    await pump(tester, hafs, (hafs.at(9, 1), hafs.at(9, 6)));
    expect(firstText(tester), 'سورة التوبة');
    expect(textsOf(tester)[1].text, startsWith(hafs.textOf(9, 1)));
  });

  testWidgets('it follows the recitation, but not while the user scrolls', (
    tester,
  ) async {
    final start = hafs.at(67, 1);
    final current = await pump(tester, hafs, (
      start,
      hafs.at(71, 28),
    ), current: start);
    expect(greenTexts(tester).single, startsWith(hafs.textOf(67, 1)));

    bool isVisible(int surah, int number) {
      final text = textsOf(
        tester,
      ).where((text) => text.text.contains(hafs.textOf(surah, number)));
      return text.isNotEmpty &&
          greenTexts(
            tester,
          ).any((t) => t.startsWith(hafs.textOf(surah, number)));
    }

    // From one ayah to the next, through two pages.
    for (var number = 2; number <= 26; number++) {
      current.value = hafs.at(67, number);
      await tester.pumpAndSettle();
      expect(isVisible(67, number), isTrue);
    }
    // A jump far away, and back to the start of the segment.
    current.value = hafs.at(71, 5);
    await tester.pumpAndSettle();
    expect(isVisible(71, 5), isTrue);
    current.value = start;
    await tester.pumpAndSettle();
    expect(isVisible(67, 1), isTrue);
    expect(greenTexts(tester).length, 1);

    // The user scrolls away: the mushaf stays there...
    await tester.drag(find.byType(MushafView), const Offset(0, -1500));
    await tester.pump(const Duration(milliseconds: 100));
    final before = firstText(tester);
    for (var number = 2; number <= 4; number++) {
      current.value = hafs.at(67, number);
      await tester.pump(const Duration(seconds: 1));
      expect(firstText(tester), before);
    }
    // ...and follows again after 5 seconds.
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(isVisible(67, 4), isTrue);
    expect(firstText(tester), isNot(before));
  });

  testWidgets('the green ayah is really on the screen', (tester) async {
    /// Where the green ayah is, from the top of the mushaf.
    Rect greenPlace() {
      final view = find.byType(MushafView);
      final texts = find.descendant(of: view, matching: find.byType(RichText));
      for (final element in texts.evaluate()) {
        final paragraph = element.renderObject! as RenderParagraph;
        var start = 0;
        TextSelection? green;
        paragraph.text.visitChildren((span) {
          final length = span.toPlainText().length;
          if (span.style?.backgroundColor == AppColors.ayah) {
            green = TextSelection(
              baseOffset: start,
              extentOffset: start + length,
            );
          }
          start += length;
          return true;
        });
        if (green == null) continue;
        final place = paragraph
            .getBoxesForSelection(green!)
            .map((box) => box.toRect())
            .reduce((all, box) => all.expandToInclude(box));
        return place.shift(
          paragraph.localToGlobal(Offset.zero) - tester.getTopLeft(view),
        );
      }
      fail('no green ayah');
    }

    final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    final start = hafs.at(87, 16);
    final current = await pump(tester, hafs, (start, hafs.at(88, 26)));
    Future<void> check(int place) async {
      current.value = place;
      await tester.pumpAndSettle();
      final green = greenPlace();
      final reason = '${hafs.ayahs[place].surah}:${hafs.ayahs[place].number}';
      expect(green.top, greaterThanOrEqualTo(-0.5), reason: reason);
      expect(green.bottom, lessThanOrEqualTo(screen.height), reason: reason);
    }

    // Upwards one by one, from the start of the segment, then down again.
    for (var place = start; place > hafs.at(85, 20); place--) {
      await check(place);
    }
    for (var place = hafs.at(85, 21); place < hafs.at(89, 10); place++) {
      await check(place);
    }
    // Jumps in both directions.
    for (final (surah, number) in [
      (87, 16),
      (87, 2),
      (88, 3),
      (86, 9),
      (2, 5),
    ]) {
      await check(hafs.at(surah, number));
    }
  });

  // In the app

  final book = find.byIcon(Icons.menu_book);
  final view = find.byType(MushafView);

  Future<void> openSegment(TestApp app, String filter, String name) async {
    await app.tap(find.byType(SegmentFilterMenu));
    await app.tap(find.text(filter).last);
    await app.tap(find.text(name));
  }

  Future<void> openAudio(TestApp app, String name) async {
    await app.openLibrary();
    await app.tap(find.text(name).last);
  }

  final saved = phone([
    splitAudioEntry('Hizb 57', Reading.hafs, own: [segment('mine', 0, 2)]),
    audio('Never split', segments: [segment('mine', 1, 5)]),
  ]);

  testApp('the switch shows the mushaf, and is remembered', saved: saved, (
    app,
  ) async {
    final rub226 = hizb57Ayahs(
      Reading.hafs,
    ).firstWhere((ayah) => ayah.surah == 68 && ayah.number == 1).start;
    await openAudio(app, 'Hizb 57');
    await openSegment(app, 'Rub\'', 'rub 226');
    expect(view, findsNothing);
    expect(find.byIcon(Icons.music_note), findsNWidgets(2));
    // Paused, at the first ayah of the segment.
    await app.tap(find.byIcon(Icons.pause));
    app.player.moveTo(rub226);
    await app.settle();
    await app.tap(book);
    await app.waitFor(view);
    expect(find.text('rub 226'), findsOneWidget);
    expect(firstText(app.tester), 'سورة القلم');

    // A real player can stop a little before the segment.
    app.player.moveTo(rub226 - const Duration(milliseconds: 1));
    await app.settle();
    expect(firstText(app.tester), 'سورة القلم');
    expect(greenTexts(app.tester).single, startsWith(hafs.textOf(68, 1)));

    // Next opens the beginning of the other segment.
    await app.tap(find.byIcon(Icons.skip_next));
    expect(find.text('rub 227'), findsOneWidget);
    expect(firstText(app.tester), 'سورة الحاقة');

    // The next segment opens with the mushaf, also the one of the user.
    await app.tap(find.byIcon(Icons.keyboard_arrow_down));
    await openSegment(app, 'Mine', 'mine');
    await app.waitFor(view);
    expect(greenTexts(app.tester).length, 1);
    expect(colorOf(app.tester, hafs.textOf(67, 1)), Colors.white);

    await app.tap(find.byIcon(Icons.music_note));
    expect(view, findsNothing);
    expect(find.byIcon(Icons.music_note), findsNWidgets(2));
  });

  testApp('the green ayah is the one that is recited', saved: saved, (
    app,
  ) async {
    final ayahs = hizb57Ayahs(Reading.hafs);
    await openAudio(app, 'Hizb 57');
    await openSegment(app, 'Juz', 'juz 29');
    await app.tap(book);
    await app.waitFor(view);

    Future<void> expectGreen(FoundAyah ayah) async {
      await app.tester.pump(const Duration(milliseconds: 20));
      expect(
        greenTexts(app.tester).single,
        startsWith(hafs.textOf(ayah.surah, ayah.number)),
      );
    }

    await app.tap(find.byIcon(Icons.pause));
    for (final index in [3, 4, 5, 150, 40]) {
      app.player.moveTo(ayahs[index].start + const Duration(milliseconds: 5));
      await app.settle();
      await expectGreen(ayahs[index]);
    }

    // Five seconds later.
    final position = ayahs[40].start + const Duration(seconds: 5);
    await app.tap(find.text('+5s'));
    await expectGreen(ayahs.lastWhere((ayah) => ayah.start <= position));
  });

  testApp(
    'without a split the book is grey, and says what to do',
    saved: {...saved, 'showsMushaf': true},
    (app) async {
      await openAudio(app, 'Never split');
      await app.tap(find.text('mine'));
      expect(view, findsNothing);
      expect(app.tester.widget<Icon>(book).color, Colors.white24);
      await app.tap(book);
      expect(find.text('Split this audio first to see the mushaf'), findsOne);
      expect(view, findsNothing);
    },
  );

  testApp(
    'a segment made with Warsh shows the Warsh mushaf',
    saved: {
      ...phone([splitAudioEntry('Hizb 57', Reading.warsh)]),
      'showsMushaf': true,
    },
    (app) async {
      final rub226 = hizb57Ayahs(
        Reading.warsh,
      ).firstWhere((ayah) => ayah.surah == 68 && ayah.number == 19).start;
      await openAudio(app, 'Hizb 57');
      await openSegment(app, 'Rub\'', 'rub 226');
      // Paused, or the mushaf follows the recitation while it is loaded.
      await app.tap(find.byIcon(Icons.pause));
      app.player.moveTo(rub226);
      await app.waitFor(view);
      expect(firstText(app.tester), startsWith(warsh.textOf(68, 19)));
    },
  );

  // The whole audio, from the main screen

  final bookOfAudio = find.byType(MushafButton);
  const unknown = 'Split this audio first to see the mushaf';

  testApp(
    'the whole audio opens at the ayah that is recited, and follows it',
    saved: saved,
    (app) async {
      final ayahs = hizb57Ayahs(Reading.hafs);
      Duration inside(FoundAyah ayah) =>
          ayah.start + const Duration(milliseconds: 5);
      void expectGreen(FoundAyah ayah) => expect(
        greenTexts(app.tester).single,
        startsWith(hafs.textOf(ayah.surah, ayah.number)),
      );

      await openAudio(app, 'Hizb 57');
      await app.tap(find.byIcon(Icons.pause));
      await app.playTo(inside(ayahs[150]));
      app.player.log.clear();
      await app.tap(bookOfAudio);
      await app.waitFor(view);
      expect(find.text('WHOLE AUDIO'), findsOneWidget);
      expect(find.text('Hizb 57'), findsOneWidget);
      expectGreen(ayahs[150]);
      // All its ayahs are white, and nothing was sent to the player.
      expect(colorOf(app.tester, greenTexts(app.tester).single), Colors.white);
      for (final index in [151, 152, 3, 0, 205]) {
        await app.playTo(inside(ayahs[index]));
        expectGreen(ayahs[index]);
      }
      expect(app.player.log, isEmpty);

      // The buttons are the ones of the main screen.
      final target = inside(ayahs[205]) - const Duration(seconds: 5);
      await app.tap(find.byIcon(Icons.replay_5_rounded));
      expect(app.player.log, ['seek ${target.inMilliseconds}']);
      expectGreen(ayahs.lastWhere((ayah) => ayah.start <= target));
    },
  );

  testApp(
    'the whole audio is not held back by the segment that was chosen',
    saved: saved,
    (app) async {
      await openAudio(app, 'Hizb 57');
      await app.tap(find.text('mine'));
      await app.tap(find.byIcon(Icons.keyboard_arrow_down));
      app.player.log.clear();
      await app.tap(bookOfAudio);
      await app.waitFor(view);
      // The segment ends at 2 seconds, and the audio goes on without a stop.
      await app.playTo(const Duration(seconds: 30));
      expect(app.player.log, isEmpty);
      expect(find.byIcon(Icons.pause), findsOneWidget);
    },
  );

  testApp(
    'next opens the mushaf of the next audio',
    saved: phone([
      splitAudioEntry('In Hafs', Reading.hafs),
      splitAudioEntry('In Warsh', Reading.warsh),
      audio('Never split'),
    ]),
    (app) async {
      Mushaf shown() => app.tester.widget<MushafView>(view).mushaf;

      await openAudio(app, 'In Hafs');
      await app.tap(bookOfAudio);
      await app.waitFor(view);
      expect(shown().reading, Reading.hafs);

      await app.tap(find.byIcon(Icons.skip_next_rounded));
      await app.waitFor(view);
      expect(find.text('In Warsh'), findsOneWidget);
      expect(shown().reading, Reading.warsh);
      await app.tap(find.byIcon(Icons.pause));
      await app.playTo(const Duration(milliseconds: 5));
      expect(greenTexts(app.tester).single, startsWith(warsh.textOf(67, 1)));

      await app.tap(find.byIcon(Icons.skip_next_rounded));
      expect(find.text('Never split'), findsOneWidget);
      expect(view, findsNothing);
      expect(find.text(unknown), findsOneWidget);

      await app.tap(find.byIcon(Icons.skip_next_rounded));
      await app.waitFor(view);
      expect(shown().reading, Reading.hafs);
    },
  );

  testApp('the book of an audio that was never split is grey', saved: saved, (
    app,
  ) async {
    Color? color() => app.tester
        .widget<Icon>(find.descendant(of: bookOfAudio, matching: book))
        .color;

    // No audio is open: nothing happens.
    await app.tap(bookOfAudio);
    expect(find.text(unknown), findsNothing);

    await openAudio(app, 'Never split');
    expect(color(), Colors.white24);
    await app.tap(bookOfAudio);
    expect(view, findsNothing);
    expect(find.text(unknown), findsOneWidget);

    await openAudio(app, 'Hizb 57');
    expect(color(), AppColors.primary);
  });

  for (final (width, language) in [(320, 'en'), (360, 'en'), (360, 'ar')]) {
    testApp(
      'the mushaf of the whole audio on a phone of $width, $language',
      saved: {...saved, 'app_language_code': language},
      (app) async {
        await openAudio(app, 'Hizb 57');
        final screen = Size(width * 2, 1280);
        app.tester.view.devicePixelRatio = 2;
        if (width == 360) {
          app.tester.view.physicalSize = screen;
          await app.settle();
          // The whole button is on the screen, and play stays in the middle.
          final button = app.tester.getRect(bookOfAudio);
          expect(button.left, greaterThanOrEqualTo(0));
          expect(button.right, lessThanOrEqualTo(360));
          final play = app.tester.getCenter(find.byIcon(Icons.pause));
          expect(play.dx, moreOrLessEquals(180, epsilon: 1));
        }
        await app.tap(bookOfAudio);
        app.tester.view.physicalSize = screen;
        app.tester.platformDispatcher.textScaleFactorTestValue = 1.6;
        addTearDown(app.tester.platformDispatcher.clearAllTestValues);
        await app.waitFor(view);
        expect(greenTexts(app.tester).length, 1);
        expect(app.tester.getSize(view).height, greaterThan(300));
      },
    );
  }

  for (final language in ['en', 'ar']) {
    testApp(
      'a small phone with large text, $language',
      saved: {...saved, 'showsMushaf': true, 'app_language_code': language},
      (app) async {
        await openAudio(app, 'Hizb 57');
        app.tester.view.physicalSize = const Size(720, 1280);
        app.tester.view.devicePixelRatio = 2;
        await app.settle();
        final tile = find.text('mine');
        await app.tap(tile);
        app.tester.platformDispatcher.textScaleFactorTestValue = 1.6;
        addTearDown(app.tester.platformDispatcher.clearAllTestValues);
        await app.waitFor(view);
        expect(greenTexts(app.tester).length, 1);
        expect(app.tester.getSize(view).height, greaterThan(150));
      },
    );
  }
}
