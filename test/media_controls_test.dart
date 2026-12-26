import 'package:audio_session/audio_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mp3/services/audio_handler.dart';

import 'support/samples.dart';
import 'support/test_app.dart';

/// What the notification and the lock screen can do and show.
void main() {
  testApp('Stop goes back to the beginning, and play starts again', (
    app,
  ) async {
    await app.import('/a.mp3');
    await app.playTo(second * 20);
    await app.tester.runAsync(
      () => appAudioHandler!.stop().timeout(const Duration(seconds: 2)),
    );
    await app.settle();
    expect(find.byIcon(Icons.play_arrow), findsOneWidget);
    expect(find.text('00:00.0'), findsWidgets);

    await app.tap(find.byIcon(Icons.play_arrow));
    expect(app.player.log, ['load', 'play']);
  });

  testApp('a call does not start an audio that was paused', (app) async {
    await app.import('/a.mp3');
    await app.tap(find.byIcon(Icons.pause));
    app.player.log.clear();
    for (final begin in [true, false]) {
      appAudioHandler!.onInterruption(
        AudioInterruptionEvent(begin, AudioInterruptionType.pause),
      );
      await app.settle();
    }

    expect(app.player.log, isEmpty);
  });

  testApp(
    'the notification names the audio and the repeated segment',
    (app) async {
      (String, String?) shown() {
        final item = appAudioHandler!.mediaItem.value!;
        return (item.title, item.artist);
      }

      await app.openLibrary();
      await app.tap(find.text('one'));
      expect(shown(), ('one', 'MP360'));
      await app.tap(find.text('first'));
      expect(shown(), ('one', 'first'));
      await app.tap(find.byIcon(Icons.skip_next));
      expect(shown(), ('one', 'second'));

      await app.tap(find.byIcon(Icons.keyboard_arrow_down));
      await app.tap(find.text('Reset'));
      expect(shown(), ('one', 'MP360'));
    },
    saved: phone([
      audio(
        'one',
        segments: [segment('first', 5, 10), segment('second', 20, 25)],
      ),
    ]),
  );
}
