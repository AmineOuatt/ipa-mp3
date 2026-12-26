import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio_platform_interface/just_audio_platform_interface.dart';

import 'support/fake_audio.dart';
import 'support/samples.dart';
import 'support/test_app.dart';

void main() {
  group('opening', () {
    testApp('an imported audio plays, and is saved', (app) async {
      await app.import('/music/talk.mp3');

      expect(title('talk.mp3'), findsOneWidget);
      expect(app.player.log, ['load', 'play']);
      expect(await app.savedLibrary(), [
        {
          'path': '/music/talk.mp3',
          'name': 'talk.mp3',
          'segments': [],
          'groupId': null,
          'sourceReciterName': null,
          'sourceSurahName': null,
          'sourceSurahId': null,
          'playlistIndex': null,
        },
      ]);
    });

    testApp('an audio from the library plays', (app) async {
      await app.openLibrary();
      await app.tap(find.text('one'));

      expect(title('one'), findsOneWidget);
      expect(app.player.log, ['load', 'play']);
    }, saved: phone([audio('one')]));

    testApp('opening the same audio again only resumes it', (app) async {
      await app.openLibrary();
      await app.tap(find.text('one'));
      await app.tap(find.byIcon(Icons.pause));
      await app.openLibrary();
      await app.tap(find.text('one').last);

      expect(app.player.log, ['load', 'play', 'pause', 'play']);
    }, saved: phone([audio('one')]));

    testApp(
      'damaged entries are skipped, and the others are kept',
      (app) async {
        await app.openLibrary();
        expect(find.text('one'), findsOneWidget);
      },
      saved: {
        'library': jsonEncode([
          {'name': 'no path'},
          audio('one'),
        ]),
      },
    );
  });

  group('looping', () {
    testApp('goes back to the start at the end of the loop', (app) async {
      await app.import('/a.mp3');
      await app.playTo(second * 10);
      await app.tap(find.text('Set Start'));
      await app.playTo(second * 20);
      await app.tap(find.text('Set End'));
      app.player.log.clear();
      await app.playTo(second * 21);

      expect(app.player.log.first, matches(r'^seek 10\d\d\d$'));
    });

    testApp('does not go back when looping is off', (app) async {
      await app.import('/a.mp3');
      await app.playTo(second * 20);
      await app.tap(find.text('Set End'));
      await app.tap(find.byIcon(Icons.repeat_on));
      app.player.log.clear();
      await app.playTo(second * 30);

      expect(app.player.log, isEmpty);
    });

    testApp('restarts when the audio ends', (app) async {
      await app.import('/a.mp3');
      app.player.log.clear();
      await app.playTo(audioLength, ProcessingStateMessage.completed);

      expect(app.player.log.first, 'seek 0');
      expect(find.byIcon(Icons.pause), findsOneWidget);
    });

    testApp('stops when the audio ends and looping is off', (app) async {
      await app.import('/a.mp3');
      await app.tap(find.byIcon(Icons.repeat_on));
      app.player.log.clear();
      await app.playTo(audioLength, ProcessingStateMessage.completed);

      expect(app.player.log, containsAll(['seek 0', 'pause']));
      expect(find.byIcon(Icons.play_arrow), findsOneWidget);
    });

    testApp('Reset covers the whole audio again', (app) async {
      await app.import('/a.mp3');
      await app.playTo(second * 20);
      await app.tap(find.text('Set End'));
      await app.tap(find.text('Reset'));

      final slider = app.tester.widget<RangeSlider>(find.byType(RangeSlider));
      expect(slider.values, const RangeValues(0, 1));
    });

    testApp('5 seconds back stops at the beginning', (app) async {
      await app.import('/a.mp3');
      await app.tap(find.byIcon(Icons.pause));
      await app.playTo(second * 2);
      app.player.log.clear();
      await app.tap(find.byIcon(Icons.replay_5_rounded));
      await app.playTo(second * 58);
      await app.tap(find.byIcon(Icons.forward_5_rounded));

      expect(app.player.log.take(2), ['seek 0', 'seek 60000']);
    });
  });

  group('segments', () {
    testApp('are saved with the loop, renamed and deleted', (app) async {
      await app.import('/a.mp3');
      await app.tap(find.byIcon(Icons.pause));
      await app.playTo(second * 10);
      await app.tap(find.text('Set Start'));
      await app.playTo(second * 20);
      await app.tap(find.text('Set End'));
      await app.tap(find.byIcon(Icons.bookmark_add));
      expect(find.text('Segment 1'), findsOneWidget);
      await app.enterName('Verse', 'SAVE');

      final [entry] = await app.savedLibrary();
      final [saved] = entry['segments'] as List;
      expect(saved.keys, ['id', 'name', 'start', 'end']);
      expect(
        (saved['name'], saved['start'], saved['end']),
        ('Verse', 10000, 20000),
      );
      expect(find.text('00:10.0 - 00:20.0'), findsOneWidget);

      await app.tap(find.byIcon(Icons.edit).last);
      await app.enterName('Ayah', 'SAVE');
      expect(find.text('Ayah'), findsOneWidget);

      await app.tap(find.byIcon(Icons.delete_outline));
      expect(find.text('No segments saved yet.'), findsOneWidget);
      expect((await app.savedLibrary()).single['segments'], isEmpty);
    });

    testApp(
      'can be searched',
      (app) async {
        await app.openLibrary();
        await app.tap(find.text('one'));
        await app.tester.enterText(find.byType(TextField), 'sec');
        await app.settle();

        expect(find.text('first'), findsNothing);
        expect(find.text('second'), findsOneWidget);
      },
      saved: phone([
        audio(
          'one',
          segments: [segment('first', 0, 5), segment('second', 5, 9)],
        ),
      ]),
    );

    testApp(
      'open their own player, which loops them',
      (app) async {
        await app.openLibrary();
        await app.tap(find.text('one'));
        app.player.log.clear();
        await app.tap(find.text('first'));

        expect(find.text('PLAYING SEGMENT'), findsOneWidget);
        expect(app.player.log.first, 'seek 5000');

        app.player.log.clear();
        await app.playTo(second * 10);
        expect(app.player.log, contains('seek 5000'));
      },
      saved: phone([
        audio('one', segments: [segment('first', 5, 10)]),
      ]),
    );

    testApp(
      'can start and end somewhere else',
      (app) async {
        await app.openLibrary();
        await app.tap(find.text('one'));
        await app.tap(find.text('first'));
        await app.tap(find.byIcon(Icons.pause));
        await app.playTo(second * 7);

        await app.tap(find.byTooltip('Edit segment bounds'));
        expect(find.text('Full audio: 00:00 - 01:00'), findsOneWidget);
        expect(find.text('Start: 00:05'), findsOneWidget);
        await app.tap(find.text('Set end to current position'));
        await app.tap(find.text('Set start to current position'));
        // A segment lasts at least half a second.
        expect(find.text('Start: 00:07'), findsOneWidget);
        expect(find.text('End: 00:07'), findsOneWidget);
        app.player.log.clear();
        await app.tap(find.text('Save'));

        expect(app.player.log.first, 'seek 7000');
        final [saved] = (await app.savedLibrary()).single['segments'] as List;
        expect((saved['start'], saved['end']), (7000, 7500));

        app.player.log.clear();
        await app.playTo(second * 11);
        expect(app.player.log.toSet(), {'seek 7000'});
      },
      saved: phone([
        audio('one', segments: [segment('first', 5, 10)]),
      ]),
    );

    final twoSegments = phone([
      audio(
        'one',
        segments: [segment('first', 5, 10), segment('second', 20, 25)],
      ),
    ]);

    testApp('the next segment is repeated in its turn', (app) async {
      await app.openLibrary();
      await app.tap(find.text('one'));
      await app.tap(find.text('first'));
      app.player.log.clear();
      await app.tap(find.byIcon(Icons.skip_next));
      await app.playTo(second * 22);
      expect(app.player.log.toSet(), {'seek 20000'});

      app.player.log.clear();
      await app.playTo(second * 25);
      expect(app.player.log.toSet(), {'seek 20000'});
    }, saved: twoSegments);

    testApp('play one after the other when looping is off', (app) async {
      await app.openLibrary();
      await app.tap(find.text('one'));
      await app.tap(find.text('first'));
      await app.tap(find.byIcon(Icons.repeat_on));
      app.player.log.clear();
      await app.playTo(second * 10);
      expect(app.player.log.toSet(), {'seek 20000'});
      expect(find.text('second'), findsOneWidget);

      app.player.log.clear();
      await app.playTo(second * 25);
      expect(app.player.log, ['pause']);

      await app.tap(find.byIcon(Icons.play_arrow));
      expect(app.player.log, containsAllInOrder(['seek 20000', 'play']));
    }, saved: twoSegments);
  });
}
