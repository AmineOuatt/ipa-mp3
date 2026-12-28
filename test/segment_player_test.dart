import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio_platform_interface/just_audio_platform_interface.dart';

import 'support/samples.dart';
import 'support/test_app.dart';

void main() {
  testApp(
    'next repeats the new segment, not the one that was opened',
    saved: phone([
      audio(
        'Two parts',
        segments: [segment('one', 1, 5), segment('two', 10, 20)],
      ),
    ]),
    (app) async {
      Future<void> expectSeeks(List<int> seconds) async {
        await app.settle();
        final seeks = app.player.log.where((line) => line.startsWith('seek'));
        expect(seeks, [for (final second in seconds) 'seek ${second}000']);
        app.player.log.clear();
      }

      await app.openLibrary();
      await app.tap(find.text('Two parts').last);
      app.player.log.clear();
      await app.tap(find.text('one'));
      await app.tap(find.byIcon(Icons.pause));
      await expectSeeks([1]);
      app.player.moveTo(const Duration(seconds: 5));
      await expectSeeks([1]);

      await app.tap(find.byIcon(Icons.skip_next));
      await expectSeeks([10]);
      app.player.moveTo(const Duration(seconds: 12));
      await expectSeeks([]);
      app.player.moveTo(const Duration(seconds: 20));
      await expectSeeks([10]);

      // The whole audio stopped, before the end of the segment.
      await app.tap(find.byIcon(Icons.play_arrow));
      app.player.moveTo(
        const Duration(seconds: 19),
        ProcessingStateMessage.completed,
      );
      await expectSeeks([10]);

      // Without repeating, it stops at the end, and play starts it again.
      await app.tap(find.byIcon(Icons.repeat_on));
      app.player.moveTo(const Duration(seconds: 20));
      await expectSeeks([]);
      await app.tap(find.byIcon(Icons.play_arrow));
      await expectSeeks([10]);

      // Back in the list, the new segment goes on.
      await app.tap(find.byIcon(Icons.keyboard_arrow_down));
      app.player.moveTo(const Duration(seconds: 12));
      await expectSeeks([]);
      app.player.moveTo(const Duration(seconds: 20));
      await expectSeeks([10]);
    },
  );
}
