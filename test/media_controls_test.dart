import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mp3/services/audio_handler.dart';

import 'support/samples.dart';
import 'support/test_app.dart';

/// What the notification and the lock screen can do and show.
void main() {
  testApp('the small notification goes 5 seconds back and forward', (
    app,
  ) async {
    await app.import('/a.mp3');
    await app.playTo(second * 20);

    final state = appAudioHandler!.playbackState.value;
    final buttons = state.androidCompactActionIndices!
        .map((index) => state.controls[index].action)
        .toList();
    expect(buttons, [
      MediaAction.rewind,
      MediaAction.pause,
      MediaAction.fastForward,
    ]);

    app.player.log.clear();
    await app.tester.runAsync(appAudioHandler!.rewind);
    await app.settle();
    await app.tester.runAsync(appAudioHandler!.fastForward);
    await app.settle();
    expect(app.player.log.map((command) => command.split(' ').first), [
      'seek',
      'seek',
    ]);
  });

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

  testApp('the audio goes on in the background, until the app is removed', (
    app,
  ) async {
    await app.import('/a.mp3');
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      app.tester.binding.handleAppLifecycleStateChanged(state);
    }
    await app.settle();
    expect(appPlayer.playing, isTrue);

    await app.tester.runAsync(appAudioHandler!.onTaskRemoved);
    expect(appPlayer.playing, isFalse);
    expect(
      appAudioHandler!.playbackState.value.processingState,
      AudioProcessingState.idle,
    );
    app.tester.binding.resetInternalState();
  });

  testApp('the battery button of the settings asks Android', (app) async {
    final calls = <String>[];
    app.tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('mp360/battery'),
      (call) async {
        calls.add(call.method);
        return null;
      },
    );
    await app.tap(find.byTooltip('Settings'));
    await app.tap(find.text('Open Battery Settings'));
    expect(calls, ['askToKeepRunning']);
    expect(find.byType(SnackBar), findsNothing);
  });

  // The release build removes icons that it does not find in the native code,
  // and Android then shows no notification at all.
  test('the icons of the notification are kept in the release build', () {
    const folder = 'android/app/src/main/res';
    final kept = File('$folder/raw/keep.xml').readAsStringSync();
    expect(kept, contains('@drawable/ic_*'));
    expect(kept, contains('@drawable/audio_service_*'));
    for (final icon in ['ic_stat_music', 'ic_replay_5', 'ic_forward_5']) {
      expect(File('$folder/drawable/$icon.xml').existsSync(), isTrue);
    }
  });
}
