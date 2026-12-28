import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_platform_interface/just_audio_platform_interface.dart';
import 'package:mp3/core/theme/app_theme.dart';
import 'package:mp3/main.dart';
import 'package:mp3/services/audio_handler.dart';
import 'package:mp3/services/download_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_audio.dart';

/// The whole app, running with a simulated player and file picker.
class TestApp {
  TestApp._(this.tester, this._audio, this._picker);

  final WidgetTester tester;
  final FakeJustAudio _audio;
  final FakeFilePicker _picker;

  /// The simulated player. It exists once an audio has been opened.
  FakePlayer get player => _audio.player;

  Future<void> settle() async {
    for (var i = 0; i < 8; i++) {
      // The player waits for work outside the simulated clock of the test.
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> tap(Finder finder) async {
    await tester.tap(finder);
    await settle();
  }

  /// Waits for work on real files, until [finder] finds something.
  Future<void> waitFor(Finder finder) async {
    await _waitUntil(() => finder.evaluate().isNotEmpty);
    expect(finder, findsWidgets);
    await settle();
  }

  Future<void> waitForDownloads() async {
    await _waitUntil(
      () => DownloadService.instance.tasks.every((task) => !task.isActive),
    );
    // Then the app still notes in the folder that they are done.
    for (var i = 0; i < 20; i++) {
      await _workOnFiles();
    }
  }

  Future<void> _waitUntil(bool Function() isDone) async {
    for (var i = 0; i < 200 && !isDone(); i++) {
      await _workOnFiles();
    }
  }

  Future<void> _workOnFiles() async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump(const Duration(milliseconds: 10));
  }

  /// Moves playback to [position], as if the audio had played up to there.
  Future<void> playTo(
    Duration position, [
    ProcessingStateMessage state = ProcessingStateMessage.ready,
  ]) async {
    player.moveTo(position, state);
    await settle();
  }

  Future<void> import(String path) async {
    _picker.path = path;
    await tap(find.byIcon(Icons.file_upload));
  }

  Future<List<dynamic>> savedList(String key) async {
    final prefs = await SharedPreferences.getInstance();
    return jsonDecode(prefs.getString(key) ?? '[]') as List;
  }

  Future<void> openLibrary() => tap(find.byIcon(Icons.menu));

  /// Types [name] in the open dialog, and presses [action].
  Future<void> enterName(String name, String action) async {
    final field = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(field, name);
    await tap(find.text(action));
  }

  Future<List<dynamic>> savedLibrary() => savedList('library');
  Future<List<dynamic>> savedGroups() => savedList('audioGroups');
}

/// Runs [body] with the app open. [saved] is what the phone had stored.
void testApp(
  String description,
  Future<void> Function(TestApp app) body, {
  Map<String, Object> saved = const {},
  Directory? documents,
}) {
  testWidgets(description, (tester) async {
    mockPlugins(documents: documents);
    await tester.runAsync(useLocalFonts);
    SharedPreferences.setMockInitialValues(saved);
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);

    final audio = FakeJustAudio();
    final picker = FakeFilePicker();
    JustAudioPlatform.instance = audio;
    FilePicker.platform = picker;
    final player = AudioPlayer();
    appPlayer = player;
    appAudioHandler = AppAudioHandler(player);

    // Rows with a coloured background hide their tap effect. Flutter reports it
    // in debug builds only. It was so before the tests were written.
    final reportError = FlutterError.onError!;
    FlutterError.onError = (details) {
      if (!'${details.exception}'.startsWith('ListTile background color')) {
        reportError(details);
      }
    };

    final app = TestApp._(tester, audio, picker);
    await tester.pumpWidget(const AudioRepeaterApp());
    await app.settle();
    await body(app);

    // The player outlives the screens, so its timers are stopped here.
    await tester.pumpWidget(const SizedBox());
    unawaited(player.pause());
    await app.settle();
    FlutterError.onError = reportError;
  });
}

/// Answers the calls to the plugins that need a real phone. [documents] is the
/// folder where the app keeps its files.
void mockPlugins({Directory? documents}) {
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  for (final name in [
    'com.ryanheise.audio_session',
    'com.ryanheise.av_audio_session',
    'com.ryanheise.android_audio_manager',
    'dexterous.com/flutter/local_notifications',
    'home_widget',
  ]) {
    messenger.setMockMethodCallHandler(MethodChannel(name), (_) async => null);
  }
  messenger.setMockMethodCallHandler(
    const MethodChannel('plugins.flutter.io/path_provider'),
    (_) async => documents?.path ?? Directory.systemTemp.path,
  );
}

/// Uses a font from the Flutter SDK for the font of the app.
///
/// Without it google_fonts would try to download it, and the test font has wide
/// letters that do not fit the layout.
Future<void> useLocalFonts() async {
  final fontPath =
      '${Platform.environment['FLUTTER_ROOT']}'
      '/bin/cache/artifacts/material_fonts/roboto-regular.ttf';
  final font = ByteData.sublistView(File(fontPath).readAsBytesSync());

  final fontAssets = [
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold'])
      'fonts/PlusJakartaSans-$weight.ttf',
  ];
  final manifest = const StandardMessageCodec().encodeMessage({
    for (final asset in fontAssets)
      asset: [
        {'asset': asset},
      ],
  });

  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMessageHandler('flutter/assets', (message) async {
        final key = Uri.decodeFull(
          const StringCodec().decodeMessage(message) ?? '',
        );
        if (key == 'AssetManifest.bin') {
          return manifest;
        }
        if (fontAssets.contains(key)) return font;
        // The files of the app, such as the text of the Quran.
        final file = File(key);
        return key.startsWith('assets/') && file.existsSync()
            ? ByteData.sublistView(file.readAsBytesSync())
            : null;
      });

  AppTheme.darkTheme;
  await GoogleFonts.pendingFonts();
}
